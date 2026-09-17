import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../data/database.dart';
import 'crypto_service.dart';

/// Thrown when a backup can't be restored — wrong passphrase, corrupt file,
/// or an unsupported format version.
class BackupException implements Exception {
  BackupException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Exports/imports all documents (and their attachments) as a single
/// passphrase-protected JSON file.
///
/// Document fields that are already encrypted at rest (documentNumber,
/// notes, attachment files) are copied through as ciphertext unchanged —
/// only the app's data-encryption key itself is wrapped with the backup
/// passphrase, so nothing in the backup file is ever plaintext-sensitive.
/// See SECURITY.md and DECISIONS.md.
///
/// Format version 2 supports multiple attachments per document
/// (`attachments`, a list). Version 1 backups (single `attachment` field)
/// can still be restored — see DECISIONS.md for why old backups stay
/// readable even though only v2 is ever written now.
class BackupService {
  BackupService(this._db, {CryptoService? crypto})
    : _crypto = crypto ?? CryptoService.instance;

  static const _formatVersion = 2;
  static const _uuid = Uuid();

  final AppDatabase _db;
  final CryptoService _crypto;

  Future<String> exportToJson(String passphrase) async {
    final rows = await _db.select(_db.documents).get();
    final keyBytes = await _crypto.exportRawKeyBytes();
    final keyWrap = await _crypto.wrapKeyWithPassphrase(keyBytes, passphrase);

    final documents = <Map<String, dynamic>>[];
    for (final row in rows) {
      final attachments = await (_db.select(
        _db.attachments,
      )..where((t) => t.documentId.equals(row.id))).get();

      final attachmentMaps = <Map<String, String>>[];
      for (final attachment in attachments) {
        final data = await _readFileBase64(attachment.filePath);
        if (data != null) {
          attachmentMaps.add({
            'fileName': attachment.fileName,
            'dataBase64': data,
          });
        }
      }

      documents.add({
        'id': row.id,
        'title': row.title,
        'category': row.category.name,
        'documentNumber': row.documentNumber,
        'issueDate': row.issueDate?.toIso8601String(),
        'expiryDate': row.expiryDate?.toIso8601String(),
        'notes': row.notes,
        'reminderDaysBefore': row.reminderDaysBefore,
        'createdAt': row.createdAt.toIso8601String(),
        'updatedAt': row.updatedAt.toIso8601String(),
        'attachments': attachmentMaps,
      });
    }

    return jsonEncode({
      'formatVersion': _formatVersion,
      'createdAt': DateTime.now().toIso8601String(),
      'keyWrap': keyWrap,
      'documents': documents,
    });
  }

  /// Writes [exportToJson]'s output to `<app documents>/backups/`, timestamped.
  /// Returns the file path.
  Future<String> createBackupFile(String passphrase) async {
    final json = await exportToJson(passphrase);
    final docsDir = await getApplicationDocumentsDirectory();
    final backupsDir = Directory(p.join(docsDir.path, 'backups'));
    await backupsDir.create(recursive: true);

    final timestamp = DateTime.now().toIso8601String().replaceAll(
      RegExp('[:.]'),
      '-',
    );
    final file = File(
      p.join(backupsDir.path, 'onevault_backup_$timestamp.json'),
    );
    await file.writeAsString(json);
    return file.path;
  }

  /// Restores documents (and attachments) from [json], protected by
  /// [passphrase]. Returns the number of documents restored. Throws
  /// [BackupException] on a wrong passphrase, corrupt file, or unsupported
  /// format version. Restoring a document that already exists (same id)
  /// replaces its attachments rather than duplicating them.
  Future<int> importFromJson(String json, String passphrase) async {
    final Map<String, dynamic> payload;
    try {
      payload = jsonDecode(json) as Map<String, dynamic>;
    } on FormatException {
      throw BackupException('This file is not a valid OneVault backup.');
    }

    final formatVersion = payload['formatVersion'];
    if (formatVersion != 1 && formatVersion != 2) {
      throw BackupException(
        'Unsupported backup format version: $formatVersion',
      );
    }

    final keyWrap = payload['keyWrap'] as Map<String, dynamic>;
    final Uint8List keyBytes;
    try {
      keyBytes = await _crypto.unwrapKeyWithPassphrase(keyWrap, passphrase);
    } catch (_) {
      throw BackupException('Incorrect passphrase.');
    }
    await _crypto.importRawKeyBytes(keyBytes);

    final docsDir = await getApplicationDocumentsDirectory();
    final attachmentsDir = Directory(p.join(docsDir.path, 'attachments'));
    await attachmentsDir.create(recursive: true);

    final documents = payload['documents'] as List<dynamic>;
    var count = 0;
    for (final raw in documents) {
      final map = raw as Map<String, dynamic>;
      final documentId = map['id'] as String;

      await _db
          .into(_db.documents)
          .insertOnConflictUpdate(
            DocumentsCompanion.insert(
              id: documentId,
              title: map['title'] as String,
              category: DocumentCategory.values.byName(
                map['category'] as String,
              ),
              documentNumber: Value(map['documentNumber'] as String?),
              issueDate: Value(_parseDate(map['issueDate'])),
              expiryDate: Value(_parseDate(map['expiryDate'])),
              notes: Value(map['notes'] as String?),
              reminderDaysBefore: Value(map['reminderDaysBefore'] as int),
              createdAt: _parseDate(map['createdAt'])!,
              updatedAt: _parseDate(map['updatedAt'])!,
            ),
          );

      await _replaceAttachments(
        documentId,
        attachmentsDir,
        _attachmentMapsFor(formatVersion, map),
      );
      count++;
    }
    return count;
  }

  List<Map<String, dynamic>> _attachmentMapsFor(
    dynamic formatVersion,
    Map<String, dynamic> doc,
  ) {
    if (formatVersion == 2) {
      return (doc['attachments'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>();
    }
    // Format version 1: a single nullable `attachment` field.
    final legacy = doc['attachment'] as Map<String, dynamic>?;
    return legacy == null ? const [] : [legacy];
  }

  Future<void> _replaceAttachments(
    String documentId,
    Directory attachmentsDir,
    List<Map<String, dynamic>> attachmentMaps,
  ) async {
    final existing = await (_db.select(
      _db.attachments,
    )..where((t) => t.documentId.equals(documentId))).get();
    for (final old in existing) {
      await (_db.delete(
        _db.attachments,
      )..where((t) => t.id.equals(old.id))).go();
      await _deleteFileQuietly(old.filePath);
    }

    for (final attachmentMap in attachmentMaps) {
      final fileName = attachmentMap['fileName'] as String?;
      final dataBase64 = attachmentMap['dataBase64'] as String?;
      if (fileName == null || dataBase64 == null) continue;

      final filePath = p.join(
        attachmentsDir.path,
        '${_uuid.v4()}${p.extension(fileName)}',
      );
      await File(filePath).writeAsBytes(base64Decode(dataBase64));

      await _db
          .into(_db.attachments)
          .insert(
            AttachmentsCompanion.insert(
              id: _uuid.v4(),
              documentId: documentId,
              filePath: filePath,
              fileName: fileName,
              createdAt: DateTime.now(),
            ),
          );
    }
  }

  Future<String?> _readFileBase64(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return null;
    return base64Encode(await file.readAsBytes());
  }

  Future<void> _deleteFileQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Best-effort cleanup.
    }
  }

  DateTime? _parseDate(dynamic value) =>
      value == null ? null : DateTime.parse(value as String);
}

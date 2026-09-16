import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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

/// Exports/imports all documents as a single passphrase-protected JSON file.
///
/// Document fields that are already encrypted at rest (documentNumber,
/// notes, attachment files) are copied through as ciphertext unchanged —
/// only the app's data-encryption key itself is wrapped with the backup
/// passphrase, so nothing in the backup file is ever plaintext-sensitive.
/// See SECURITY.md and DECISIONS.md.
class BackupService {
  BackupService(this._db, {CryptoService? crypto}) : _crypto = crypto ?? CryptoService.instance;

  static const _formatVersion = 1;

  final AppDatabase _db;
  final CryptoService _crypto;

  Future<String> exportToJson(String passphrase) async {
    final rows = await _db.select(_db.documents).get();
    final keyBytes = await _crypto.exportRawKeyBytes();
    final keyWrap = await _crypto.wrapKeyWithPassphrase(keyBytes, passphrase);

    final documents = <Map<String, dynamic>>[];
    for (final row in rows) {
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
        'attachment': await _readAttachment(row.filePath),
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

    final timestamp = DateTime.now().toIso8601String().replaceAll(RegExp('[:.]'), '-');
    final file = File(p.join(backupsDir.path, 'veyra_backup_$timestamp.json'));
    await file.writeAsString(json);
    return file.path;
  }

  /// Restores documents from [json], protected by [passphrase]. Returns the
  /// number of documents restored. Throws [BackupException] on a wrong
  /// passphrase, corrupt file, or unsupported format version.
  Future<int> importFromJson(String json, String passphrase) async {
    final Map<String, dynamic> payload;
    try {
      payload = jsonDecode(json) as Map<String, dynamic>;
    } on FormatException {
      throw BackupException('This file is not a valid Veyra backup.');
    }

    final formatVersion = payload['formatVersion'];
    if (formatVersion != _formatVersion) {
      throw BackupException('Unsupported backup format version: $formatVersion');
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
      final filePath = await _writeAttachment(attachmentsDir, map['attachment']);

      await _db.into(_db.documents).insertOnConflictUpdate(
            DocumentsCompanion.insert(
              id: map['id'] as String,
              title: map['title'] as String,
              category: DocumentCategory.values.byName(map['category'] as String),
              documentNumber: Value(map['documentNumber'] as String?),
              issueDate: Value(_parseDate(map['issueDate'])),
              expiryDate: Value(_parseDate(map['expiryDate'])),
              notes: Value(map['notes'] as String?),
              filePath: Value(filePath),
              reminderDaysBefore: Value(map['reminderDaysBefore'] as int),
              createdAt: _parseDate(map['createdAt'])!,
              updatedAt: _parseDate(map['updatedAt'])!,
            ),
          );
      count++;
    }
    return count;
  }

  Future<Map<String, String>?> _readAttachment(String? filePath) async {
    if (filePath == null) return null;
    final file = File(filePath);
    if (!await file.exists()) return null;
    return {
      'fileName': p.basename(filePath),
      'dataBase64': base64Encode(await file.readAsBytes()),
    };
  }

  Future<String?> _writeAttachment(Directory attachmentsDir, dynamic attachment) async {
    if (attachment == null) return null;
    final map = attachment as Map<String, dynamic>;
    final filePath = p.join(attachmentsDir.path, map['fileName'] as String);
    await File(filePath).writeAsBytes(base64Decode(map['dataBase64'] as String));
    return filePath;
  }

  DateTime? _parseDate(dynamic value) => value == null ? null : DateTime.parse(value as String);
}

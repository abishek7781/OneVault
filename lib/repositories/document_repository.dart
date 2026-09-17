import 'dart:io';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../data/database.dart';
import '../services/crypto_service.dart';

/// Repository for document CRUD. The UI/state layer talks only to this,
/// never to the Drift database directly (see ARCHITECTURE.md).
///
/// `documentNumber` and `notes` are encrypted at rest (see DECISIONS.md for
/// why those two columns and not the whole table) — this class transparently
/// encrypts on write and decrypts on read so the rest of the app only ever
/// sees plaintext.
class DocumentRepository {
  DocumentRepository(this._db, {CryptoService? crypto})
    : _crypto = crypto ?? CryptoService.instance;

  final AppDatabase _db;
  final CryptoService _crypto;
  static const _uuid = Uuid();

  Stream<List<Document>> watchAll() {
    return (_db.select(_db.documents)
          ..orderBy([(t) => OrderingTerm.asc(t.expiryDate)]))
        .watch()
        .asyncMap((rows) => Future.wait(rows.map(_decrypted)));
  }

  Future<List<Document>> getAll() async {
    final rows = await (_db.select(
      _db.documents,
    )..orderBy([(t) => OrderingTerm.asc(t.expiryDate)])).get();
    return Future.wait(rows.map(_decrypted));
  }

  Future<Document?> getById(String id) async {
    final row = await (_db.select(
      _db.documents,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _decrypted(row);
  }

  Future<String> create(DocumentsCompanion draft) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    await _db
        .into(_db.documents)
        .insert(
          (await _encrypted(draft)).copyWith(
            id: Value(id),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return id;
  }

  Future<void> update(String id, DocumentsCompanion changes) async {
    await (_db.update(_db.documents)..where((t) => t.id.equals(id))).write(
      (await _encrypted(changes)).copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  /// Deletes the document, its attachment rows (DB cascade), and their
  /// underlying encrypted files on disk.
  Future<void> delete(String id) async {
    final attachments = await getAttachments(id);
    await (_db.delete(_db.documents)..where((t) => t.id.equals(id))).go();
    for (final attachment in attachments) {
      await _deleteFileQuietly(attachment.filePath);
    }
  }

  Stream<List<Attachment>> watchAttachments(String documentId) {
    return (_db.select(_db.attachments)
          ..where((t) => t.documentId.equals(documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch();
  }

  Future<List<Attachment>> getAttachments(String documentId) {
    return (_db.select(_db.attachments)
          ..where((t) => t.documentId.equals(documentId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
  }

  Future<String> addAttachment(
    String documentId, {
    required String filePath,
    required String fileName,
  }) async {
    final id = _uuid.v4();
    await _db
        .into(_db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            id: id,
            documentId: documentId,
            filePath: filePath,
            fileName: fileName,
            createdAt: DateTime.now(),
          ),
        );
    return id;
  }

  /// Removes the attachment row and deletes its underlying encrypted file.
  Future<void> removeAttachment(String attachmentId) async {
    final row = await (_db.select(
      _db.attachments,
    )..where((t) => t.id.equals(attachmentId))).getSingleOrNull();
    await (_db.delete(
      _db.attachments,
    )..where((t) => t.id.equals(attachmentId))).go();
    if (row != null) {
      await _deleteFileQuietly(row.filePath);
    }
  }

  Future<void> _deleteFileQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Best-effort cleanup — a missing/locked file shouldn't block the
      // document/attachment row from being removed.
    }
  }

  Future<Document> _decrypted(Document row) async {
    return row.copyWith(
      documentNumber: Value(await _decryptNullable(row.documentNumber)),
      notes: Value(await _decryptNullable(row.notes)),
    );
  }

  Future<DocumentsCompanion> _encrypted(DocumentsCompanion companion) async {
    return companion.copyWith(
      documentNumber: companion.documentNumber.present
          ? Value(await _encryptNullable(companion.documentNumber.value))
          : companion.documentNumber,
      notes: companion.notes.present
          ? Value(await _encryptNullable(companion.notes.value))
          : companion.notes,
    );
  }

  Future<String?> _encryptNullable(String? value) =>
      value == null ? Future.value(null) : _crypto.encryptText(value);

  Future<String?> _decryptNullable(String? value) =>
      value == null ? Future.value(null) : _crypto.decryptText(value);
}

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../data/database.dart';

/// Repository for document CRUD. The UI/state layer talks only to this,
/// never to the Drift database directly (see ARCHITECTURE.md).
class DocumentRepository {
  DocumentRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<Document>> watchAll() {
    return (_db.select(_db.documents)
          ..orderBy([(t) => OrderingTerm.asc(t.expiryDate)]))
        .watch();
  }

  Future<Document?> getById(String id) {
    return (_db.select(_db.documents)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<String> create(DocumentsCompanion draft) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    await _db.into(_db.documents).insert(
          draft.copyWith(
            id: Value(id),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return id;
  }

  Future<void> update(String id, DocumentsCompanion changes) async {
    await (_db.update(_db.documents)..where((t) => t.id.equals(id))).write(
      changes.copyWith(updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> delete(String id) async {
    await (_db.delete(_db.documents)..where((t) => t.id.equals(id))).go();
  }
}

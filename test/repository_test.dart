import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:veyra/data/database.dart';
import 'package:veyra/repositories/document_repository.dart';

void main() {
  late AppDatabase db;
  late DocumentRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = DocumentRepository(db);
  });

  tearDown(() => db.close());

  test('create then getById returns the document', () async {
    final id = await repo.create(
      DocumentsCompanion(
        title: const Value('Passport'),
        category: const Value(DocumentCategory.passport),
      ),
    );

    final doc = await repo.getById(id);

    expect(doc, isNotNull);
    expect(doc!.title, 'Passport');
    expect(doc.category, DocumentCategory.passport);
  });

  test('watchAll emits inserted documents ordered by expiry', () async {
    await repo.create(DocumentsCompanion(
      title: const Value('Later'),
      category: const Value(DocumentCategory.other),
      expiryDate: Value(DateTime(2030, 1, 1)),
    ));
    await repo.create(DocumentsCompanion(
      title: const Value('Sooner'),
      category: const Value(DocumentCategory.other),
      expiryDate: Value(DateTime(2025, 1, 1)),
    ));

    final docs = await repo.watchAll().first;

    expect(docs.map((d) => d.title).toList(), ['Sooner', 'Later']);
  });

  test('delete removes the document', () async {
    final id = await repo.create(
      DocumentsCompanion(
        title: const Value('Temp'),
        category: const Value(DocumentCategory.other),
      ),
    );

    await repo.delete(id);

    expect(await repo.getById(id), isNull);
  });
}

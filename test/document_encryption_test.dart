import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:veyra/data/database.dart';
import 'package:veyra/repositories/document_repository.dart';

import 'support/fake_secure_storage.dart';

void main() {
  setUp(() {
    FlutterSecureStoragePlatform.instance = FakeSecureStorage();
  });

  test('documentNumber and notes round-trip through encryption', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DocumentRepository(db);

    final id = await repo.create(
      DocumentsCompanion(
        title: const Value('Passport'),
        category: const Value(DocumentCategory.passport),
        documentNumber: const Value('X1234567'),
        notes: const Value('renew before trip'),
      ),
    );

    final saved = await repo.getById(id);

    expect(saved!.documentNumber, 'X1234567');
    expect(saved.notes, 'renew before trip');
  });

  test('documentNumber is not stored as plaintext', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DocumentRepository(db);

    await repo.create(
      DocumentsCompanion(
        title: const Value('Passport'),
        category: const Value(DocumentCategory.passport),
        documentNumber: const Value('SECRET123'),
      ),
    );

    final rawRow = await db.select(db.documents).getSingle();
    expect(rawRow.documentNumber, isNot(contains('SECRET123')));
  });
}

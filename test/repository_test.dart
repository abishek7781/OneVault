import 'dart:io';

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
    await repo.create(
      DocumentsCompanion(
        title: const Value('Later'),
        category: const Value(DocumentCategory.other),
        expiryDate: Value(DateTime(2030, 1, 1)),
      ),
    );
    await repo.create(
      DocumentsCompanion(
        title: const Value('Sooner'),
        category: const Value(DocumentCategory.other),
        expiryDate: Value(DateTime(2025, 1, 1)),
      ),
    );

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

  test(
    'addAttachment/getAttachments/removeAttachment manage rows and files',
    () async {
      final id = await repo.create(
        DocumentsCompanion(
          title: const Value('Passport'),
          category: const Value(DocumentCategory.passport),
        ),
      );

      final tempFile = File(
        '${Directory.systemTemp.path}/veyra_repo_test_${DateTime.now().microsecondsSinceEpoch}.txt',
      )..writeAsStringSync('fake encrypted bytes');
      addTearDown(() {
        if (tempFile.existsSync()) tempFile.deleteSync();
      });

      final attachmentId = await repo.addAttachment(
        id,
        filePath: tempFile.path,
        fileName: 'scan.txt',
      );

      final attachments = await repo.getAttachments(id);
      expect(attachments, hasLength(1));
      expect(attachments.single.id, attachmentId);
      expect(attachments.single.fileName, 'scan.txt');

      await repo.removeAttachment(attachmentId);

      expect(await repo.getAttachments(id), isEmpty);
      expect(tempFile.existsSync(), isFalse);
    },
  );

  test('deleting a document deletes its attachment files', () async {
    final id = await repo.create(
      DocumentsCompanion(
        title: const Value('Passport'),
        category: const Value(DocumentCategory.passport),
      ),
    );
    final tempFile = File(
      '${Directory.systemTemp.path}/veyra_repo_test_del_${DateTime.now().microsecondsSinceEpoch}.txt',
    )..writeAsStringSync('fake encrypted bytes');
    addTearDown(() {
      if (tempFile.existsSync()) tempFile.deleteSync();
    });

    await repo.addAttachment(id, filePath: tempFile.path, fileName: 'scan.txt');

    await repo.delete(id);

    expect(tempFile.existsSync(), isFalse);
  });
}

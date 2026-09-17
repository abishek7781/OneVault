import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'package:veyra/data/database.dart';
import 'package:veyra/repositories/document_repository.dart';
import 'package:veyra/services/backup_service.dart';
import 'package:veyra/services/crypto_service.dart';

import 'support/fake_path_provider.dart';
import 'support/fake_secure_storage.dart';

Future<String> _encryptedFile(
  Directory tempDir,
  String name,
  String content,
) async {
  final source = File('${tempDir.path}/$name.src')..writeAsStringSync(content);
  final stored = File('${tempDir.path}/attachments/$name');
  await stored.parent.create(recursive: true);
  await CryptoService.instance.encryptFile(source, stored);
  return stored.path;
}

void main() {
  late Directory tempDir;

  setUp(() {
    FlutterSecureStoragePlatform.instance = FakeSecureStorage();
    tempDir = Directory.systemTemp.createTempSync('veyra_backup_test');
    PathProviderPlatform.instance = FakePathProvider(tempDir.path);
  });

  tearDown(() {
    tempDir.deleteSync(recursive: true);
  });

  test(
    'export then import round-trips documents and multiple attachments',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DocumentRepository(db);
      final backup = BackupService(db);

      final id = await repo.create(
        DocumentsCompanion(
          title: const Value('Passport'),
          category: const Value(DocumentCategory.passport),
          documentNumber: const Value('X1234567'),
          notes: const Value('renew soon'),
        ),
      );
      final scanPath = await _encryptedFile(
        tempDir,
        'scan.txt',
        'hello passport scan',
      );
      final photoPath = await _encryptedFile(
        tempDir,
        'photo.txt',
        'hello passport photo',
      );
      await repo.addAttachment(id, filePath: scanPath, fileName: 'scan.txt');
      await repo.addAttachment(id, filePath: photoPath, fileName: 'photo.txt');

      final json = await backup.exportToJson('correct horse battery staple');

      // Simulate a different device/install that already has a different key.
      await CryptoService.instance.importRawKeyBytes(
        Uint8List.fromList(List.filled(32, 7)),
      );

      final freshDb = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(freshDb.close);
      final freshRepo = DocumentRepository(freshDb);
      final freshBackup = BackupService(freshDb);

      final count = await freshBackup.importFromJson(
        json,
        'correct horse battery staple',
      );
      expect(count, 1);

      final rows = await freshRepo.watchAll().first;
      expect(rows, hasLength(1));
      expect(rows.single.title, 'Passport');
      expect(rows.single.documentNumber, 'X1234567');
      expect(rows.single.notes, 'renew soon');

      final attachments = await freshRepo.getAttachments(rows.single.id);
      expect(attachments, hasLength(2));
      final byName = {for (final a in attachments) a.fileName: a};

      final scanBytes = await CryptoService.instance.decryptFileBytes(
        File(byName['scan.txt']!.filePath),
      );
      expect(String.fromCharCodes(scanBytes), 'hello passport scan');
      final photoBytes = await CryptoService.instance.decryptFileBytes(
        File(byName['photo.txt']!.filePath),
      );
      expect(String.fromCharCodes(photoBytes), 'hello passport photo');
    },
  );

  test(
    'restoring the same backup twice replaces attachments instead of duplicating',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = DocumentRepository(db);
      final backup = BackupService(db);

      final id = await repo.create(
        DocumentsCompanion(
          title: const Value('Passport'),
          category: const Value(DocumentCategory.passport),
        ),
      );
      final scanPath = await _encryptedFile(tempDir, 'scan.txt', 'hello scan');
      await repo.addAttachment(id, filePath: scanPath, fileName: 'scan.txt');

      final json = await backup.exportToJson('passphrase123');

      await backup.importFromJson(json, 'passphrase123');
      await backup.importFromJson(json, 'passphrase123');

      final attachments = await repo.getAttachments(id);
      expect(attachments, hasLength(1));
    },
  );

  test('imports a legacy (v1) single-attachment backup', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final backup = BackupService(db);

    final keyBytes = await CryptoService.instance.exportRawKeyBytes();
    final keyWrap = await CryptoService.instance.wrapKeyWithPassphrase(
      keyBytes,
      'legacy-pass',
    );
    final now = DateTime.now().toIso8601String();

    final legacyJson = jsonEncode({
      'formatVersion': 1,
      'createdAt': now,
      'keyWrap': keyWrap,
      'documents': [
        {
          'id': 'legacy-doc-1',
          'title': 'Old Passport',
          'category': 'passport',
          'documentNumber': null,
          'issueDate': null,
          'expiryDate': null,
          'notes': null,
          'reminderDaysBefore': 30,
          'createdAt': now,
          'updatedAt': now,
          'attachment': {
            'fileName': 'legacy.txt',
            'dataBase64': base64Encode(utf8.encode('legacy attachment bytes')),
          },
        },
      ],
    });

    final count = await backup.importFromJson(legacyJson, 'legacy-pass');
    expect(count, 1);

    final repo = DocumentRepository(db);
    final doc = await repo.getById('legacy-doc-1');
    expect(doc?.title, 'Old Passport');

    final attachments = await repo.getAttachments('legacy-doc-1');
    expect(attachments, hasLength(1));
    expect(attachments.single.fileName, 'legacy.txt');
  });

  test('wrong passphrase throws BackupException', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DocumentRepository(db);
    final backup = BackupService(db);

    await repo.create(
      DocumentsCompanion(
        title: const Value('Passport'),
        category: const Value(DocumentCategory.passport),
      ),
    );

    final json = await backup.exportToJson('right passphrase');

    expect(
      () => backup.importFromJson(json, 'wrong passphrase'),
      throwsA(isA<BackupException>()),
    );
  });
}

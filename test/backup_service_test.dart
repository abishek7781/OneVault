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

  test('export then import round-trips documents and attachments', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DocumentRepository(db);
    final backup = BackupService(db);

    // A real attachment file, encrypted the same way the form screen does.
    final attachmentSource = File('${tempDir.path}/source.txt')
      ..writeAsStringSync('hello passport scan');
    final attachmentStored = File('${tempDir.path}/attachments/stored.txt');
    await attachmentStored.parent.create(recursive: true);
    await CryptoService.instance.encryptFile(attachmentSource, attachmentStored);

    await repo.create(DocumentsCompanion(
      title: const Value('Passport'),
      category: const Value(DocumentCategory.passport),
      documentNumber: const Value('X1234567'),
      notes: const Value('renew soon'),
      filePath: Value(attachmentStored.path),
    ));

    final json = await backup.exportToJson('correct horse battery staple');

    // Simulate a different device/install that already has a different key.
    await CryptoService.instance.importRawKeyBytes(Uint8List.fromList(List.filled(32, 7)));

    final freshDb = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(freshDb.close);
    final freshRepo = DocumentRepository(freshDb);
    final freshBackup = BackupService(freshDb);

    final count = await freshBackup.importFromJson(json, 'correct horse battery staple');
    expect(count, 1);

    final rows = await freshRepo.watchAll().first;
    expect(rows, hasLength(1));
    expect(rows.single.title, 'Passport');
    expect(rows.single.documentNumber, 'X1234567');
    expect(rows.single.notes, 'renew soon');

    final restoredBytes =
        await CryptoService.instance.decryptFileBytes(File(rows.single.filePath!));
    expect(String.fromCharCodes(restoredBytes), 'hello passport scan');
  });

  test('wrong passphrase throws BackupException', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DocumentRepository(db);
    final backup = BackupService(db);

    await repo.create(DocumentsCompanion(
      title: const Value('Passport'),
      category: const Value(DocumentCategory.passport),
    ));

    final json = await backup.exportToJson('right passphrase');

    expect(
      () => backup.importFromJson(json, 'wrong passphrase'),
      throwsA(isA<BackupException>()),
    );
  });
}

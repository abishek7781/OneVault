import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

/// Categories a document can belong to.
enum DocumentCategory {
  passport,
  nationalId,
  visa,
  drivingLicense,
  insurance,
  warranty,
  subscription,
  other,
}

class Documents extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get category => textEnum<DocumentCategory>()();
  TextColumn get documentNumber => text().nullable()();
  DateTimeColumn get issueDate => dateTime().nullable()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  TextColumn get notes => text().nullable()();
  // Deprecated since schema v2 (see Attachments below) — no longer read or
  // written by app code. Left in place rather than DROP COLUMN'd, since
  // that needs a modern-enough bundled SQLite on every platform and this
  // column is otherwise harmless. See DATABASE.md.
  TextColumn get filePath => text().nullable()();
  IntColumn get reminderDaysBefore => integer().withDefault(const Constant(30))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A single file attached to a document. A document can have any number of
/// these (added in schema v2 — see DATABASE.md).
class Attachments extends Table {
  TextColumn get id => text()();
  TextColumn get documentId =>
      text().references(Documents, #id, onDelete: KeyAction.cascade)();
  TextColumn get filePath => text()();
  TextColumn get fileName => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Documents, Attachments])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(attachments);
            // Carry forward any single legacy attachment into the new table.
            final rows = await customSelect(
              'SELECT id, file_path FROM documents WHERE file_path IS NOT NULL',
            ).get();
            const uuid = Uuid();
            for (final row in rows) {
              final documentId = row.read<String>('id');
              final filePath = row.read<String>('file_path');
              await into(attachments).insert(
                AttachmentsCompanion.insert(
                  id: uuid.v4(),
                  documentId: documentId,
                  filePath: filePath,
                  fileName: p.basename(filePath),
                  createdAt: DateTime.now(),
                ),
              );
            }
          }
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'veyra.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

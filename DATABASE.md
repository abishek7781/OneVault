# Veyra — Database Schema

Drift (SQLite). Defined in `lib/data/database.dart`.

## `documents` table

| Column               | Type     | Notes                                      |
|----------------------|----------|---------------------------------------------|
| id                   | text     | UUID, primary key                          |
| title                | text     | required                                    |
| category             | text     | enum name, see `DocumentCategory`          |
| documentNumber       | text?    | e.g. passport/policy number                |
| issueDate            | dateTime?|                                             |
| expiryDate           | dateTime?| nullable — not all documents expire        |
| notes                | text?    |                                             |
| filePath             | text?    | **deprecated since v2** — unused, see below |
| reminderDaysBefore   | int      | default 30, used by Phase 5 reminders      |
| createdAt            | dateTime | set on insert                              |
| updatedAt            | dateTime | set on insert/update                       |

## `attachments` table (v2)

A document can have any number of attached files. One row per file.

| Column     | Type     | Notes                                            |
|------------|----------|---------------------------------------------------|
| id         | text     | UUID, primary key                                |
| documentId | text     | FK → `documents.id`, `ON DELETE CASCADE`         |
| filePath   | text     | path to the encrypted file on disk               |
| fileName   | text     | original display name (shown in the UI)          |
| createdAt  | dateTime | set on insert                                    |

`ON DELETE CASCADE` removes the DB row when its document is deleted, but
**not** the underlying file — `DocumentRepository.delete()` explicitly
deletes each attachment's file from disk before/around the DB delete (see
`repositories/document_repository.dart`). Same for
`DocumentRepository.removeAttachment()`.

## Migrations

- **v1** (initial): `documents` table only, single `filePath` per document.
- **v2**: added `attachments` table (multiple files per document). The
  `onUpgrade` migration copies any existing `documents.filePath` into a new
  `attachments` row, then leaves the `filePath` column in place — unused by
  app code from v2 onward, not `DROP COLUMN`'d. See DECISIONS.md for why.

Bump `schemaVersion` in `database.dart` and add a migration step for any
future change — never edit a released schema version in place.

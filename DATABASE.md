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
| filePath             | text?    | path to attached scan/photo, if any        |
| reminderDaysBefore   | int      | default 30, used by Phase 5 reminders      |
| createdAt            | dateTime | set on insert                              |
| updatedAt            | dateTime | set on insert/update                       |

## Migrations

Schema version 1 (initial). Bump `schemaVersion` in `database.dart` and add
a migration step for any future change — never edit a released schema
version in place.

# Veyra — Architecture

## Layers

- `lib/data/` — Drift database, tables, DAOs (persistence only).
- `lib/repositories/` — repository classes wrapping DAOs; the only thing the
  UI/state layer talks to. Keeps Drift specifics out of the UI.
- `lib/providers/` — Riverpod providers exposing repositories and app state.
- `lib/features/<feature>/` — one folder per feature (`home`, `dashboard`,
  `documents`, `backup`, ...), each with its own screens/widgets. `home`
  holds `HomeShell`, the top-level bottom-nav tab container (`main.dart`'s
  `home:` widget). `documents/document_tile.dart` is shared between the
  dashboard and the document list so status coloring/navigation stay in
  one place.
- `lib/models/` — plain Dart models/logic used outside the DB layer where
  Drift's generated row classes aren't a good fit (e.g. `expiry_status.dart`).
- `lib/services/` — platform-facing services with side effects outside the
  DB (e.g. `notification_service.dart`). Called from the feature/UI layer,
  not from repositories — repositories stay data-only.

## State management

Riverpod (`flutter_riverpod`). Reasoning in [DECISIONS.md](DECISIONS.md).

## Persistence

Drift (SQLite) for structured document metadata. Reasoning in
[DECISIONS.md](DECISIONS.md); schema in [DATABASE.md](DATABASE.md).

Attached files (scans/photos of documents) are stored as files in the app's
private storage directory (via `path_provider`), with only the file path
recorded in the database. See [SECURITY.md](SECURITY.md) for the current
state of at-rest protection for these files.

## Notifications

`NotificationService` (`lib/services/notification_service.dart`) wraps
`flutter_local_notifications`. One reminder per document, scheduled for
`reminderDaysBefore` days before `expiryDate` at 9am local time; it's
(re)scheduled on save and cancelled on delete, from the document form
screen. See [DECISIONS.md](DECISIONS.md) for the exact-alarm/reboot-survival
trade-off.

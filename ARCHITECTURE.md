# Veyra — Architecture

## Layers

- `lib/data/` — Drift database, tables, DAOs (persistence only).
- `lib/repositories/` — repository classes wrapping DAOs; the only thing the
  UI/state layer talks to. Keeps Drift specifics out of the UI.
- `lib/providers/` — Riverpod providers exposing repositories and app state.
- `lib/features/<feature>/` — one folder per feature (documents, dashboard,
  backup, ...), each with its own screens/widgets.
- `lib/models/` — plain Dart models used outside the DB layer where Drift's
  generated row classes aren't a good fit (e.g. UI-facing view models).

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

Local expiry reminders are planned via `flutter_local_notifications`
(Phase 5) — not yet implemented.

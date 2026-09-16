# Veyra — Architecture

## Layers

- `lib/data/` — Drift database, tables, DAOs (persistence only).
- `lib/repositories/` — repository classes wrapping DAOs; the only thing the
  UI/state layer talks to. Keeps Drift specifics out of the UI.
- `lib/providers/` — Riverpod providers exposing repositories and app state.
- `lib/features/<feature>/` — one folder per feature (`home`, `dashboard`,
  `documents`, `backup`, `settings`, ...), each with its own screens/widgets.
  `home` holds `HomeShell`, the top-level bottom-nav tab container
  (Dashboard/Documents/Settings — `main.dart`'s `home:` widget).
  `documents/document_tile.dart` is shared between the dashboard and the
  document list so status coloring/navigation stay in one place. `backup`
  is no longer a top-level tab — it's reached from `settings/`.
  `documents/document_view_screen.dart` is the read-only detail screen
  (tapping a document goes here first); `documents/document_form_screen.dart`
  is create/edit only, reached from the view screen's pencil icon or the
  "Add document" action. `documents/attachment_row.dart` and
  `documents/attachment_preview_screen.dart` are shared by both the view
  and edit screens. `settings/user_guide_screen.dart` is a static in-app
  help screen, linked from Settings.
- `lib/models/` — plain Dart models/logic used outside the DB layer where
  Drift's generated row classes aren't a good fit (e.g. `expiry_status.dart`).
- `lib/theme/` — visual design system: `app_theme.dart` (seed color, status
  color, standard Material light/dark `ThemeData`), `glass_theme.dart`
  (`GlassColors` — the fixed light/dark glassmorphism palettes, and
  `glassColorsProvider` which picks one from `isDarkModeProvider`),
  `app_background.dart` / `glass_card.dart` / `glass_input.dart` (the
  glassmorphic building blocks, all `ConsumerWidget`s reading
  `glassColorsProvider`), `tap_depth.dart` (press-down depth feedback),
  `icon_badge.dart` / `category_chip.dart` (small shared building blocks —
  circular tinted icon, rounded-pill label), `status_colors.dart`
  (`ExpiryStatus` → color). See [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).
- `lib/services/` — platform-facing services: `notification_service.dart`
  (local reminders), `app_lock_service.dart` (PIN/biometric gate), and
  `settings_service.dart` (display name + dark/light preference) are called
  from the feature/UI layer, never from repositories. The one exception is
  `crypto_service.dart`: encryption is a *persistence* concern (how data is
  stored, not what it means), so `DocumentRepository` calls it directly to
  transparently encrypt/decrypt on read/write — the rest of the app only
  ever sees plaintext. See [SECURITY.md](SECURITY.md).

## State management

Riverpod (`flutter_riverpod`). Reasoning in [DECISIONS.md](DECISIONS.md).

## Persistence

Drift (SQLite) for structured document metadata. Reasoning in
[DECISIONS.md](DECISIONS.md); schema in [DATABASE.md](DATABASE.md).

Attached files (scans/photos of documents) are stored as files in the app's
private storage directory (via `path_provider`), encrypted at rest, with
only the file path recorded in the database. See [SECURITY.md](SECURITY.md).

## Security

`CryptoService` (AES-256-GCM, pure Dart) and `AppLockService` (PIN +
optional biometric) live in `lib/services/`; the encryption key and PIN
hash are both stored via `flutter_secure_storage`. `main.dart` gates the
whole app behind `LockScreen` until `isUnlockedProvider` flips true. Full
rationale and current gaps in [SECURITY.md](SECURITY.md) and
[DECISIONS.md](DECISIONS.md).

## Notifications

`NotificationService` (`lib/services/notification_service.dart`) wraps
`flutter_local_notifications`. One reminder per document, scheduled for
`reminderDaysBefore` days before `expiryDate` at 9am local time; it's
(re)scheduled on save and cancelled on delete, from the document form
screen. See [DECISIONS.md](DECISIONS.md) for the exact-alarm/reboot-survival
trade-off.

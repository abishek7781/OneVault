# Changelog

## 2026-09-16

### Added
- Flutter project scaffold (iOS, Android, macOS, Windows, Linux)
- Project doc set (PROJECT_PLAN, ARCHITECTURE, SECURITY, DATABASE, BACKUP_FORMAT, DESIGN_SYSTEM, DECISIONS)
- Drift `documents` table + generated code (Phase 1)
- `DocumentRepository` CRUD over Drift, wired via Riverpod providers (Phase 2)
- Document list screen with empty state, replacing the counter demo (Phase 3)
- Repository unit tests and a widget smoke test for the list screen
- Add/edit document form (title, category, dates, notes, reminder window, file attach) with delete (Phase 4)
- List screen now navigates to the form to create or edit a document; category display labels
- Expiry status logic (`ExpiryStatus`: noExpiry/ok/expiringSoon/expired) with unit tests (Phase 5)
- Local notification reminders via `flutter_local_notifications`, scheduled/cancelled on document save/delete; list tile now color-codes expiring/expired documents
- Dashboard tab: expired/expiring-soon/total stat cards, expired and expiring-soon sections (Phase 6)
- Bottom nav (`HomeShell`) with Dashboard and Documents tabs; extracted shared `DocumentTile` used by both
- App lock: PIN (salted hash) + optional biometric via `local_auth`, gating the whole app (Phase 7)
- AES-256-GCM encryption at rest for attached files and the `documentNumber`/`notes` DB columns, via `CryptoService`; key stored in `flutter_secure_storage`
- Test fakes for `flutter_secure_storage`/`local_auth` platform interfaces so encryption/lock logic is unit-testable without real OS keychain/biometrics

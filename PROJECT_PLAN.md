# Veyra — Project Plan

Veyra is a secure document expiry vault: store important documents (passport,
ID, visa, insurance, license, warranty, subscriptions, ...) and get reminded
before they expire.

Stack: Flutter (mobile + desktop), Drift/SQLite for structured data, Riverpod
for state. See [ARCHITECTURE.md](ARCHITECTURE.md) and [DECISIONS.md](DECISIONS.md).

This file is the source of truth for progress. Status: `[ ]` not started,
`[~]` in progress, `[x]` complete.

## Phases

- [x] Phase 0 — Project setup (Flutter scaffold, git, doc set, dependencies)
- [x] Phase 1 — Document database model (Drift schema)
- [x] Phase 2 — Document repository (CRUD over Drift)
- [x] Phase 3 — Document list UI (browse, empty state)
- [x] Phase 4 — Add/Edit document flow (form + file/image attach)
- [x] Phase 5 — Expiry logic & local notifications/reminders
- [x] Phase 6 — Dashboard (upcoming/expired overview)
- [x] Phase 7 — Security hardening (encryption at rest, app lock)
- [x] Phase 8 — Backup & restore
- [x] Phase 9 — Design polish (apply DESIGN_SYSTEM.md)
- [x] Phase 10 — Testing pass & release prep

All ten planned phases are implemented, analyzer-clean, and covered by
`flutter test` (see CHANGELOG.md for what landed in each). The app is
feature-complete for a first usable build; it is **not** store-ready — see
"Before shipping to real users" below.

## Before shipping to real users

These are genuinely outside what a coding pass can finish — they need
design assets, store accounts, and/or human judgment calls this project
doesn't have inputs for yet. Tracked here so they aren't mistaken for
oversights:

- **App icon** — still the default Flutter icon on every platform. Needs
  real artwork (`flutter_launcher_icons` can generate all platform sizes
  once a source image exists).
- **Store listings** — screenshots, description copy, privacy policy URL
  (relevant given this app handles sensitive personal documents),
  App Store/Play Store/Microsoft Store/etc. developer accounts and signing.
- **Code signing** — iOS/macOS provisioning profiles, Android release
  keystore, none of which exist yet (debug-only so far).
- **Real-device verification** — this project has only been verified via
  `flutter analyze`/`flutter test` and static review in this environment;
  no iOS/Android/macOS/Windows/Linux build has actually been run on a real
  device or working simulator here (see SECURITY.md and DECISIONS.md for
  why, and what's covered by tests instead).
- **Security follow-ups** already flagged in [SECURITY.md](SECURITY.md):
  no brute-force lockout beyond a 1s throttle, no PIN-recovery flow,
  full-database encryption deferred.
- **Reminder reliability on Android reboot** — see [DECISIONS.md](DECISIONS.md).

## Notes

- Work one phase at a time; don't bundle unrelated phases into one change.
- Update this file's checkboxes as phases complete.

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

- [x] **App icon** — real artwork exists (`assets/icon/app_icon.png`) and is
  generated for iOS/Android/macOS/Windows via `flutter_launcher_icons`.
- [ ] **Store listings** — screenshots, description copy, keywords, support
  URL, and a **privacy policy URL** (required given this app handles
  sensitive personal documents) for both stores. Not started — see "App
  Store / Play Store submission" below for exactly what's needed.
- [~] **Code signing** — iOS/macOS have a real Apple Development team/
  certificate wired up (used for on-device debug testing), but there is
  **no distribution certificate, App Store provisioning profile, or
  Android release keystore** yet — Android's release build type still
  explicitly signs with the debug key
  (`android/app/build.gradle.kts`, flagged with a `TODO`).
- [x] **iOS real-device verification** — the app has been built, installed,
  and manually tested on a physical iPhone earlier in this project
  (including fixing a real Face ID crash found that way).
- [ ] **Android/macOS/Windows/Linux real-device verification** — only
  verified via `flutter build` (debug **and** release APK, and an unsigned
  macOS build) in this environment; no physical Android device, TestFlight/
  internal-testing build, or packaged Windows/Linux build has been run yet.
- **Security follow-ups** already flagged in [SECURITY.md](SECURITY.md):
  no brute-force lockout beyond a 1s throttle, no PIN-recovery flow,
  full-database encryption deferred.
- **Reminder reliability on Android reboot** — see [DECISIONS.md](DECISIONS.md).

## App Store / Play Store submission

The app itself now **builds successfully for both platforms**
(`flutter build ipa`/`flutter build apk`/`appbundle` — the debug-signing
and provisioning-profile gaps above are the only things stopping a real
release build). To actually submit, this project needs, from you:

**Both stores:**
- A **privacy policy URL** (a hosted page — required by both stores, and
  especially expected given OneVault stores personal documents; even a
  simple one stating "documents stay on-device, only leave via a backup
  you create yourself" would satisfy this, but it needs to be a real
  published page).
- Final **app name**, short description, full description, and a support
  contact (`AppConfig.supportEmail` in the app is currently a placeholder
  — see `lib/config/app_config.dart`).
- Screenshots for each store's required device sizes (can be generated
  from the Simulator/an emulator once you're ready).

**App Store (iOS) specifically:**
- An active **Apple Developer Program membership** ($99/year) — needed to
  create a distribution certificate + App Store provisioning profile and
  to get a real **App Store Connect app record + numeric App ID**
  (`AppConfig.iosAppStoreId` is currently empty, which is why "Rate
  OneVault" gracefully no-ops on iOS today).
- Answers for App Store Connect's **App Privacy** questionnaire (what data
  is collected — for OneVault, essentially none, since everything stays
  on-device) and an **export compliance** declaration (the app does use
  encryption — AES-256 at rest — which has a standard, low-friction
  declaration path for apps using only standard OS-provided crypto APIs,
  but it does need to be answered).

**Play Store (Android) specifically:**
- A **Google Play Developer account** ($25 one-time) and a real **release
  keystore** (`android/app/build.gradle.kts`'s release `signingConfig` is
  currently the debug key and must be replaced before a Play-bound build).
- Answers for Play Console's **Data Safety** form (same "essentially
  nothing leaves the device" answer as iOS's privacy questionnaire) and a
  **content rating** questionnaire.

None of this can be filled in or decided by a coding pass — they're
account-level/business decisions. Happy to prep the actual release builds
(`flutter build appbundle`, `flutter build ipa`) once real signing
credentials exist, but creating Apple/Google developer accounts, keystores,
and provisioning profiles has to happen through you directly (Apple/Google
require this to go through the account owner).

## Notes

- Work one phase at a time; don't bundle unrelated phases into one change.
- Update this file's checkboxes as phases complete.

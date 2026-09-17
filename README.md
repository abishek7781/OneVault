# OneVault

**Your Personal Vault — Store. Track. Be Reminded.**

OneVault is a cross-platform (mobile + desktop) app for securely storing
important documents — passports, IDs, visas, insurance, licenses,
warranties, subscriptions — and getting reminded before they expire.
Everything is encrypted and stored **on-device only**; nothing leaves the
device except through a passphrase-protected backup file you create
yourself.

Built with Flutter, targeting iOS, Android, macOS, Windows, and Linux from
a single codebase.

---

## Table of contents

- [Features](#features)
- [Tech stack](#tech-stack)
- [Prerequisites](#prerequisites)
- [Getting started](#getting-started)
- [Running the app](#running-the-app)
- [Building release output](#building-release-output)
- [Testing & code quality](#testing--code-quality)
- [Project structure](#project-structure)
- [Documentation](#documentation)
- [Known limitations / release readiness](#known-limitations--release-readiness)
- [Contributing](#contributing)

---

## Features

- Add, edit, and browse documents with category, dates, notes, and
  multiple file attachments (photos, scans, PDFs)
- Automatic expiry tracking with a dashboard summary (expired / expiring
  soon / total) and an "Upcoming Expiry" list
- Local push notifications: a one-time heads-up at a configurable number
  of days before expiry, plus a repeating daily reminder for the final
  14 days — delivered at a time of day you choose in Settings
- App lock: PIN (salted hash, never stored in plaintext) with optional
  biometric unlock (Face ID / Touch ID / Android biometrics)
- AES-256-GCM encryption at rest for attachments and sensitive fields
- Passphrase-protected backup & restore (portable between devices/platforms)
- Light / Dark / System theming, adjustable text size, a document search
  and category filters, and a fully non-glassmorphic, custom design system

See [CHANGELOG.md](CHANGELOG.md) for the full history of what's been built.

## Tech stack

| Concern              | Choice                                          |
|-----------------------|--------------------------------------------------|
| Framework             | [Flutter](https://flutter.dev) (mobile + desktop) |
| Language              | Dart                                              |
| State management      | [Riverpod](https://riverpod.dev)                  |
| Local database        | [Drift](https://drift.simonbinder.eu) (SQLite)    |
| Encryption            | `package:cryptography` (pure Dart AES-256-GCM)    |
| Secure key/PIN storage| `flutter_secure_storage` (Keychain/Keystore)      |
| Biometrics            | `local_auth`                                      |
| Notifications         | `flutter_local_notifications`                     |
| File picking          | `file_picker`                                     |

Full dependency list: [`pubspec.yaml`](pubspec.yaml). Architectural
rationale for these choices: [ARCHITECTURE.md](ARCHITECTURE.md) and
[DECISIONS.md](DECISIONS.md).

---

## Prerequisites

You need the **Flutter SDK** plus the native toolchain for whichever
platform(s) you're building for.

### Everyone (all platforms)

- **Flutter SDK** — `3.44.3` or newer (stable channel). This project's
  Dart SDK constraint is `^3.12.2` — [install Flutter](https://docs.flutter.dev/get-started/install),
  then verify your setup:
  ```bash
  flutter --version
  flutter doctor
  ```
  Resolve anything `flutter doctor` flags with a `✗` for the platform(s)
  you care about before continuing.
- **Git**

### macOS development machine

Required to build/run the **iOS** and **macOS** targets:

- **Xcode** (latest from the Mac App Store), plus the command-line tools:
  ```bash
  sudo xcode-select --switch /Applications/Xcode.app
  sudo xcodebuild -runFirstLaunch
  ```
- **CocoaPods** (installs the native iOS/macOS plugin dependencies):
  ```bash
  sudo gem install cocoapods
  ```
- For a **real iOS device**: an Apple ID signed into Xcode (free "Apple
  Development" signing is enough to run on your own device; a paid Apple
  Developer account is only needed for App Store distribution — see
  [Known limitations](#known-limitations--release-readiness)).

### Android development (from macOS, Windows, or Linux)

- **Android Studio** (includes the Android SDK/SDK Manager) —
  [download](https://developer.android.com/studio)
- Via Android Studio's SDK Manager, install:
  - Android SDK Platform matching `compileSdk` (currently API 36 — see
    `android/app/build.gradle.kts`)
  - Android SDK Command-line Tools + Platform-Tools
- A **JDK** — Android Studio bundles a compatible one; `flutter doctor`
  will tell you if it can't find one.
- Either a physical Android device (with USB debugging enabled) or an
  Android emulator (create one via Android Studio's Device Manager).

### Windows development machine

Required to build/run the **Windows** desktop target:

- **Visual Studio 2022** (the free Community edition works) with the
  **"Desktop development with C++"** workload installed — Flutter's
  Windows build uses MSVC, not just the Flutter SDK.
- Windows 10 SDK (installed as part of the C++ workload above).

### Linux development machine

Required to build/run the **Linux** desktop target:

- `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`, and
  `liblzma-dev` (exact package names vary by distro — see
  [Flutter's Linux setup docs](https://docs.flutter.dev/get-started/install/linux/desktop)).

---

## Getting started

```bash
git clone https://github.com/abishek7781/OneVault.git
cd OneVault

# Fetch all Dart/Flutter package dependencies (this reads pubspec.yaml —
# you do not need to install each package manually).
flutter pub get
```

If you're building for **iOS or macOS**, also install the native pod
dependencies (regenerate this any time you add/upgrade a plugin):

```bash
cd ios && pod install && cd ..
cd macos && pod install && cd ..
```

Check that everything is wired up correctly:

```bash
flutter doctor
flutter devices   # confirms Flutter can see a simulator/emulator/device
```

---

## Running the app

List available targets, then run against one of them:

```bash
flutter devices
```

```bash
# macOS desktop app
flutter run -d macos

# Windows desktop app
flutter run -d windows

# An iOS Simulator (macOS only) or a connected iPhone
flutter run -d <device-id-from-flutter-devices>

# An Android emulator or a connected Android device
flutter run -d <device-id-from-flutter-devices>
```

`flutter run` starts a debug build with hot reload (press `r` to hot
reload, `R` to hot restart, `q` to quit). For a real-device iOS run,
open `ios/Runner.xcworkspace` in Xcode at least once first to select your
signing team (Runner target → Signing & Capabilities).

---

## Building release output

These produce installable/distributable artifacts (as opposed to
`flutter run`, which is for development). Add `--release` for an
optimized build (smaller, no debug overhead) — this project currently
signs Android release builds with the **debug key** (no production
keystore exists yet), so a release APK installs fine for sideloading but
isn't Play Store-ready as-is. See
[Known limitations](#known-limitations--release-readiness).

```bash
# Android — a single installable APK
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk

# Android — an App Bundle (what the Play Store actually wants)
flutter build appbundle --release
# → build/app/outputs/bundle/release/app-release.aab

# iOS — requires a Mac with Xcode, and a signing team selected in Xcode
flutter build ipa --release
# → build/ios/ipa/*.ipa

# macOS desktop app
flutter build macos --release
# → build/macos/Build/Products/Release/OneVault.app

# Windows desktop app (must be run ON Windows)
flutter build windows --release
# → build/windows/x64/runner/Release/

# Linux desktop app (must be run ON Linux)
flutter build linux --release
# → build/linux/x64/release/bundle/
```

To regenerate the app icon (all platforms) after changing
`assets/icon/app_icon.png`:

```bash
dart run flutter_launcher_icons
```

---

## Testing & code quality

Run these before committing — they're also what CI/reviewers will expect
to pass:

```bash
dart format .        # auto-formats every .dart file
flutter analyze       # static analysis / lints — should report no issues
flutter test           # the full unit + widget test suite
```

If you change the Drift database schema (`lib/data/database.dart`),
regenerate the generated code:

```bash
dart run build_runner build --delete-conflicting-outputs
```

---

## Project structure

```
OneVault/
├── lib/                          Application source (Dart)
│   ├── main.dart                 Entry point: startup, theme, app-lifecycle/auto-lock
│   ├── config/                   Non-secret app-wide config (store IDs, support email)
│   ├── data/                     Drift database schema + generated code
│   ├── models/                   Plain data/enum models (expiry status, text scale)
│   ├── repositories/             Data-access layer between the DB and the rest of the app
│   ├── services/                 Platform/business services (crypto, lock, backup,
│   │                             notifications, settings persistence, store links)
│   ├── providers/                Riverpod providers wiring services/state into the UI
│   ├── theme/                    Design system: colors, spacing, radii, typography,
│   │                             shared widgets (AppCard, IconBadge, StatusPill, …)
│   └── features/                 One folder per screen/flow
│       ├── dashboard/            Home dashboard (greeting, hero card, stats, upcoming)
│       ├── documents/            Document list, add/edit form, detail view, attachments
│       ├── settings/             Settings and every settings sub-screen
│       ├── backup/               Backup & restore
│       ├── lock/                 PIN/biometric lock screen
│       └── home/                 Bottom-nav shell tying the tabs together
│
├── test/                         Unit + widget tests (mirrors lib/ where relevant)
│   └── support/                  Fake platform implementations used only in tests
│
├── assets/icon/                  Source app icon/emblem artwork
│
├── android/                      Android platform project (Gradle/Kotlin)
├── ios/                          iOS platform project (Xcode/Swift, CocoaPods)
├── macos/                        macOS platform project (Xcode/Swift, CocoaPods)
├── windows/                      Windows platform project (CMake/C++)
├── linux/                        Linux platform project (CMake/C++)
│
├── pubspec.yaml                  Package name, version, dependencies, assets
├── analysis_options.yaml         Lint rules (flutter_lints based)
└── *.md                          Project documentation — see below
```

## Documentation

This project keeps its design/architecture reasoning in version-controlled
docs rather than only in commit messages or someone's head. Read these
before making non-trivial changes:

| File | What's in it |
|---|---|
| [PROJECT_PLAN.md](PROJECT_PLAN.md) | Build phases completed, and what's left before a real store release |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Layering (UI → providers → repositories → data), why Riverpod/Drift |
| [DATABASE.md](DATABASE.md) | Schema, migrations |
| [SECURITY.md](SECURITY.md) | What's encrypted, what isn't, and why; known gaps |
| [BACKUP_FORMAT.md](BACKUP_FORMAT.md) | The backup file format and its versioning |
| [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) | Colors, typography, spacing, shared components |
| [DECISIONS.md](DECISIONS.md) | A running log of non-obvious decisions and *why* — the most important file if you're wondering "why is this built this way?" |
| [CHANGELOG.md](CHANGELOG.md) | Chronological log of what shipped |

## Known limitations / release readiness

The app **builds and runs successfully on every target**, but is not yet
submitted to any app store. See
[PROJECT_PLAN.md](PROJECT_PLAN.md#app-store--play-store-submission) for
the full checklist, in short:

- Android release builds are currently signed with the **debug key** — a
  real release keystore needs to be generated before a Play Store upload.
- No Apple Developer Program membership / App Store Connect record / iOS
  distribution certificate exists yet.
- No privacy policy URL, store screenshots, or listing copy yet.
- A few security hardening items are tracked as deliberate, documented
  gaps rather than oversights — see [SECURITY.md](SECURITY.md).

## Contributing

1. Read [DECISIONS.md](DECISIONS.md) first — many things that look like
   they could be "simplified" were built the way they are for a specific,
   documented reason (native build/signing constraints, a real bug that
   was fixed a particular way, a platform limitation, etc.).
2. Keep changes small and focused; update the relevant `.md` doc alongside
   a non-trivial code change, the same way the existing history does.
3. Before committing: `dart format .`, `flutter analyze`, `flutter test` —
   all three should be clean.
4. This project deliberately avoids adding new native/runtime
   dependencies casually, given this app's history of native build/signing
   issues across 5 platforms — if a change needs one, explain why in
   DECISIONS.md.

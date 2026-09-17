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
- Backup & restore: passphrase-protected JSON export/import via `BackupService`, new Backup tab in `HomeShell` (Phase 8)
- `AppTheme`: deep-blue seed color, proper light/dark themes (`ThemeMode.system`), shared `expiryStatusColor()` status-color mapping used by both the document tile and dashboard (Phase 9)
- App display name fixed to "Veyra" (was lowercase "veyra") in Android manifest, macOS product name, and Windows/Linux window titles; real `pubspec.yaml` description (Phase 10)
- `PROJECT_PLAN.md` "Before shipping to real users" section listing genuine pre-release gaps (app icon, store listings, code signing, real-device verification) (Phase 10)

### Notes
- All ten planned phases now implemented; see PROJECT_PLAN.md for the full status and what's still needed before a real release.

## 2026-09-17

### Added
- Glassmorphism visual redesign: fixed dark gradient backdrop (`AppBackground`) + frosted `GlassCard`, applied to Dashboard, Documents list, document form, Backup, and the PIN lock screen
- Dashboard: time-based greeting card ("Good morning/afternoon/evening") with a status summary, quick action (Add document)
- `TapDepth`: press-down scale on tappable glass cards for tactile "depth" feedback (see DECISIONS.md for why this isn't a 3D rendering package)
- PIN lock screen redesigned into a centered glass card with spaced/dotted PIN fields
- `homeTabIndexProvider`: lifted `HomeShell`'s tab index into Riverpod so other screens (e.g. dashboard quick actions) can switch tabs

### Fixed
- Caught and fixed a contrast bug before it shipped: a theme-derived gradient/tint would have made white glass-card text unreadable in some light/dark-mode × screen-position combinations (Material 3 inverts which tones are "light" between themes) — switched to fixed, non-adaptive colors for the glassmorphic layer
- Fixed a `ListTile`-inside-`GlassCard` Flutter warning (ink splashes hidden behind an intermediate decorated box) by correcting the Material/decoration nesting order in `GlassCard`

### Added (Settings, real theme toggle, notifications)
- PIN setup now also asks for a display name (`SettingsService`, stored via `flutter_secure_storage`); Dashboard greeting uses it ("Good morning, Abishek")
- New Settings tab (`SettingsScreen`), replacing the standalone Backup tab: profile (name, editable), **Dark mode toggle** (real light/dark glass palettes — see DECISIONS.md), Backup & restore (now reached from here), Change PIN (verify-then-set flow), Lock now, app version
- `GlassColors`/`glassColorsProvider`: two fixed light/dark palettes driving every glass screen plus `MaterialApp.themeMode`, replacing the single fixed dark-only palette from the first glassmorphism pass
- Dashboard: removed the Backup quick action (dashboard is now document-only, per request); added a notification bell (top-right) opening an in-app sheet of expired/expiring-soon documents, with a red-dot badge when non-empty
- `homeTabIndexProvider`-driven `HomeShell` now has 3 tabs: Dashboard, Documents, Settings
- Tests: `SettingsService` (name/dark-mode persistence), `SettingsScreen` (rows present, toggle updates state), updated `lock_screen_test.dart` for the name field and new setup copy

### Added (Multiple attachments, read-only view, attachment preview)
- New `attachments` table (schema v2) — a document can now have any number of attached files, not just one; Drift migration copies any existing single `filePath` forward, then leaves that column unused (see DATABASE.md/DECISIONS.md)
- `DocumentRepository`: `watchAttachments`/`getAttachments`/`addAttachment`/`removeAttachment`; `delete()` now cleans up attachment files from disk, not just DB rows
- New read-only `DocumentViewScreen` — tapping a document opens this first (title/category/dates/notes/attachments, all read-only), with a pencil icon (top right) to open the editable form
- New `AttachmentPreviewScreen` — decrypts and shows an attachment; images render inline, other file types get a graceful "no preview available" card (no new PDF/doc-viewer dependency — see DECISIONS.md)
- Document form: multi-file picker ("Add files"), each attachment removable individually, tap-to-preview from within the form too — all reconciled against the DB only on Save
- `BackupService` format v2: `attachments` (list) replaces the single `attachment` field; v1 backups still import correctly (read-compat); restoring a document that already exists replaces its attachments instead of duplicating them
- Tests: repository attachment CRUD + delete-cleans-up-files, backup multi-attachment round-trip, repeated-restore-doesn't-duplicate, and legacy v1-backup import

### Fixed
- `AttachmentPreviewScreen`'s generic "Could not open this file." message now distinguishes a missing file from a decryption failure (likely key mismatch after restoring a different backup), so a real failure is actually diagnosable instead of a dead end

### Added (Polish, user guide, dashboard cleanup)
- `IconBadge`/`CategoryChip`: new shared components (circular tinted icon, rounded-pill label), applied to document tiles (category chip + status-colored icon badge, per-category icons), dashboard stat cards (icons) and section headers (icon + eyebrow style), settings rows, and empty states
- Empty states (Dashboard, Documents) now include a CTA button, not just text
- Settings screen grouped into labeled sections (Appearance / Data & Security / Help)
- New `UserGuideScreen`, linked from Settings — static in-app help covering Dashboard, Documents, viewing/editing, attachments, reminders, security, backup, and appearance
- Dashboard `AppBar` no longer shows a "Veyra" title — the greeting card already serves that role

### Fixed (Dark mode, colorfulness, PIN entry)
- Dark mode gradient is now genuinely near-black instead of medium navy-blue
- `GlassCard` gained an optional `glowColor` (colored border/shadow) — used on dashboard stat cards, the greeting card, and "Add document" for visual variety against the darker backdrop
- Lock screen: colorful indigo shield icon badge, accent-colored button and biometric link, "Authenticating…" indicator while a biometric prompt is up
- Fixed a real bug: unable to type into the PIN field after a biometric (Face ID/Touch ID) prompt was dismissed — a known iOS/Flutter text-input-connection interaction. The PIN field's focus is now explicitly re-requested after a failed/cancelled biometric attempt

### Notes
- Confirmed the earlier "could not open the file" report was a missing-file case (not a code bug) — most likely lost during this project's own debug→release reinstall testing cycles; the improved diagnostic message worked as intended

### Fixed
- Hard crash on real devices when biometric unlock was attempted: iOS terminates any app that calls Face ID without an `NSFaceIDUsageDescription` string in `Info.plist`. Added it (iOS) and the macOS equivalent (`ios/Runner/Info.plist`, `macos/Runner/Info.plist`) — this had never surfaced before because prior test runs hadn't reached the biometric code path on a real device

### Added (Lock screen redesign)
- Replaced the PIN `TextField`/system keyboard with a custom circular dial pad (0-9, backspace, submit arrow) and an animated PIN-dot row; PIN length stays flexible (≥4 digits, no fixed count), submitted explicitly rather than auto-submitting
- Lock screen no longer uses the app's `GlassCard` — it floats directly on the gradient with its own indigo accent (`#818CF8`), giving it a distinct identity closer to a native passcode screen
- As a side effect, this removes the entire class of bug behind the earlier "can't type PIN after Face ID" fix — there's no `TextField` involved in PIN entry anymore
- Setup flow (name → PIN → confirm PIN) is now a small state machine sharing one dial pad for both PIN entries
- Updated `lock_screen_test.dart` for the new dial-pad interaction (tap digits/submit instead of `enterText`); two tests now use bounded pumps instead of `pumpAndSettle()` after a successful unlock, since the submit key's busy-state spinner never "settles" on its own in an isolated widget test

### Fixed (Keyboard dismissal)
- The on-screen keyboard now closes when a field's "done" action is pressed, across the document form (Title/Document number/Reminder-days), the lock screen's name field, Settings' name/PIN dialogs, and Backup's passphrase dialogs; the document form also dismisses the keyboard on tap-outside. Multi-field dialogs (confirm PIN/passphrase) chain focus to the next field instead of dismissing. The Notes field (multi-line) is left as-is so Return still inserts a newline

### Added (Open non-image attachments externally)
- `AttachmentPreviewScreen`'s "no preview available" fallback (PDFs and other non-image files) now has an "Open externally" button — decrypts to a temp file and opens it in the OS's own viewer via the new `open_filex` dependency, which needs no native plugin on desktop (pure `Process.start`)

## 2026-09-17 (later)

### Rebrand + non-glassmorphic redesign
- App display name changed from Veyra to OneVault across all five platform targets, plus every user-visible string (lock screen welcome text, biometric prompt reason, Settings footer, User Guide copy, backup error message/file name prefix)
- New centralized, non-glassmorphic design system (`OneVaultColors` via a `ThemeData` extension, spacing/radius/text-style tokens, a fully themed `ThemeData`) — see DESIGN_SYSTEM.md
- Theme mode is now a real System/Light/Dark tri-state (Settings → Appearance), following the OS appearance by default and responding live to OS changes while running
- Dashboard, Documents list, and Add Document screens redesigned off glassmorphism: greeting + vault hero card, restrained stat cards, an "Upcoming Expiry" preview with a "View all" link to the Documents tab, category filter chips + search + sort on Documents, and a sectioned Add Document form (Basic Information / Important Dates / Attachments / Notes) with a checkmark save action in the app bar
- New app icon (`assets/icon/app_icon.png`) generated for iOS/Android/macOS/Windows via `flutter_launcher_icons` (dev-time only, no runtime footprint); the same image replaces the dashboard hero's and lock screen's placeholder shield icon
- Dashboard's "Scan" quick action now shows a "Coming soon" dialog instead of opening the Add Document form as a stand-in

### Notes
- Settings, Backup, Lock screen, User Guide, and the read-only Document view still use the pre-redesign glassmorphic screens, bridged onto the new theme via a derived legacy bool — pending their own redesign passes
- Bundle identifiers and the Dart package name (`veyra`) are unchanged, to avoid re-triggering the earlier iOS/macOS signing issues; only the display name changed

### UI fixes
- Add Document's category picker sheet overflowed off-screen (all 8 categories in an unscrollable, unbounded column) — now scroll-controlled with a capped, scrollable list
- Dashboard's three stat cards could render at different heights depending on label wrapping — evened up with `IntrinsicHeight`; each card now fills with a soft tint of its own status color instead of flat neutral (`AppCard` gained optional `color`/`borderColor` params for this)

## 2026-09-17 (Settings redesign)

### Redesigned Settings screen, non-glassmorphic, fully functional
- Settings rebuilt to match a provided reference design: large header, a profile card (name + email, both new, fully offline/local), grouped `APPEARANCE` / `DATA & SECURITY` / `PREFERENCES` / `ABOUT` sections, and a red "Lock OneVault" action at the bottom — replacing the previous single flat list of rows and the meaningless "Log Out" pattern a generic template would suggest (OneVault has no online account system)
- **Text size**: new Small/Default/Large app-wide text scale (`TextScaleOption`), applied via `MediaQuery`/`TextScaler` in `main.dart` so it affects every screen, not just Settings; persisted
- **Use Biometrics**: new explicit on/off preference layered on top of the existing device-capability check — previously biometrics auto-prompted whenever the device supported them, with no way to opt out
- **Auto Lock**: new Immediately/1/5/15-minute timeout, enforced by a `WidgetsBindingObserver.didChangeAppLifecycleState` in `main.dart` (the app's existing lock-lifecycle observer, extended rather than duplicated) — records when the app is backgrounded and re-locks on resume if the configured window has elapsed
- **Reminders settings**: new screen showing live OS notification-permission status (`NotificationService.areNotificationsEnabled()`, added this pass) and a persisted default reminder window applied to new documents
- **Default Document Category**: new persisted preference applied to new documents (an explicit in-form category choice still always wins)
- **Language**: new screen, honestly English-only for now (no ARB/`AppLocalizations` infrastructure exists yet) — persists the choice for when real localization is added rather than pretending to translate anything
- **About**: real app version/build number via the new `package_info_plus` dependency (was hardcoded), plus Flutter's built-in license page and a User Guide link
- **Rate OneVault** / **Send Feedback**: new `StoreService`, using the new `url_launcher` dependency — Rate opens the Play Store listing (Android, via the real `applicationId`) or fails gracefully with "not published yet" (iOS, since no App Store ID is configured); Feedback opens a pre-filled `mailto:` to a placeholder support address
- Change PIN and Backup & Restore reuse the existing `AppLockService`/`BackupService` flows unchanged, just restyled
- Tests: rewrote `settings_screen_test.dart` for the new structure (profile editing, theme selection, text size, auto-lock, default category, biometrics toggle, Lock OneVault, About → User Guide navigation)

### Notes
- `AppConfig` (new) centralizes the placeholder App Store ID and support email — both need real values before shipping

## 2026-09-17 (icon + dashboard polish)

### Fixed
- Swapped in the new app icon (regenerated for iOS/Android/macOS/Windows) and enlarged it on the dashboard hero card
- Dashboard's greeting/notification-bell no longer sit under an empty `AppBar` band — removed the AppBar and moved the greeting (top-left) and bell (top-right) into one row at the very top of the scroll content, closing the dead space that made the screen read as empty above the fold

## 2026-09-17 (User Guide redesign)

### Redesigned
- User Guide moved off glassmorphism onto the current design system (`AppCard`/`IconBadge`/`context.colors`), matching Dashboard/Documents/Settings
- Refreshed every section's copy to match what the app can actually do today: search/filter/sort on Documents, the ✓ save action, "Open externally" for non-image attachments, Settings → Reminders/Use Biometrics/Auto Lock, System theme + text size, and a new "Defaults" section for the default category/reminder preferences
- About screen now credits "Developed by Abi" alongside Version/Build

## 2026-09-17 (dashboard hero/stat cards + Backup redesign)

### Redesigned
- Dashboard's "Your Personal Vault" hero card is taller and uses a fixed deep-navy gradient (not derived from the theme's lighter dark-mode accent) so it reads as a dark "vault" brand moment in both themes instead of a medium-bright blue box
- Dashboard's three stat cards now lead with the icon badge top-left instead of centering everything, matching a more scannable "info card" layout
- Backup & Restore moved off glassmorphism onto the current design system (`AppCard`/`IconBadge`), matching Settings/About/User Guide

## 2026-09-17 (app icon white halo, Android build fixed)

### Fixed
- App icon showed a visible white border/halo on iOS (App Library, home screen) — the source artwork had a large transparent margin around the rounded-square mark, and iOS's required opaque icon flattening turned that margin white. Cropped the source tightly to the visible artwork and flattened it onto a solid navy (`#0B1526`, matching the dashboard hero) instead of white; regenerated all platform icons
- **Android build was broken** (`flutter build apk` failed before any of this session's other work could be verified there). Root causes, fixed one at a time:
  - `flutter_timezone: ^3.0.1`'s Android module set inconsistent Java/Kotlin JVM targets under this project's Gradle/AGP versions — upgraded to `^5.1.0` (its `getLocalTimezone()` now returns a `TimezoneInfo` object instead of a raw `String`; updated `NotificationService` accordingly)
  - `flutter_local_notifications` requires Android core library desugaring (java.time APIs on API < 26) — enabled `isCoreLibraryDesugaringEnabled` + added the `desugar_jdk_libs` dependency in `android/app/build.gradle.kts`
  - A transitive `flutter_plugin_android_lifecycle` version now requires consumers to compile against Android API 36+, both for the app itself (added an explicit `compileSdk = 36` override — the installed Flutter SDK's own default plugins compile against is older) and for `file_picker`, whose `8.x` line hardcodes `compileSdk 34` in its own Gradle file with no way to override it from outside; moved to `file_picker: ^10.3.10`, which compiles against Flutter's own SDK-provided value dynamically instead (the newer `11.x`/`12.x`/`13.x` lines were tried too — `11.x`+ has an AGP-version-gated Kotlin-plugin-skip that silently drops its own Android sources under this project's Kotlin setup, and `12.x`+ requires a `win32` version that conflicts with `flutter_secure_storage`'s Windows support — `10.3.10` was the newest line clear of both problems)
- Verified with clean `flutter build apk --debug` **and** `--release`, plus `flutter build macos` and `pod install` (iOS/macOS) after all the dependency changes

## 2026-09-17 (layered hero card)

### Redesigned
- Dashboard hero card ("Your Personal Vault") background replaced with a layered, dimensional design: a single `CustomPainter` (`_HeroBackgroundPainter`) paints a deep-navy-to-blue base plus 5 large overlapping shapes (an upper-left sweep, a diagonal band, a darker lower-right mass, a soft top-right glow, and a faint sheen) at low opacity, clipped to the card's rounded corners — no glassmorphism/blur, no per-shape widgets, static (paints once)
- The in-card mark is now a dedicated transparent emblem (`assets/icon/app_emblem.png`) instead of reusing the flattened, opaque, background-included app icon — it sits directly on the new layered background instead of showing a redundant "box on a box"
- Stat cards (Expired/Expiring Soon/Total Documents) are noticeably shorter — tighter padding, a smaller icon badge, and less spacing between icon/count/label

## 2026-09-17 (reliable notifications + repeating reminders)

### Fixed
- **Android notifications were likely not firing at all.** `AndroidManifest.xml` was missing the two `<receiver>` declarations `flutter_local_notifications` needs to actually deliver a scheduled notification (`ScheduledNotificationReceiver`) and to restore them after a reboot (`ScheduledNotificationBootReceiver`, plus the `RECEIVE_BOOT_COMPLETED` permission) — added both. This also resolves the "reminders don't survive an Android reboot" gap tracked in DECISIONS.md, since the plugin handles that itself once the boot receiver is declared.

### Added
- **Configurable reminder time** — Settings → Reminders → "Time of day" (a real `showTimePicker`), replacing the hardcoded 9:00 AM. Changing it reschedules every existing document's reminders immediately, not just new ones.
- **Repeating reminders** — a document's reminder now fires daily at the configured time for the 14 days immediately before its expiry (in addition to the original one-time heads-up at "N days before"), instead of firing once and going silent. See DECISIONS.md for why this is capped at 14 days per document rather than the full reminder window.
- `NotificationService.rescheduleAll` and `DocumentRepository.getAll()` (new) support the above.

### Changed
- Send Feedback's mail composer now addresses a real inbox (`AppConfig.supportEmail`) instead of the earlier placeholder.

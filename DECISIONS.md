# Veyra — Decision Log

Decision:
Flutter (mobile + desktop targets: iOS, Android, macOS, Windows, Linux).

Reason:
Single codebase across the target platforms the user asked for; project
rules file already assumes `flutter analyze` as the lint/check step.

Date:
2026-09-16

---

Decision:
Use Drift (SQLite) for local structured document data.

Reason:
Reliable offline storage with migrations and efficient queries; matches the
example already given in the project's own rules file.

Date:
2026-09-16

---

Decision:
Use Riverpod (`flutter_riverpod`) for state management.

Reason:
Testable, compile-safe DI for repositories/DB into the UI layer without
BuildContext-coupled state.

Date:
2026-09-16

---

Decision:
Defer encryption-at-rest and app lock to Phase 7 rather than building them
into Phase 1-3.

Reason:
Rules file prioritizes small, single-feature increments; building the data
model/repository/list UI first gives a working skeleton to build security on
top of. Documented explicitly in [SECURITY.md](SECURITY.md) as a known gap,
not a silent omission, per the "security first" rule.

Date:
2026-09-16

---

Decision:
Widget tests override `documentListProvider` with a synthetic
`Stream.value(...)` instead of driving through a real in-memory Drift
database; real DB/stream behavior is covered separately by plain Dart
repository tests (`test/repository_test.dart`).

Reason:
A Riverpod `StreamProvider` watching a live Drift `.watch()` query over
`NativeDatabase.memory()` leaves a pending `Timer` that trips
`flutter_test`'s post-test "no pending timers" invariant, reliably
reproduced in isolation (a manual `.listen()`+`cancel()` on the same stream
did not trigger it — specific to the Riverpod+widget-tree combination).
Separating "does the UI render the data it's given" from "does the DB layer
behave correctly" is a reasonable test boundary regardless of the root
cause.

Date:
2026-09-16

---

Decision:
Use `file_picker` for document attachments rather than `image_picker`.

Reason:
`file_picker` has solid support across all five target platforms
(iOS/Android/macOS/Windows/Linux), including non-image files like PDFs,
whereas `image_picker` is mobile-first with weaker desktop coverage. Picked
files are copied into the app's private `attachments/` directory immediately
so the stored path doesn't depend on an ephemeral picker cache location.

Date:
2026-09-16

---

Decision:
Reminders use `AndroidScheduleMode.inexactAllowWhileIdle` rather than an
exact alarm, and reminders do not currently survive an Android device
reboot (no boot-time rescheduling receiver implemented).

Reason:
Exact alarms need the `SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM` permission,
which is disproportionate for a "days before expiry" reminder where being
off by minutes/hours doesn't matter. Boot-survival rescheduling needs a
`RECEIVE_BOOT_COMPLETED` receiver that re-reads all documents and
re-schedules each one; that's a real feature, not a one-line permission
add, so it's deferred rather than half-built. Tracked here so it isn't
mistaken for an oversight — revisit if reminders reliably missing after
a reboot becomes a real complaint.

---

Decision:
Use app-level AES-256-GCM encryption (via `package:cryptography`, pure
Dart) for attached files and the `documentNumber`/`notes` DB columns,
instead of swapping the whole SQLite DB to a SQLCipher-backed one.

Reason:
Veyra targets five platforms (iOS/Android/macOS/Windows/Linux). SQLCipher
support in the Flutter ecosystem (e.g. `sqlcipher_flutter_libs`) is
strongest on mobile/macOS and much less certain on Windows/Linux, and this
environment can't actually build/run Windows or Linux targets to verify a
native-library swap works there. A pure-Dart crypto approach has no
per-platform native build risk at all, so it was the "smallest safe
change" available (per the security-first rule) rather than a change that
looks more thorough but might silently break two of the five targets.
`title`/`category`/`issueDate`/`expiryDate`/`reminderDaysBefore` stay
plaintext in SQLite — they're needed for `ORDER BY`/filtering in SQL
without a decrypt-everything-then-sort-in-Dart step, and are lower
sensitivity than a document/passport number or free-text notes. See
[SECURITY.md](SECURITY.md) for what this does and doesn't cover.

Date:
2026-09-16

---

Decision:
App lock is PIN-first (salted SHA-256 hash in secure storage, never
plaintext), with biometric unlock via `local_auth` offered only as a
shortcut when the platform reports support — not a replacement for the PIN.

Reason:
`local_auth` has solid iOS/Android/macOS support but no official
Windows/Linux biometric backing, and this project targets all five. A PIN
works identically everywhere, so it's the baseline; biometrics are pure
upside where available, never a hard requirement.

Date:
2026-09-16

---

Decision:
Widget/unit tests that touch `flutter_secure_storage` or `local_auth`
install fake platform-interface implementations
(`test/support/fake_secure_storage.dart`, `test/support/fake_local_auth.dart`)
rather than hitting the real plugins.

Reason:
Both plugins' real platform channels aren't backed by anything under
`flutter test` (no OS keychain/keystore, no biometric hardware). Secure
storage calls throw `MissingPluginException`s; worse, a real `local_auth`
call left unmocked was observed to hang indefinitely rather than throw,
which took `pumpAndSettle` down with it (see the `document_encryption_test`
and `lock_screen_test` files). Both plugins expose a swappable
`*Platform.instance` for exactly this purpose, so the fakes are small,
in-memory, and installed per-test via `setUp`.

Date:
2026-09-16

---

Decision:
Backup/restore uses a single passphrase-protected JSON file (not a zip
archive, not SQLCipher-style whole-DB export), and export is an MVP that
writes to app-private storage rather than using a native save dialog.

Reason:
Ciphertext fields/files are copied through unchanged, so no re-encryption
happens on export — only the data-encryption key itself needs protecting,
via a passphrase-derived key wrapping it (PBKDF2-HMAC-SHA256, 200k
iterations). A zip/archive dependency would add real weight for a personal
vault's file sizes. `file_picker`'s `saveFile()` behaves inconsistently
across mobile vs. desktop in ways this environment can't verify against
real devices, so rather than ship an unverified per-platform save flow,
export writes to `<app documents>/backups/` and shows the path — documented
as a known scope cut in BACKUP_FORMAT.md, not silently shipped as "done."

Date:
2026-09-16

---

Decision:
Restoring a backup overwrites the device's current data-encryption key
wholesale (no per-document key or key-merging).

Reason:
Encrypted fields/files only decrypt under the exact key they were encrypted
with. Anything else would mean re-encrypting every restored document under
whatever key the device already has, which requires decrypting on restore
(needs the original key anyway) and reintroduces a "trust the restoring
device's existing key" question with no real benefit for the target use
case (move to a new device or reinstall, not merge two independent
libraries). The caveat — existing unrelated documents on the device become
undecryptable after a restore — is documented in BACKUP_FORMAT.md rather
than silently handled.

Date:
2026-09-16

---

Decision:
"3D elements" (user request) were built as depth-style visual effects
(layered shadows, press-down scale on tap) rather than a real 3D rendering
package.

Reason:
Confirmed with the user before building. A real 3D engine (e.g. a glTF
model viewer) would add a new native dependency right after a long stretch
of fixing native build/signing issues across macOS/iOS, with no 3D assets
available to render anyway. Pure-Flutter transforms/shadows achieve the
"depth" request with zero added build risk. See DESIGN_SYSTEM.md for the
concrete implementation (`TapDepth`, `GlassCard`'s shadow).

Date:
2026-09-17

---

Decision:
Glassmorphic screens use a fixed gradient/tint (not derived from
`ColorScheme`) rather than adapting to system light/dark mode.

Reason:
Material 3 inverts which tones count as "light" between light and dark
theme (e.g. `colorScheme.primary` is a *light* tone in dark mode), so a
theme-derived gradient would make the white text used throughout the
glass cards unreadable in some light/dark × scroll-position combination —
this was caught as a real bug before ever running the app (traced through
the tonal-palette behavior, not observed at runtime). Fixed colors sidestep
it entirely at the cost of the glassmorphic screens not repainting for
system dark mode. Ordinary Material controls (buttons, dialogs, system
pickers) still fully respect `ThemeMode.system`.

Date:
2026-09-17

---

Decision:
Added a real dark/light toggle (Settings → Dark mode) by defining *two*
fixed `GlassColors` sets (`.dark`, `.light`) rather than reintroducing
`ColorScheme`-derived glass colors, and switched `MaterialApp.themeMode`
to follow the same explicit toggle instead of `ThemeMode.system`.

Reason:
The previous decision (this file, same date) fixed a real contrast bug by
making glass colors *not* follow system theme automatically. That reasoning
doesn't forbid a user-driven toggle — it specifically warned against
`ColorScheme`'s automatic, non-obvious tone inversion between modes. Two
hand-picked, tested `GlassColors` sets avoid that failure mode entirely
while still delivering a genuine, fully-working dark/light switch (every
glass screen repaints, not just standard Material widgets). Driving
`themeMode` from the same provider keeps standard controls (buttons,
`Switch`, dialogs) visually consistent with whichever glass palette is
active, rather than tracking system theme independently and risking the
two disagreeing.

Date:
2026-09-17

---

Decision:
The notification bell (dashboard, top-right) opens an in-app bottom sheet
listing documents with an active reminder (expired + expiring soon) —
there's no persistent notification history/log.

Reason:
Veyra already schedules real OS-level local notifications
(`NotificationService`, Phase 5) but never stored a log of what was shown —
building one would be new, fairly involved infrastructure (a notifications
table, read/unread state, a delivery record written from the OS
notification callback) for a request that's really "let me see what's
about to expire from one tap." Reusing the already-computed expired/
expiring-soon lists (same data the dashboard's stat cards use) gets a
working, honest "Notifications" panel with no new persistence layer. The
red dot on the bell reflects the same list's non-emptiness.

Date:
2026-09-17

---

Decision:
Multiple attachments per document via a new `attachments` table (schema
v2) with a real Drift migration, rather than a JSON-encoded list stuffed
into the existing `documents.filePath` column.

Reason:
A document can now have several files (scan + photo + receipt, etc.).
Modeling that as one row per attachment is the correct relational shape —
querying, adding, and removing individual attachments is trivial, and it's
what `BackupService` and the UI both need anyway (a list of independently
addressable files). A JSON-blob-in-a-column would have made "remove one
attachment" and the backup diff/replace logic (see below) considerably
messier for no real savings. `documents.filePath` is left in place but
unused (see DATABASE.md) rather than `DROP COLUMN`'d, since that needs a
modern-enough bundled SQLite on every platform this app targets and
wasn't worth the risk for an inert column.

Date:
2026-09-17

---

Decision:
Tapping a document now opens a new read-only `DocumentViewScreen` first;
the edit form (`DocumentFormScreen`) is reached via a pencil icon from
there, and is no longer the default destination from the document list.

Reason:
Directly requested — view and edit are different intents (skimming a
document's details vs. changing them), and a read-only view is also the
natural place to show multiple attachments as a simple list without the
add/remove affordances the edit form needs. Attachment preview
(`AttachmentPreviewScreen`) works identically from both screens, so users
can preview a file without ever entering edit mode.

Date:
2026-09-17

---

Decision:
Attachment preview decrypts and renders images inline (`Image.memory`) but
shows a "no preview available" card for every other file type, rather than
adding a PDF/document viewer package.

Reason:
Photos/scans of documents are the overwhelmingly common attachment for
this app, and `Image.memory` needs no new dependency. A general-purpose
file previewer (PDF rendering, Office docs, etc.) would need a real
package (e.g. `pdfx`) — another native dependency, right after a long
stretch of fixing native build/signing issues across macOS/iOS. Non-image
files are still fully usable (attached, listed, removable) — they just
don't render inline yet.

Date:
2026-09-17

---

Decision:
`AttachmentPreviewScreen`'s failure state now distinguishes "file missing
on disk" from "could not decrypt" instead of one generic "Could not open
this file." message.

Reason:
A user reported "could not open the file" with no way to diagnose it
further from outside the device. The two real causes have very different
implications and next steps: a missing file (e.g. lost across a
debug→release reinstall during this project's own testing, or removed
outside the app) vs. a decrypt failure (most likely the data-encryption
key changed under it — see the "restoring overwrites the key" caveat in
BACKUP_FORMAT.md/SECURITY.md — e.g. from testing Restore backup with an
unrelated or older backup). Surfacing which one occurred, in plain
language, turns an unreproducible bug report into something the user (or
a future debugging session) can actually act on.

Date:
2026-09-17

---

Decision:
UI polish pass (category chips, icon badges, section labels, empty-state
CTA buttons) reuses two new small shared widgets, `IconBadge` and
`CategoryChip`, rather than repeating the circular-icon-container /
rounded-pill styling inline at each call site.

Reason:
The same "circular tinted icon" treatment was already duplicated across
the greeting card, settings profile row, and empty states before this
pass: extracting it once avoids re-introducing that duplication as it
spreads to document tiles, stat cards, and settings rows.

Date:
2026-09-17

---

Decision:
Dark mode's glass gradient is now genuinely near-black
(`#000000`→`#0A0D14`→`#13171F`), not the medium navy-blue the first
glassmorphism pass used. `GlassCard` gained an optional `glowColor` (colored
border/shadow instead of neutral) used on dashboard stat cards, the
greeting card, and the "Add document" action for visual variety against
that darker backdrop — but deliberately *not* on the lock screen's main
card.

Reason:
Two separate user reports: dark mode "should be completely dark" (the
previous navy gradient didn't read as dark mode at all), and the UI
"seems simple" (the previous version was fully monochrome-blue glass
everywhere, no color variety). `glowColor` addresses the second directly.
It was reverted specifically on the lock screen's card after it was
bisected as the cause of `lock_screen_test.dart` widget-test failures — a
`GlassCard` with `glowColor` set (`blurRadius: 28` vs `24`, wider border)
combined with `BackdropFilter`'s blur appears to shift Flutter's
test-environment hit-test/layer bounds enough to push content below the
800×600 test viewport in that specific screen's layout, even though the
declared widget sizes are unchanged. Root cause not fully chased down
(pure-Dart layout tracing would cost more than the payoff); the lock
screen still gets color from its icon badge, button, and biometric link,
just not the card glow, which sidesteps the issue entirely.

Date:
2026-09-17

---

Decision:
Biometric auto-prompt on the lock screen no longer force-refocuses the PIN
field on every load — only after a biometric attempt actually fails/is
cancelled, and via a plain `autofocus` otherwise.

Reason:
A user reported being unable to type into the PIN field at all, which
matches a known iOS/Flutter interaction: a dismissed `LocalAuthentication`
(Face ID/Touch ID) prompt can leave the app's text-input connection stale,
so a `TextField` stops accepting taps/keyboard input until focus is
explicitly re-requested. The fix — a `FocusNode` that's force-unfocused
then re-focused after a failed biometric attempt — is scoped to exactly
that case; applying the same `Future.delayed`-based refocus unconditionally
(including to PIN setup, which never triggers biometric) turned out to
race with `flutter_test`'s `pumpAndSettle` and caused unrelated test
failures, which is why it's now gated behind the biometric-failure path
specifically, with plain synchronous `autofocus` covering every other case.

Date:
2026-09-17

---

Decision:
Replaced the PIN `TextField` + system keyboard on the lock screen with a
custom circular dial pad (digits 0-9, backspace, submit arrow) and an
animated dot row, and deliberately dropped the `GlassCard` box the rest of
the app uses — the lock screen now floats directly on the gradient,
closer to a native OS passcode screen.

Reason:
Directly requested ("keep the numbers like a dial pad... make the design
unique"). As a side effect, this also fully removes the entire class of
bug fixed earlier today (Face ID leaving the system keyboard's text-input
connection stale) — there's no `TextField` involved in PIN entry anymore,
so there's nothing for a dismissed biometric prompt to interrupt. PIN
length stays flexible (no fixed digit count, matching what `AppLockService`
already validates — at least 4 digits, no upper bound), submitted via an
explicit arrow key rather than auto-submitting at a fixed length, so an
existing PIN of any length still works without a migration.

Date:
2026-09-17

---

Decision:
Single-line text fields across the app (document form's Title/Document
number/Reminder-days, the lock screen's name field, Settings' name/PIN
dialogs, Backup's passphrase dialogs) now set `textInputAction: TextInputAction.done`
with an explicit `FocusScope.of(context).unfocus()` on completion, and
forms with multiple fields also dismiss the keyboard on tap-outside via a
`GestureDetector`. The document form's multi-line Notes field is
deliberately left without this treatment.

Reason:
Directly requested ("when the keyboard action is done, pls close the
keyboard"). Flutter doesn't dismiss the on-screen keyboard automatically
when a field's "done"/action button is pressed — that has to be done
explicitly per field. Multi-field dialogs (PIN confirm, passphrase
confirm) chain focus from the first field to the second via a `FocusNode`
instead of dismissing, so "done" on the first field moves to the second
rather than closing the keyboard mid-entry. The Notes field is excluded
because it's multi-line — a "done" action there would block entering a
newline, so tap-outside-to-dismiss (already added to the surrounding
form) covers closing it instead.

Date:
2026-09-17

---

Decision:
Non-image attachments (PDFs, etc.) now get an "Open externally" button on
the preview screen's fallback card, using `open_filex` to decrypt to a
temp file and hand it to the OS's own viewer, rather than adding an
in-app PDF/document-rendering package.

Reason:
A user reported a PDF attachment's preview "not loading" — traced (via a
pasted debug log referencing the picked PDF) to the existing fallback
message rendering correctly but not doing anything useful, since non-image
files had no way to actually be viewed. `open_filex` was chosen over an
in-app renderer (e.g. `pdfx`) because it needs no native plugin at all on
desktop — its `open()` call is pure Dart `Process.start('open'|'cmd
start'|'xdg-open', ...)` on macOS/Windows/Linux (confirmed by reading its
source before adding it) and only registers a thin native shim on
iOS/Android, which is the smaller, lower-risk addition given this
project's earlier native-build/signing troubles. Verified with `pod
install` (iOS and macOS) and an unsigned macOS build after adding it — no
new pods pulled in on macOS since the desktop path is native-plugin-free.
The decrypted bytes are written to a temporary file only when "Open
externally" is tapped (not eagerly), and that temp file is best-effort
deleted when the preview screen closes.

Date:
2026-09-17

---

Decision:
`lock_screen_test.dart`'s two "ends in a successful unlock" tests use
bounded `tester.pump()` calls instead of `pumpAndSettle()` right after the
final submit.

Reason:
The dial pad's submit key shows an indeterminate `CircularProgressIndicator`
while `_busy` is true, which animates forever and never lets `pumpAndSettle`
settle in an isolated widget test — in the real app, `LockScreen` gets
swapped out for `HomeShell` as soon as `isUnlockedProvider` flips, so the
spinner never has to resolve on its own there. Same category of issue as
the drift-stream `pumpAndSettle` hang documented earlier in this file, and
the same fix: bounded pumps for anything that leaves an indeterminate
animation on screen.

Date:
2026-09-17

---

Decision:
Only display-facing strings were renamed from Veyra to OneVault (app
display names, window titles, in-app copy). Internal identifiers —
`flutter_secure_storage` keys (`veyra.pin_hash`, `veyra.dark_mode`, etc.),
the SQLite file name (`veyra.sqlite`), the Dart package name (`veyra`,
so every file still imports `package:veyra/...`), and every bundle
identifier / applicationId / APPLICATION_ID — are unchanged.

Reason:
Storage keys and the DB file name are lookup keys against data already
written to the developer's own device; renaming them would silently
orphan the existing PIN hash, encryption key, and settings on next
launch (the app would think it's a fresh install). The Dart package name
and bundle identifiers are purely internal/build-system identifiers with
no user-facing effect, and changing the bundle identifier specifically
is what caused the costly signing/provisioning saga earlier in this
project (global uniqueness, re-signing, entitlements) — not worth
re-triggering for a cosmetic rename. `PRODUCT_NAME`/`CFBundleDisplayName`/
`android:label`/window-title strings are what a user actually sees, and
those were changed everywhere.

Date:
2026-09-17

---

Decision:
The app icon (`assets/icon/app_icon.png`, a user-supplied logo) is
generated into every platform's launcher-icon assets via
`flutter_launcher_icons`, a dev-time-only tool (`dart run
flutter_launcher_icons`), rather than manually creating each platform's
icon set (iOS's `Contents.json`/size variants, Android's adaptive
icon foreground+background, macOS's `.iconset`, Windows' `.ico`).

Reason:
Hand-generating every required size/format for five platforms is
tedious and error-prone (a missed size fails App Store/Play Store
validation). `flutter_launcher_icons` only runs at build/dev time and
adds no runtime dependency or native code to the shipped app, so it
carries none of the risk this project has otherwise been cautious about
with new *runtime* plugins. iOS requires an opaque (no-alpha) icon, so
`remove_alpha_ios: true` flattens the source's transparent background
onto white for that platform only; other platforms keep the source
image's transparency where it's supported (e.g. Android's adaptive
icon layers).

Date:
2026-09-17

---

Decision:
The Settings redesign's "Language" screen persists a language preference
but only offers English, and explicitly says so, rather than building
out full localization (ARB files, `AppLocalizations`, wrapping every
hardcoded string across every screen) or silently pretending a language
picker would translate anything.

Reason:
OneVault has zero localization infrastructure today — no
`flutter_localizations`, no ARB files, no `Intl.message` calls anywhere.
Retrofitting real i18n means touching nearly every screen in the app to
replace hardcoded strings, which is a large, separate undertaking on its
own and out of scope for a Settings-screen pass. The alternative —
showing a language picker that does nothing when changed — would be
actively misleading. Persisting the choice now means a future
localization pass can read it immediately instead of also needing to add
the preference itself.

Date:
2026-09-17

---

Decision:
"Use Biometrics" is a new explicit user preference
(`SettingsService.getBiometricsEnabled/setBiometricsEnabled`), layered on
top of the existing `AppLockService.canUseBiometrics()` device-capability
check rather than replacing it. The lock screen's auto-prompt now
requires both.

Reason:
Previously, biometric unlock auto-triggered on every app open whenever
the *device* supported it, with no way for the user to opt out short of
disabling Face ID/Touch ID system-wide. The Settings redesign's "Use
Biometrics" toggle needed to be a real, working switch, which means a
separate persisted "does the user want this" bit distinct from "can the
hardware do this."

Date:
2026-09-17

---

Decision:
Auto Lock (Immediately/1/5/15 minutes) is enforced inside `VeyraApp`'s
existing `WidgetsBindingObserver` in main.dart (already there for the
OS-brightness-change bridge), rather than a new, separate lock-lifecycle
service/observer.

Reason:
The task brief explicitly warned against a second, competing lock
system. `didChangeAppLifecycleState` records a timestamp when the app is
backgrounded (`AppLifecycleState.paused`) and, on `resumed`, compares
elapsed time against the configured threshold before flipping
`isUnlockedProvider` back to false — reusing the same provider and the
same observer instance that already exists for theme-change handling,
rather than introducing a parallel mechanism that could disagree with it.

Date:
2026-09-17

---

Decision:
Rate OneVault / Send Feedback are real (`StoreService`, using the new
`url_launcher` dependency), but the app store listing is genuinely
absent — OneVault isn't published. Rather than hardcode a fake/broken
store URL, `StoreService.openStoreListing()` returns a distinct
"unavailable" result the UI turns into an honest "not published yet"
message; Android at least resolves against the real `applicationId`
(`com.veyra.veyra`) so it starts working the moment the app is
published, while iOS has no App Store ID configured at all yet
(`AppConfig.iosAppStoreId` is empty, by design).

Reason:
Matches the task brief's explicit instruction not to crash or silently
no-op when store functionality is unavailable, without inventing a
listing that doesn't exist. `AppConfig` centralizes both this and the
feedback flow's placeholder support email so they're easy to fill in
with real values before shipping, instead of buried inline.

Date:
2026-09-17

---

Decision:
`file_picker` is pinned to `^10.3.10`, not the latest `13.x`.

Reason:
The Android build was broken (see CHANGELOG.md for the full diagnosis)
partly because `file_picker: ^8.1.2`'s Android module hardcodes
`compileSdk 34` with no way to override it from this project — a
transitive `flutter_plugin_android_lifecycle` version now requires 36+.
`10.3.10` is the oldest line that fixed this (its Gradle file compiles
against the Flutter SDK's own compileSdk value dynamically instead of a
hardcoded number). `11.x`+ looked like the "current" choice but has a
bug for this project's specific Gradle setup: its Android module only
applies the Kotlin Gradle plugin when AGP is below version 9, assuming
AGP 9's built-in Kotlin support handles it otherwise — but this
project's `gradle.properties` has `android.builtInKotlin=false` (set by
the Flutter template itself, because other plugins still apply the
classic Kotlin plugin unconditionally and aren't compatible with
built-in Kotlin yet), so on `11.x`+ file_picker's own Kotlin sources
silently never get compiled and the build fails with "cannot find
symbol FilePickerPlugin". `12.x`+ also requires a `win32` version that
conflicts with `flutter_secure_storage`'s Windows support. `10.3.10`
avoids both problems. Revisit this pin once either issue is resolved
upstream (or once flutter_secure_storage is upgraded past its win32
constraint).

Date:
2026-09-17

---

Decision:
Android's `compileSdk` is explicitly overridden to `36` in
`android/app/build.gradle.kts`, rather than relying on
`flutter.compileSdkVersion` (which the installed Flutter SDK's Gradle
plugin already hardcodes to 36 — but individual plugin modules pin
their own value independently and don't all pick that up automatically,
e.g. see the file_picker decision above).

Reason:
A transitive `flutter_plugin_android_lifecycle` dependency requires
every consumer — including the app itself, not just the plugins that
pull it in — to compile against API 36+. Explicit and documented here
so it isn't "mysteriously" removed later by someone assuming
`flutter.compileSdkVersion` alone covers it.

Date:
2026-09-17

---

Decision:
The app icon's source artwork (`assets/icon/app_icon.png`) is cropped
tight to its visible content and flattened onto a solid navy background
(`#0B1526`) rather than kept as the original transparent PNG with a
large margin.

Reason:
A user reported a visible white halo around the icon on iOS. The
original artwork had ~10% of transparent padding around the rounded-
square mark; `flutter_launcher_icons`' `remove_alpha_ios: true` (a hard
Apple requirement — App Store icons can't have alpha) flattens
transparency to `background_color_ios`, and that margin was being
filled white. Cropping removes almost all of the transparent area, and
flattening the small remainder onto the same navy used elsewhere (the
dashboard hero card) makes the residual corner slivers invisible
instead of swapping one flat color for another and hoping it's close
enough.

Date:
2026-09-17

---

Decision:
`assets/icon/app_emblem.png` (the mark shown inside the dashboard hero
card) is cropped from an earlier transparent source image already used
elsewhere in the project, not from the newer transparent emblem image
supplied specifically for this request.

Reason:
The newly supplied image had visible opaque light-blue/white speckle
artifacts scattered across what should have been fully transparent
area — a defect in that specific generated image, confirmed by sampling
pixel alpha values directly (the artifacts are opaque, not a
transparency issue fixable by thresholding alpha). At the small size
this emblem actually renders at in the app (~60px) the speckling from
that image would likely have been imperceptible, but the earlier source
was already confirmed clean and part of the same logo identity already
used for the platform app icon, so reusing it was the lower-risk choice
over shipping a known-flawed asset. Revisit if a clean, mark-only
(no rounded-square background) version of the newer artwork becomes
available.

Date:
2026-09-17

---

Decision:
A document's reminder repeats daily only for the 14 days immediately
before its expiry (`NotificationService._dailyRepeatWindowDays`), not for
the whole "N days before" reminder window, which can be up to 90 days.
There's also a separate one-time "heads up" notification at the actual
configured N-days-before date, kept from before this change, for
documents whose reminder window is longer than 14 days.

Reason:
iOS caps an app at 64 *pending* local notifications, total, across every
document — not per document. `matchDateTimeComponents:
DateTimeComponents.time` (the plugin's "repeat daily" primitive) can't
express "start repeating on a specific future date," only "repeat daily
starting from the next occurrence of this time" — which would mean a
document with a 90-day reminder window starts notifying the user
immediately upon being saved, not 90 days before expiry. Getting a real
"starts on day X, repeats daily until day Y" requires scheduling one
individual notification per day in that range; doing that for the full
window (up to 90 days) would blow past the iOS ceiling with even a
handful of documents. 14 days keeps the worst case (every document in
its active window simultaneously) survivable for a personal vault's
realistic document count, while still giving genuine daily repetition
where it matters most — right before something actually expires.

Date:
2026-09-17

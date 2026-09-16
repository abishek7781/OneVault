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

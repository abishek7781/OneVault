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

Date:
2026-09-16

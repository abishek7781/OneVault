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

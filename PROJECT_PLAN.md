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
- [ ] Phase 4 — Add/Edit document flow (form + file/image attach)
- [ ] Phase 5 — Expiry logic & local notifications/reminders
- [ ] Phase 6 — Dashboard (upcoming/expired overview)
- [ ] Phase 7 — Security hardening (encryption at rest, app lock)
- [ ] Phase 8 — Backup & restore
- [ ] Phase 9 — Design polish (apply DESIGN_SYSTEM.md)
- [ ] Phase 10 — Testing pass & release prep

## Notes

- Work one phase at a time; don't bundle unrelated phases into one change.
- Update this file's checkboxes as phases complete.

# Veyra — Security

Veyra stores sensitive personal documents. Security notes and known gaps are
tracked here explicitly so nothing is assumed "secure" without a decision
behind it.

## Current state (as of Phase 3)

- Document metadata lives in a local SQLite DB (Drift) in app-private
  storage. **Not encrypted at rest yet.**
- Attached scan/photo files live in app-private storage
  (`path_provider`'s application documents directory). **Not encrypted at
  rest yet.**
- No app lock (PIN/biometric) yet.
- No network access in the app at all — everything is local-only, which
  limits exposure but does not protect a lost/unlocked device.

## Planned (Phase 7)

- Encrypt the SQLite DB and/or its sensitive columns (evaluate
  `sqlcipher`-backed Drift vs. app-level field encryption).
- Encrypt attached files at rest; store the encryption key via
  `flutter_secure_storage` (platform keychain/keystore).
- App lock via `local_auth` (biometric) with PIN fallback, required before
  the document list/detail screens are reachable.

## Rule

Do not ship a "backup" or "share" feature that exports document files or DB
content before Phase 7 lands, without revisiting this doc — exporting
unencrypted sensitive documents would undermine the whole point of the app.

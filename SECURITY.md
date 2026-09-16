# Veyra — Security

Veyra stores sensitive personal documents. Security notes and known gaps are
tracked here explicitly so nothing is assumed "secure" without a decision
behind it.

## Current state (as of Phase 7)

- **App lock**: a PIN (SHA-256, salted, never stored in plaintext — see
  `AppLockService`) gates the whole app on every launch, on all five target
  platforms. Biometric unlock is offered as a shortcut where `local_auth`
  reports the device supports it; the PIN always remains the underlying
  gate and fallback.
- **Attached files** (scans/photos) are encrypted at rest with AES-256-GCM
  before being written to app-private storage (`CryptoService.encryptFile`,
  used from the document form's file-attach flow). The encryption key lives
  in the platform keychain/keystore via `flutter_secure_storage`, generated
  on first use.
- **`documentNumber` and `notes`** columns are encrypted at rest the same
  way (AES-256-GCM), transparently, inside `DocumentRepository` — see
  [DECISIONS.md](DECISIONS.md) for why only these two columns.
- **Not encrypted**: `title`, `category`, `issueDate`, `expiryDate`,
  `reminderDaysBefore` remain plaintext in the SQLite DB. These are lower-
  sensitivity metadata needed for sorting/display/reminders without
  decryption overhead — see [DECISIONS.md](DECISIONS.md).
- No network access in the app at all — everything is local-only, which
  limits exposure but does not protect a lost/unlocked device (the PIN
  lock is what covers that case).

## Known gaps

- No brute-force lockout beyond a 1-second client-side throttle per wrong
  PIN attempt (see `LockScreen._submitUnlock`). No attempt counter, no
  escalating delay, no wipe-after-N-attempts. Acceptable for a first pass
  on a local-only app; revisit if this app ever handles higher-stakes data.
- No "forgot PIN" / reset flow. Losing the PIN currently means losing
  access to encrypted fields and attachments (the encryption key itself is
  independent of the PIN and stays in secure storage, but there's no UI
  path to reauthenticate without the PIN). Fine for now, worth flagging
  before shipping to real users.
- Full-database encryption (e.g. SQLCipher) was deliberately not done —
  see [DECISIONS.md](DECISIONS.md).

## Rule

Do not ship a "backup" or "share" feature (Phase 8) that exports document
files or DB content without revisiting this doc first — exporting
unencrypted sensitive documents would undermine the whole point of the app.
Any export must carry the encrypted form, or be encrypted separately with a
user-supplied passphrase.

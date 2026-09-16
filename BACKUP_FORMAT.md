# Veyra — Backup Format

Implemented in `lib/services/backup_service.dart` (Phase 8). A backup is a
single JSON file (`.json`), passphrase-protected, written to
`<app documents>/backups/` by default.

## Why JSON, not a zip archive

Attachment files are already encrypted (see [SECURITY.md](SECURITY.md)), so
there's no benefit to zip's own compression, and embedding attachment bytes
as base64 inside one JSON file avoids adding a zip/archive dependency for a
personal document vault that isn't expected to hold huge files. If exports
grow unwieldy in practice, revisit this.

## Structure (v2 — current)

```json
{
  "formatVersion": 2,
  "createdAt": "2026-09-16T12:00:00.000Z",
  "keyWrap": {
    "salt": "base64",
    "nonce": "base64",
    "mac": "base64",
    "ciphertext": "base64"
  },
  "documents": [
    {
      "id": "uuid",
      "title": "Passport",
      "category": "passport",
      "documentNumber": "base64-ciphertext-or-null",
      "issueDate": "iso8601-or-null",
      "expiryDate": "iso8601-or-null",
      "notes": "base64-ciphertext-or-null",
      "reminderDaysBefore": 30,
      "createdAt": "iso8601",
      "updatedAt": "iso8601",
      "attachments": [
        { "fileName": "scan.jpg", "dataBase64": "..." },
        { "fileName": "photo.jpg", "dataBase64": "..." }
      ]
    }
  ]
}
```

`formatVersion` 1 had a single nullable `attachment` object instead of an
`attachments` list (one file per document, matching the pre-multi-attachment
schema — see DATABASE.md). **v1 backups can still be restored**: `import
FromJson` reads `attachment` as a one-element list when `formatVersion ==
1`. Only v2 is ever written now. Restoring a backup for a document that
already exists (same id) replaces its attachments rather than duplicating
them, so restoring the same backup twice is safe.

- `documentNumber`, `notes`, and each attachment's `dataBase64` are copied
  through exactly as they're stored at rest — already AES-256-GCM
  ciphertext. They are never decrypted during export.
- `keyWrap` is the app's data-encryption key, itself AES-256-GCM-encrypted
  under a key derived from the backup passphrase via PBKDF2-HMAC-SHA256
  (200,000 iterations). This is the only place the passphrase is used —
  it is never stored anywhere.
- `title`, `category`, dates, and `reminderDaysBefore` are plaintext, same
  as they are in the live DB (see [SECURITY.md](SECURITY.md) for why those
  columns aren't encrypted at rest either).

## Restore behavior — important caveat

Restoring a backup overwrites the device's current data-encryption key with
the one recovered from `keyWrap` (`CryptoService.importRawKeyBytes`), so
that the restored ciphertext (and everything already on this backup)
decrypts correctly. **If the device already had other, unrelated documents
encrypted under a different key, those become undecryptable after a
restore** — there is no key-merging. This is fine for the primary use case
(move to a new device / reinstall), but do not build a "merge two backups"
or "restore alongside existing data from a different install" flow without
addressing this first.

## Not implemented

- No share-sheet / native "save as" dialog — the export MVP writes to
  app-private storage and shows the path; the user locates/shares the file
  manually via their OS file manager. See DECISIONS.md for why this was
  kept simple rather than integrating a per-platform save dialog that
  couldn't be verified in this environment.
- No "forgot passphrase" recovery — losing the backup passphrase means the
  backup file is permanently unusable (by design; there's no back door).

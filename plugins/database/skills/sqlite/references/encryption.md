# SQLite Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- **Core SQLite: none.** Rely on OS/volume encryption or an encryption extension.
- **SEE** (SQLite Encryption Extension, licensed from the SQLite developers): AES-256 OFB (recommended), AES-128 OFB, AES-128 CCM, AES-256 GCM, RC4 (legacy; never use). Key supplied by the application via PRAGMA, URI or C API.
- **SQLCipher** (third party, Zetetic): AES-256-CBC, HMAC-SHA512 page authentication, PBKDF2-HMAC-SHA512 at 256,000 iterations for passphrase keys.
- Never hard-code the key in the application binary; fetch it from the platform keystore (Keychain, Android Keystore, DPAPI).

## Transport encryption

- Not applicable: SQLite is in-process. Any network sync layer (Litestream, rqlite, LiteFS) has its own TLS story.

## Post-quantum status

- Not applicable to the engine. Symmetric AES-256 storage encryption is not the quantum exposure; key delivery is.

## Sources

- https://sqlite.org/see/doc/release/www/readme.wiki
- https://www.zetetic.net/sqlcipher/design/

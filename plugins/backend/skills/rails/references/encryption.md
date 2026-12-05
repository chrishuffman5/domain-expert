# Rails Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (Rails Guides: Security, Active Record Encryption, Configuring). Documentation baseline, not a runtime audit: verify against the running Rails and Ruby/OpenSSL versions.

Read this for: encrypted credentials and the master key, Active Record Encryption, encrypted cookies/sessions, `force_ssl`/`assume_ssl`, password hashing, PQ status.

## Storage encryption

- **Credentials:** secrets live in `config/credentials.yml.enc` (encrypted; edit with `bin/rails credentials:edit`), decrypted with `config/master.key` or `ENV["RAILS_MASTER_KEY"]`. Per-environment files are the default when present: `config/credentials/#{Rails.env}.yml.enc` with `config/credentials/#{Rails.env}.key`. The `.yml.enc` may be committed; never commit the key. `config.require_master_key` refuses to boot without a key.
- **`secret_key_base`:** derives the cookie encryption and signing keys. Random in production (stored in credentials; `bin/rails secret`); derived from the app name in dev/test. Changing it expires sessions and invalidates signed/encrypted cookies and Active Storage URLs.
- **Sessions:** default `CookieStore`; "Rails encrypts cookies by default", so session data has integrity and confidentiality but lives client-side (replayable until expiry). `use_authenticated_cookie_encryption` is `true` from 5.2 defaults. Rotate cookie settings with `cookies_rotations` (old cookies rewritten on read).
- **Active Record Encryption:** AES-256-GCM. Non-deterministic (random IV) by default; `deterministic: true` derives the IV from HMAC-SHA-256 of key and plaintext to allow equality queries/unique indexes, at a security cost. `bin/rails db:encryption:init` generates `primary_key`, `deterministic_key`, `key_derivation_salt` (store under `active_record_encryption` in credentials). Default `DerivedSecretKeyProvider` uses PBKDF2; `EnvelopeEncryptionKeyProvider` gives a random data key per record wrapped by the primary key; custom providers can front a KMS. Rotation: list several primary keys (last encrypts); not supported for deterministic encryption. `support_unencrypted_data` / `extend_queries` are migration-only (default `false`).
- **Passwords:** `has_secure_password` stores a bcrypt hash (72-byte max input); add your own length/complexity validation.
- Database, Solid Cache/Queue and Active Storage volumes are not encrypted by Rails: encrypt at the datastore/bucket (see database and storage plugin skills).

## Transport encryption

- Rails does not usually terminate TLS: a reverse proxy/LB (or Kamal's proxy) does; Puma can terminate with Ruby's `openssl` gem, which links the system OpenSSL.
- `config.force_ssl = true`: serves all requests over HTTPS via `ActionDispatch::SSL`; HSTS via `config.ssl_options` (default `{ hsts: { subdomains: true } }` from 5.0).
- `config.assume_ssl = true`: for apps behind a TLS-terminating proxy, so redirects and cookie security assume HTTPS.
- Outbound: database adapters, Redis, SMTP and `Net::HTTP` each configure their own TLS through Ruby `openssl`; require verification (`VERIFY_PEER`) and TLS on DB/Redis links.

## Post-quantum status

- Rails docs have no PQC content. Hybrid `X25519MLKEM768` comes from the TLS terminator: an OpenSSL 3.5+ proxy/LB, or Puma on a Ruby whose `OpenSSL::OPENSSL_LIBRARY_VERSION` is 3.5+.
- Cookie encryption/signing, credentials and Active Record Encryption are symmetric (AES-256-GCM, HMAC, PBKDF2) and not materially weakened by quantum attacks.
- Exposed: TLS key exchange (harvest-now-decrypt-later) and RS256/ES256 JWTs (`ruby-jwt`); ML-DSA JOSE (RFC 9964) library support is unconfirmed.

## Actions

1. Terminate TLS on an OpenSSL 3.5+ proxy/LB (TLS 1.3) and verify the negotiated group there; set `assume_ssl` + `force_ssl` behind it.
2. Keep `master.key`/`RAILS_MASTER_KEY` out of git and images; use per-environment credentials and `require_master_key`.
3. Encrypt sensitive columns with Active Record Encryption (non-deterministic unless you must query); store keys in credentials or a KMS-backed key provider.
4. Never put secrets in the session expecting server-side secrecy; keep sessions small and short-lived.
5. Require TLS with verification on database, Redis and SMTP connections; encrypt volumes and backups.

## Verification gaps

- Cipher used for `credentials.yml.enc` and the default `encrypted_cookie_cipher` not stated in the guide sections read (2026-12-05).
- `force_ssl` effect on cookie `Secure` flags not stated in the Configuring guide text read.
- Ruby `openssl` gem / ruby-lang.org PQ statements not fetched this pass.

## Sources

- https://guides.rubyonrails.org/security.html (fetched 2026-12-05)
- https://guides.rubyonrails.org/active_record_encryption.html (fetched 2026-12-05)
- https://guides.rubyonrails.org/configuring.html (fetched 2026-12-05)

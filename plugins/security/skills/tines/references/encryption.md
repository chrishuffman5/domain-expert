# Tines Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Tines Cloud:** the Information Security Addendum (Feb 2024, s.6.b) states Customer Personal Data at rest is encrypted with AES-256. Key management, KMS and customer-managed keys are not described; the hosting provider is not named.
- **Self-hosted:** Tines Credentials can be stored with AES-256 field-level encryption using keys you supply. It is opt-in:
  - Set `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY` and `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` (unique 32-byte values) in the environment (`.env` for Docker Compose), then rolling-restart.
  - Encrypt existing records with `bundle exec rake tines:encrypt_models` from a `tines-app` or `tines-sidekiq` container.
  - Never edit the values in place; rotate by adding `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY_NEW`, restarting, re-running the rake task, then promoting the new key.
- Tines recommends PostgreSQL encryption at rest and in transit for self-hosted installs; that is your database's job.
- In-story crypto (`AES_ENCRYPT`/`AES_DECRYPT`, `OPENSSL_ENCRYPT` formulas) protects payloads you choose; it is not platform storage encryption.

## Transport encryption

- Tines Cloud: Customer Personal Data in transit uses "at a minimum, TLS v1.2" (Information Security Addendum s.6.b.i).
- Webhooks, UI and API are HTTPS on the tenant domain; HTTP Request actions make outbound TLS calls from Tines infrastructure (Cloud) or your containers (self-hosted).
- Self-hosted: TLS is terminated by your ingress/reverse proxy; TLS to PostgreSQL and Redis is your configuration.

## Post-quantum status

- No Tines PQC statement found (tines.com searches, 2026-12-05). Cloud TLS is vendor-controlled with a documented TLS 1.2 floor.
- Self-hosted: put an OpenSSL 3.5+ or cloud LB PQ-policy proxy in front for hybrid X25519MLKEM768; outbound HTTP Request PQ depends on the container's TLS library and the peer.

## Actions

1. Self-hosted: turn on credential field-level encryption and store the two keys in a secrets manager, not only in `.env`.
2. Self-hosted: encrypt PostgreSQL storage and require TLS to PostgreSQL and Redis.
3. Keep secrets in Credentials, never in action options or Resources; never send them to `http://` URLs.
4. Ask Tines for its at-rest key management model and TLS 1.3 / hybrid ML-KEM roadmap for Cloud.

## Verification gaps

- Tines Cloud key management, BYOK and TLS 1.3 not stated in the Information Security Addendum (Feb 2024) as of 2026-12-05.
- Whether a newer addendum supersedes the Feb 2024 version was not checked.

## Sources

- https://www.tines.com/information-security-addendum-feb-2024/ (fetched 2026-12-05)
- https://www.tines.com/docs/self-hosting/additional-configuration/turning-on-database-field-level-encryption/ (fetched 2026-12-05)
- https://www.tines.com/docs/formulas/functions/openssl-encrypt/ (located via search 2026-12-05, not fetched)

# Infisical Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Default on:** the server encrypts sensitive data before writing it to PostgreSQL, so the database holds ciphertext. Algorithm: AES-256-GCM with 96-bit nonces (GCM tag detects tampering).
- **Key hierarchy (three tiers):** root encryption key → Internal KMS Root Key (AES-256, generated on first start, stored encrypted in the database) → per-organization and per-project AES-256 data keys (stored encrypted). Org keys protect SSO/SAML, machine-identity and SCIM data; project keys protect secrets, certificates and credentials.
- **Root key (self-hosted):** a 256-bit AES key supplied as an environment variable (`ENCRYPTION_KEY` in this skill's deployment examples) and held in server memory; or held in an external HSM (Thales Luna, AWS CloudHSM). A key from `openssl rand -hex 16` has only 128 bits of entropy (production hardening guide); rotate to 256-bit.
- **External KMS per project:** project data keys can be unwrapped by AWS KMS, AWS CloudHSM or GCP KMS, making that KMS the project's root of trust.
- **Redis** (cache, queues, cron) encryption is not described; keep secrets out of it by design and enable your provider's at-rest encryption.
- **Infisical Cloud:** RDS Multi-AZ with continuous backups and replicas (also replicated to GCP); ElastiCache Multi-AZ with Global Datastore. Provider-level encryption settings are not stated on the security page.
- **Legacy E2E projects:** project keys wrapped with X25519; being migrated to KMS encryption.
- **FIPS (Enterprise):** FIPS mode makes Node.js crypto use FIPS 140-3 validated implementations and FIPS-approved RNGs.

## Transport encryption

- **Infisical Cloud:** requires TLS 1.2 or later; TLS 1.3 clients that support PQ key exchange use it (`X25519MLKEM768` on Cloud US/EU and dedicated).
- **Self-hosted:** Infisical does not terminate the PQ-relevant TLS; your load balancer or ingress decides versions and groups (ALB policy `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`, or NGINX on OpenSSL 3.5+).
- **Server ↔ PostgreSQL/Redis:** the threat model says this link is secured, but per-deployment TLS is your configuration; require TLS on both.
- **Browser:** JWTs kept in memory, refresh tokens in HttpOnly cookies, strict CSP.
- **Gateway** (mTLS tunnel into private networks): PQ status not documented [UNVERIFIED].

## Post-quantum status

- At rest: AES-256-GCM (quantum-resistant) except legacy E2E projects (X25519). In transit: hybrid ML-KEM on Cloud; self-hosted depends on your ingress. Certificate Manager and KMS sign/verify keys support ML-DSA-44/65/87 (Enterprise); no ML-KEM key type.
- Full inventory, configuration and verification: `references/pqc-security.md`.

## Actions

1. Self-hosted: use a full 256-bit root key, ideally in an HSM or external KMS; rotate any 128-bit key.
2. Configure the ingress for TLS 1.3 with `X25519MLKEM768`; require TLS to PostgreSQL and Redis.
3. Migrate or export legacy E2E projects and rotate the secrets they held.
4. Enable FIPS mode (Enterprise) where compliance requires it.
5. Move high-value projects to an external KMS so key custody and audit sit in your KMS.

## Verification gaps

- Root key variable naming beyond `ENCRYPTION_KEY` (the security page names no variable), Redis encryption, Gateway tunnel TLS/PQ, and FIPS behaviour of the PQ TLS path: not stated on the security page as of 2026-12-05.

## Sources

- https://infisical.com/docs/internals/security (fetched 2026-12-05)
- https://infisical.com/docs/internals/post-quantum (fetched 2026-12-04 via the GitHub docs source)
- https://infisical.com/docs/self-hosting/guides/production-hardening (fetched 2026-12-04 via the GitHub docs source)
- https://infisical.com/docs/self-hosting/guides/hsm-integration (located via search 2026-12-05, not fetched)
- https://infisical.com/docs/self-hosting/configuration/envars (located via search 2026-12-05, not fetched)

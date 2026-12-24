# Looker Encryption and Post-Quantum Status

> Baseline from Google Cloud documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your Looker deployment (Looker (Google Cloud core), Looker-hosted original, or customer-hosted).

## Storage encryption

- **Looker (Google Cloud core):** customer content is encrypted at rest by default with Google default encryption; no action needed.
- **CMEK (optional):** your own Cloud KMS key (symmetric encrypt/decrypt purpose; Cloud HSM and Cloud EKM keys supported) protects the instance's sensitive data through a hierarchy of secondary keys.
  - Editions: **Enterprise or Embed only** (`core-enterprise-annual`, `core-embed-annual`).
  - Must be set **at instance creation**; cannot be enabled on existing instances, changed or removed later.
  - Key ring must be in the **same region** as the instance; multi-region and global keys fail.
  - Rotation creates a new key version; keep the previous version enabled at least 45 days so backups/exports stay readable.
  - Disabling the key version stops the instance within about 15 minutes (manual restart after re-enabling); destroying it makes the instance unrecoverable.
- **What this protects (BI view):** the page says "sensitive data" without listing it; that it includes stored connection credentials and the query-result cache is [UNVERIFIED]. PDTs live in the warehouse scratch schema and follow the warehouse's encryption.
- **Customer-hosted Looker:** at-rest encryption is the operator's disk/DB responsibility (not covered on the page read).

## Transport encryption

- **Browser/API:** HTTPS to the instance hostname. Google Cloud states its load balancers negotiate hybrid ML-KEM by default since October 2026; whether Looker (Google Cloud core) hostnames sit on that path is [UNVERIFIED].
- **Warehouse connections:** BigQuery uses Google APIs (TLS); JDBC connections to Snowflake, PostgreSQL, Redshift and others carry query results and need SSL enabled per connection. Private connectivity options for Google Cloud core were not re-checked [UNVERIFIED].
- **Customer-hosted:** the JVM (SunJSSE) or the fronting proxy terminates TLS.

## Post-quantum status

- No Looker PQC statement on the pages read.
- Google Cloud core: PQ on the browser leg depends on the Google front end; test the instance URL directly.
- Customer-hosted: JDK hybrid TLS is on by default in JDK 27+ and 25.0.5+ (JEP 527); on older JDKs use a PQ-capable proxy.
- CMEK keys are symmetric (not the urgent quantum target).

## Actions

1. For regulated data, create new Looker (Google Cloud core) Enterprise/Embed instances with CMEK in the instance's region; it cannot be added later.
2. Enforce SSL on every database connection; keep warehouse links off the public internet where your deployment allows.
3. Alert on Cloud KMS key-version disable/destroy events; a disabled key takes Looker down within about 15 minutes.
4. Test PQ on the instance URL: `openssl s_client -connect <instance>.looker.app:443 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- Looker-specific TLS versions, which content CMEK covers in detail, customer-hosted at-rest guidance, embed signing algorithm: not stated on the CMEK page as of 2026-12-05.

## Sources

- https://docs.cloud.google.com/looker/docs/looker-core-cmek (fetched 2026-12-05)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (verified repo-wide 2026-12-05: LB hybrid ML-KEM default since Oct 2026)
- https://cloud.google.com/looker/product/security (located via search 2026-12-05, not fetched)

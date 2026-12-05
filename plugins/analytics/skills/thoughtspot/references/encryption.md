# ThoughtSpot Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (ThoughtSpot Cloud 26.9.0.cl, ThoughtSpot Software latest). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **ThoughtSpot Cloud:** "ThoughtSpot encrypts all data at rest using encryption keys from AWS Key Management Service" (AWS deployments; algorithm not named).
- **BYOK / CMEK (AWS VPT = Virtual Private ThoughtSpot only):** customer-managed **symmetric** AWS KMS key (encrypt/decrypt, KMS-generated material, single region) covers CDW data, CDW credentials, metadata, the Sage index, auth configuration and backups. ThoughtSpot does not store the CMEK. Revoking or deleting it cuts all access (web, API, mobile); S3 backups become unrestorable; AWS deletes after the 30-day pending window; RDS must be restored from backup if the key stays disabled over 7 days. A GCP VPT BYOK variant exists (page located, not fetched).
- **Warehouse credentials** are stored encrypted under the same at-rest scheme; prefer OAuth/key-pair auth to stored passwords.
- **ThoughtSpot Software:** no at-rest encryption statement fetched; use volume/disk encryption on cluster nodes.

## Transport encryption

- **Software:** TLS configured in Admin Console > Security > Configure (PEM cert chain + unencrypted PEM private key, RSA 2048 or 4096). Recommended minimum **TLS 1.2**, but **TLS 1.1 and 1.0 can still be selected**: never lower it. Documented LB cipher string `EECDH+AESGCM:EDH+AESGCM:AES256+EECDH:AES256+EDH`; port 443.
- **Cloud:** vendor-terminated HTTPS; TLS versions not stated on the pages fetched.
- **Warehouse connections** (Snowflake, BigQuery, Databricks, Redshift...): each live query is a driver TLS handshake to the warehouse; enforce TLS and verify on every connection. Bridge connectivity exists for private networks.

## Post-quantum status

- No ThoughtSpot PQC statement found. Cloud client TLS is the vendor's choice; Software PQ depends on the fronting proxy/LB. Documented Software certs are RSA (quantum-vulnerable signatures) and the documented cipher list is TLS 1.2 ECDHE/DHE only (no PQ groups).
- At rest uses symmetric AWS KMS keys (not the urgent quantum target). The warehouse leg carries the data volume: check each warehouse's PQ status.

## Actions

1. Software: set minimum TLS 1.2 (prefer TLS 1.3 at a PQ-capable LB) and replace the default node certificate.
2. Cloud on AWS VPT: adopt BYOK with documented key-revocation runbooks and KMS key policy alerts.
3. Enforce TLS and OAuth/key-pair auth on every warehouse connection.
4. Rotate trusted-auth secrets and embed tokens; test `openssl s_client -tls1_3 -groups X25519MLKEM768` against the instance URL.

## Verification gaps

- The "Security in ThoughtSpot editions" page failed to fetch (2026-12-05); Cloud at-rest algorithm and TLS versions not stated on pages read.

## Sources

- https://docs.thoughtspot.com/cloud/26.9.0.cl/byok-aws (fetched 2026-12-05)
- https://docs.thoughtspot.com/software/latest/admin-portal-ssl-configure (fetched 2026-12-05)
- https://docs.thoughtspot.com/cloud/26.9.0.cl/byok (located via search 2026-12-05, not fetched)
- https://docs.thoughtspot.com/cloud/26.10.0.cl/editions-security (located via search 2026-12-05, fetch failed)
- https://docs.thoughtspot.com/cloud/26.9.0.cl/connections-bridge (located via search 2026-12-05, not fetched)

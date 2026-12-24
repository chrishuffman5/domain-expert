# Google Cloud Storage Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the bucket's actual configuration.

## Storage encryption

- **Always on:** Cloud Storage encrypts all data server-side before it is written to disk, at no charge, using **AES-256**, in most cases in GCM mode. Google-managed keys by default.
- **CMEK:** keys you create in Cloud KMS (software, HSM-backed or externally held via EKM). You grant, revoke and rotate them; Cloud Storage uses symmetric KMS keys, so the wrap is not Shor-exposed. Existing skill guidance: 90-day rotation for regulated data.
- **CSEK:** you supply the key per request; "the key is not stored by Google". It rides in request headers protected only by TLS. Losing it loses the data.
- **Client-side encryption:** data arrives already encrypted and is still encrypted server-side.
- **Encryption type enforcement (GA April 2026):** per-bucket `googleManagedEncryptionEnforcementConfig`, `customerManagedEncryptionEnforcementConfig`, `customerSuppliedEncryptionEnforcementConfig`, each with `restrictionMode` `NotRestricted` or `FullyRestricted`. gcloud: `gcloud storage buckets create|update --encryption-enforcement-file` (JSON keys `gmekEnforcement`, `cmekEnforcement`, `csekEnforcement`).

## Transport encryption

- Google recommends TLS (HTTPS) for all reads and writes; the JSON and XML APIs are served from `storage.googleapis.com` (and regional `storage.<region>.rep.googleapis.com`).
- Client TLS stack: gcloud/Python use OpenSSL; the Go library uses Go `crypto/tls`; Java uses the JDK or Conscrypt; Node uses its bundled OpenSSL.
- Backend buckets behind an external Application Load Balancer use the LB's SSL policy on the client leg.
- Google-internal service-to-service traffic (transfers, replication) uses ALTS (see `pqc-security.md`).
- Avoid dotted bucket names with HTTPS (certificate mismatch).

## Post-quantum status

- `*.googleapis.com` (including `storage.googleapis.com`) negotiates hybrid ML-KEM with clients that offer it; no GCS-specific statement.
- Cloud Load Balancing offers `X25519MLKEM768` by default since October 2026 (opt out with `post-quantum-key-exchange: DEFERRED` until October 2027).
- At rest (AES-256, symmetric CMEK) is not quantum-vulnerable. V4 signed URLs remain RSA/HMAC.
- Details and client runtime minimums: `pqc-security.md`.

## Actions

1. Run clients on PQ-capable runtimes (OpenSSL 3.5+, Go 1.24+ with go.mod `go` >= 1.24) and confirm the negotiated group.
2. Enforce encryption types per bucket: restrict CSEK (`FullyRestricted`) and require CMEK where policy demands it.
3. Use CMEK in Cloud KMS with scheduled rotation; avoid CSEK for long-lived data.
4. Leave the load balancer PQ default on; do not set `DEFERRED` without a dated exception.
5. Prefer HMAC or short-lived service-account signing for signed URLs; retire long-lived RSA keys.

## Verification gaps

- The pages fetched do not describe the DEK/KEK hierarchy for default encryption or state a minimum TLS version for `storage.googleapis.com`.
- No CMEK org-policy constraint is named on the enforcement page.

## Sources

- https://docs.cloud.google.com/storage/docs/encryption (fetched 2026-12-05)
- https://docs.cloud.google.com/storage/docs/encryption/default-keys (fetched 2026-12-05)
- https://docs.cloud.google.com/storage/docs/encryption/enforce-encryption-types (fetched 2026-12-05)
- https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls (fetched 2026-12-05 by the PQC pass)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (fetched by the PQC pass)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-05 by the PQC pass)

# Databricks Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption (AWS)

- Customer-managed keys, **Enterprise tier**: AWS KMS keys for managed services (control-plane data: notebooks, secrets, queries) and for workspace storage (S3, optionally EBS). Cipher not stated.
- Data in your own S3/ADLS/GCS follows that bucket's encryption.

## Transport encryption

- Control-plane TLS versions not stated.
- **Worker-to-worker traffic is unencrypted by default.** An optional init script encrypts it with AES-256 over TLS 1.3. Listed instance families (with Nitro in-transit encryption) encrypt automatically.

## Post-quantum status

- No vendor statement found.

## Actions

1. Enable inter-worker encryption (init script or encrypting instance families) for sensitive workloads.
2. Use customer-managed keys for both managed services and workspace storage on Enterprise.

## Verification gaps

- The encryption overview page says the worker init script uses AES-128; the dedicated page says AES-256. The dedicated page is used here.

## Sources

- https://docs.databricks.com/aws/en/security/keys/
- https://docs.databricks.com/aws/en/security/keys/encrypt-otw

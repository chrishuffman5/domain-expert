# Amazon DynamoDB Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Always on, AES-256. Envelope encryption: a KMS key encrypts the root of the key hierarchy.
- Key options: AWS owned (default, free), AWS managed (`aws/dynamodb`), or customer managed (auditable in CloudTrail, revocable).
- Covers tables, indexes, streams, backups, global tables and DAX.

## Transport encryption

- TLS 1.2 required, 1.3 recommended. Forward-secret cipher suites required.

## Post-quantum status

- **Live** on non-FIPS endpoints: hybrid post-quantum key exchange is available, but **clients must be updated** to SDK/CRT versions that offer it.
- FIPS endpoints and DAX: "coming soon".

## Actions

1. Update AWS SDKs / CRT so clients negotiate PQ key exchange with the non-FIPS endpoints.
2. Use a customer managed key for tables that need key revocation or audit.
3. If FIPS endpoints are mandatory, track AWS's PQ readiness page for the FIPS rollout.

## Sources

- https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/EncryptionAtRest.html
- https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/encryption.howitworks.html
- https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/inter-network-traffic-privacy.html
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/

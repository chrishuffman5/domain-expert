# Amazon Neptune Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Yes, **at cluster creation only**. Keys in AWS KMS (`aws/rds` default, or your key).
- Covers storage, logs, backups and snapshots. Not logs exported to CloudWatch (encrypt the log group separately).
- Cipher not stated on the page read.

## Transport encryption

- HTTPS only on engine 1.0.4.0+. Minimum TLS 1.2; TLS 1.3 from engine 1.3.2.0. AES-GCM suites.

## Post-quantum status

- Not listed by AWS on its PQ readiness page.

## Actions

1. Create clusters encrypted with a customer managed key; unencrypted clusters need snapshot-restore to change.
2. Run engine 1.3.2.0+ for TLS 1.3.

## Sources

- https://docs.aws.amazon.com/neptune/latest/userguide/encrypt.html
- https://docs.aws.amazon.com/neptune/latest/userguide/security-ssl.html

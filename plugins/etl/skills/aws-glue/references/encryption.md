# AWS Glue Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the account settings and Glue version.

## Storage encryption

- **Data Catalog metadata**: opt-in per account/Region ("you can also turn on encryption of the entire Data Catalog"). Console: **Metadata encryption** with a customer managed key or the AWS managed `aws/glue` key. Semantic search and business context need a customer managed key.
- **Connection passwords**: enable `ConnectionPasswordEncryption` in the Data Catalog encryption settings; the password is then stored in `ENCRYPTED_PASSWORD`. Prefer `SECRET_ID` (Secrets Manager) so no password sits in the connection at all.
- **Security configuration** (attach to jobs, crawlers, dev endpoints): S3 output SSE-S3 or SSE-KMS, **CloudWatch logs encryption** (key policy must allow `logs.<region>.amazonaws.com`, plus `logs:AssociateKmsKey`), **Job bookmark encryption** (bookmarks written to S3, KMS key).
- **KMS keys: symmetric only.** Glue rejects asymmetric KMS keys. Job role needs `kms:Encrypt`, `kms:Decrypt`, `kms:GenerateDataKey` on the key.

## Transport encryption

- Glue API endpoints: HTTPS via the AWS SDK/CLI; endpoint TLS policy and SDK minimums are in the `aws` skill (cloud-platforms plugin).
- **JDBC connections: TLS not enforced by default.** `JDBC_ENFORCE_SSL` (default `false`) enables SSL with hostname matching on the client; console "Require SSL connection".
- Custom CA: `CUSTOM_JDBC_CERT` (S3 path to a PEM root cert, X.509 only). Glue validates it: signature SHA256/384/512withRSA, key at least 2048 bits; `SKIP_CUSTOM_JDBC_CERT_VALIDATION` (default `false`) bypasses the check, so never set it. `CUSTOM_JDBC_CERT_STRING` pins the server DN (Oracle `SSL_SERVER_CERT_DN`, SQL Server `hostNameInCertificate`).
- **Kafka connections: `KAFKA_SSL_ENABLED` defaults to `true`.**
- Spark/JDBC legs run on the Glue runtime's JVM (Java 17 on Glue 5.x per this skill's architecture reference); Python shell jobs use the runtime's OpenSSL.

## Post-quantum status

- No Glue PQC statement on the pages read (2026-12-05).
- AWS endpoints Glue jobs call (S3 since 2025-11-19; KMS, Secrets Manager per the `aws` skill) accept hybrid ML-KEM when the client offers it. JDK 17 JSSE does not (JDK hybrid TLS pending JEP 527: Candidate, no target release), so JDBC and Spark legs are classical.
- Note: Glue's custom JDBC cert check only permits RSA signatures, so ML-DSA or ECDSA database certificates need `SKIP_CUSTOM_JDBC_CERT_VALIDATION` or a different trust path.
- At-rest encryption is KMS symmetric (AES-256), not Shor-exposed.

## Actions

1. Turn on Data Catalog **Metadata encryption** and `ConnectionPasswordEncryption`, using a customer managed symmetric key; move connection credentials to Secrets Manager (`SECRET_ID`).
2. Attach a security configuration to every job and crawler: SSE-KMS for S3, CloudWatch logs encryption, job bookmark encryption.
3. Set `JDBC_ENFORCE_SSL=true` on every JDBC connection, with `CUSTOM_JDBC_CERT` for private CAs; never skip cert validation.
4. Keep cross-cloud/on-prem JDBC legs on private connectivity (VPC, Direct Connect, VPN) because the JVM legs stay classical.

## Verification gaps

- Default encryption of the Data Catalog without opt-in, shuffle/temporary storage on workers, interactive sessions, and TLS versions on JDBC: not stated in the pages read as of 2026-12-05.

## Sources

- https://docs.aws.amazon.com/glue/latest/dg/encryption-at-rest.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/glue/latest/dg/set-up-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/glue/latest/webapi/API_Connection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/glue/latest/dg/console-security-configurations.html (located via search 2026-12-05, not fetched)

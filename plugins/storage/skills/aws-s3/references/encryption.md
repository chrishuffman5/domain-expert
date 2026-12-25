# Amazon S3 Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the bucket's actual configuration.

## Storage encryption

- **On by default:** since 2023-01-05 every new object upload is encrypted at no cost; SSE-S3 is the default configuration for every bucket.
- **SSE-S3:** AES-256, a unique key per object, and each object key is encrypted with a regularly rotated S3 root key.
- **SSE-KMS:** data keys come from an AWS KMS key (AWS managed or customer managed). Use customer managed keys for key policy control, cross-account audit and CloudTrail evidence. S3 Bucket Keys reduce KMS calls.
- **DSSE-KMS:** two independent AES-256 layers (KMS data key, then a separate S3-managed key) for dual-layer compliance requirements.
- **SSE-C:** the client sends the key with every request. Since April 2026 SSE-C is disabled for new writes on all new general purpose buckets (and existing buckets in accounts with no SSE-C encrypted objects); re-enabling needs `PutBucketEncryption`. AWS recommends keeping it disabled.
- **Client-side encryption** keeps keys separate from S3 entirely.
- Options are mutually exclusive per object. SSE-FSX covers FSx file systems accessed through S3 access points.
- Key wrapping: SSE-S3 and DSSE-KMS layers are AES-256. That SSE-KMS accepts only symmetric KMS keys (no RSA wrap) is [UNVERIFIED]: not stated on the page fetched 2026-12-05.

## Transport encryption

- All S3 API traffic is HTTPS (TLS). Require it with a Deny on `aws:SecureTransport = false` and the `s3-bucket-ssl-requests-only` AWS Config rule.
- Alarm on CloudTrail `tlsDetails.tlsVersion NOT EXISTS` to catch plaintext HTTP attempts.
- `s3:TlsVersion` can raise the floor per bucket policy (existing skill guidance; the security best-practices page does not mention it). The service-wide TLS minimum was not restated on the pages fetched.
- Never pin S3's public certificates: AWS renews them with new key pairs.
- The TLS library is the client's: AWS CLI v2 / SDKs (OpenSSL, Go `crypto/tls`, AWS-LC via CRT, JDK) decide the cipher suite and key exchange.
- Replication (CRR/SRR) and S3 to KMS calls are AWS-internal; their PQ status is not documented.

## Post-quantum status

- Regional S3, S3 Tables and S3 Express One Zone endpoints accept hybrid ML-KEM key exchange since 2025-11-19; S3 Vectors and PrivateLink interface endpoints since 2026-11-17. No server setting: the client decides.
- Clients need documented minimum SDK/CLI versions (CLI 2.34.54 on Linux, Go 1.24, Node 22.20, Java CRT 2.35.11).
- At rest (AES-256, symmetric KMS keys) is not quantum-vulnerable. SigV4a (ECDSA) has no PQ statement.
- Details, SDK table and verification: `pqc-security.md`.

## Actions

1. Deny non-TLS requests on every bucket (`aws:SecureTransport`) and add the Config rule and CloudTrail alarm.
2. Upgrade CLI/SDK runtimes to the PQ-capable minimums and confirm `X25519MLKEM768` is negotiated from real clients.
3. Keep SSE-C disabled; use SSE-KMS with customer managed keys (or DSSE-KMS where dual layers are mandated).
4. Enable S3 Bucket Keys on SSE-KMS buckets to cut KMS cost and request rate.
5. Raise `s3:TlsVersion` to 1.3 once every client supports it.

## Verification gaps

- The pages fetched do not state S3's service-wide minimum TLS version or TLS 1.3 availability per endpoint type.
- PQ status of AWS-internal replication and S3 to KMS calls is not documented.
- PQ coverage of FIPS, dual-stack, Transfer Acceleration and access point hostnames is not named in the announcements.

## Sources

- https://docs.aws.amazon.com/AmazonS3/latest/userguide/serv-side-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/security-best-practices.html (fetched 2026-12-05)
- https://aws.amazon.com/about-aws/whats-new/2025/11/s3-post-quantum-tls-key-exchange-endpoints/ (fetched 2026-12-05 by the PQC pass)
- https://aws.amazon.com/about-aws/whats-new/2026/11/amazon-s3-post-quantum-tls-key-exchange-support/ (fetched 2026-12-05 by the PQC pass)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04 by the PQC pass)

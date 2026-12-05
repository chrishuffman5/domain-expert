# Amazon SQS and SNS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the queue/topic attributes and the SDK versions you actually run.

## Storage encryption

- **Disk encryption always**: SQS and SNS state that by default they store messages and files using disk encryption. Server-side encryption (SSE) adds message-level encryption before the data reaches that encrypted file system; both services recommend SSE.
- **SQS SSE scope**: encrypts the **message body** only. Not encrypted: queue metadata (name, attributes), message metadata (message ID, timestamp, **message attributes**) and per-queue metrics. Never put secrets in message attributes.
- **SQS key options**: SSE-SQS (SQS-owned keys) or SSE-KMS with the AWS managed key `alias/aws/sqs` (unique per account/Region) or a customer managed KMS key, same or other account.
- **Envelope model (SSE-KMS)**: the KMS key encrypts a data key; the encrypted data key is stored with the encrypted message. `KmsDataKeyReusePeriodSeconds` 60-86,400 s, default 300. If KMS is unreachable, SQS keeps using the cached data key.
- **Only new messages**: enabling SSE does not encrypt backlogged messages; changing the key does not re-encrypt existing ones.
- **Cross-account gotcha**: a queue on the AWS managed key cannot invoke a Lambda function in another account; use a customer managed key whose key policy grants the other principals.
- **SNS SSE**: encrypts messages before SNS stores them; key options (AWS managed vs customer managed KMS key) are not on the overview page read [UNVERIFIED]. It does not cover messages after delivery to subscribers.

## Transport encryption

- Client/API: HTTPS endpoints (`sqs.<region>.amazonaws.com`, `sns.<region>.amazonaws.com`) or interface VPC endpoints. "All requests to queues with SSE enabled must use HTTPS and Signature Version 4."
- Enforce TLS on every queue and topic with a resource policy that denies `aws:SecureTransport = false`.
- SNS delivery legs: SNS to SQS/Lambda stays inside AWS; **HTTP/S subscriptions** use whatever TLS the subscriber endpoint offers; plain `http://` subscriptions are unencrypted. Use `https://` only. Message signatures use RSA certificates; prefer `SignatureVersion` 2 (SHA256) [UNVERIFIED in this pass].
- TLS versions and cipher defaults are not stated on the SQS/SNS data-encryption pages read.

## Post-quantum status

- No SQS/SNS statement on hybrid ML-KEM endpoints found [UNVERIFIED]. The client side is documented: AWS SDKs offer `X25519MLKEM768` by default on Go 1.24+, Node.js 22.20+/24.9+, AWS CLI v2.34.54+ on Linux, Rust crates after 2025-08-29, Kotlin 1.5.78+ (Linux) and the Java `AwsCrtHttpClient` 2.35.11+; others depend on system OpenSSL 3.5+.
- Default JDK HTTP clients wait for a JDK that ships JEP 527 (Candidate, no target release as of 2026-12).
- SSE-KMS queues/topics call KMS on your behalf; producer/consumer KMS calls inherit your SDK's PQ TLS.
- See SKILL.md `## Post-Quantum Cryptography (PQC)` for actions.

## Actions

1. Deny `aws:SecureTransport=false` on every queue and topic policy; reject `http://` SNS subscriptions.
2. Enable SSE on every queue and topic; use a customer managed KMS key where you need key-policy control, CloudTrail audit or cross-account producers.
3. Move sensitive values out of message attributes into the (encrypted) body, or encrypt them client-side.
4. Upgrade SDKs/CLI to a PQ-TLS-default version from the AWS PQ TLS table and test endpoints with `openssl s_client -groups X25519MLKEM768`.
5. Re-send or drain backlog after enabling SSE; it only covers new messages.

## Verification gaps

- Whether SSE-SQS is the default for new queues, and the SSE algorithm, are not stated on the SQS SSE page read (2026-12-05).
- SNS SSE default and TLS versions for SQS/SNS endpoints not stated on the pages read.
- Endpoint-side hybrid ML-KEM for SQS/SNS not documented.

## Sources

- https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-data-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-server-side-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/sns/latest/dg/sns-data-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-key-management.html (located via page link 2026-12-05, not fetched)

# Amazon S3: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Client to S3 endpoint (`s3.<region>.amazonaws.com`, access points, S3 Express, Transfer Acceleration) | TLS key exchange (ECDHE) | Harvest-now-decrypt-later (HNDL). Object bodies, presigned URLs, and SSE-C keys in headers travel inside TLS | Urgent |
| SSE-C (customer key sent in a request header) | None of its own. The AES-256 key is protected only by TLS | HNDL: a recorded session later exposes the data key. SSE-C is disabled by default for new buckets since April 2026 (see SKILL.md) | High |
| SSE-S3, SSE-KMS, DSSE-KMS at rest | AES-256-GCM under KMS symmetric keys | Not quantum-vulnerable at 256 bits | None |
| S3 to KMS calls (SSE-KMS `GenerateDataKey`/`Decrypt`) | AWS-internal TLS | AWS-managed [UNVERIFIED: no PQ statement found for S3-to-KMS internal calls] | Unknown |
| Replication (CRR/SRR), Batch Operations, S3 to S3 copies | AWS-internal transport | AWS-managed [UNVERIFIED] | Unknown |
| Presigned URLs, SigV4/SigV4a request signing | HMAC-SHA256 (SigV4), ECDSA P-256 (SigV4a, multi-Region access points) | SigV4 is symmetric and not exposed. SigV4a signatures could be forged later by a quantum adversary, but they are short-lived | Low |
| CloudFront in front of S3 | Viewer TLS | CloudFront supports hybrid PQ TLS for viewers (sibling verification, see Sources) | Covered if used |

## Vendor PQC status

- **S3 endpoints:** since 2025-11-19, regional S3, S3 Tables, and S3 Express One Zone endpoints support ML-KEM post-quantum TLS key exchange in all AWS Regions, at no extra cost, for "all clients configured to use the ML-KEM key exchange algorithm" (https://aws.amazon.com/about-aws/whats-new/2025/11/s3-post-quantum-tls-key-exchange-endpoints/, fetched 2026-12-05). On 2026-11-17, AWS extended this to S3 Vectors endpoints and AWS PrivateLink interface endpoints for S3. No endpoint configuration is needed: endpoints "automatically negotiate the strongest key exchange that your client software supports" (https://aws.amazon.com/about-aws/whats-new/2026/11/amazon-s3-post-quantum-tls-key-exchange-support/, fetched 2026-12-05). Neither announcement mentions FIPS, dual-stack, Transfer Acceleration, or access point hostnames [UNVERIFIED for those endpoints]. Test them (see Verification).
- **Clients:** the AWS SDK reference guide lists the minimum versions at which SDKs and the CLI offer and prefer `X25519MLKEM768`. If the server does not support it, these clients fall back to classical ECDHE.

| Client | Minimum for hybrid PQ TLS |
|---|---|
| AWS CLI v2 (Linux) | v2.34.54 (bundles OpenSSL 3.5.6). macOS: Homebrew OpenSSL 3.5+ |
| Go SDK | Go 1.24 |
| Java SDK v2 | v2.35.11+ with `AwsCrtHttpClient` (JDK-native hybrid TLS is pending JEP 527, a Candidate with no target release as of 2026-12) |
| Node.js SDK | Node.js 22.20 (LTS) or 24.9.0 |
| Python (Boto3) | Python 3.14.6 from python.org (OpenSSL 3.5.7) or system OpenSSL 3.5+. AL2023.12+: `sudo update-crypto-policies --set DEFAULT:PQ` |
| Rust SDK | Service crates published after 2025-08-29 |
| Kotlin SDK | v1.5.78 (Linux) |
| C++ SDK | v1.11.673+ with `AwsCrtHttpClient`, or system OpenSSL 3.5+ |
| .NET SDK | Linux: OpenSSL 3.5+. Windows/macOS: .NET 10+ |
| PHP, Ruby | OS OpenSSL 3.5+ |
| SAP ABAP, Swift SDKs, Tools for PowerShell | Not planned |

- **Mountpoint for Amazon S3, s3fs, rclone, third-party S3 tools:** PQ depends on each tool's TLS library (for example, the AWS CRT or Go `crypto/tls`). Check each tool.
- **KMS:** ML-DSA and ML-KEM key specs exist (see the `aws-secrets` skill). S3 SSE-KMS uses symmetric KMS keys only, which is already quantum-resistant.

## Configuration

S3 has no server-side setting for key-exchange groups. To get hybrid PQ TLS, upgrade the client and its TLS stack.

```bash
# Linux CLI
aws --version                          # need >= 2.34.54
# Amazon Linux 2023.12+ system-wide PQ policy (Boto3, PHP, Ruby, curl)
sudo update-crypto-policies --set DEFAULT:PQ
```

```java
// Java SDK v2 before 2.35.11: opt in explicitly
S3Client s3 = S3Client.builder()
    .httpClient(AwsCrtHttpClient.builder().postQuantumTlsEnabled(true).build())
    .build();
```

Bucket-policy guardrails (classical, but they shrink the HNDL surface):

```json
{"Effect":"Deny","Principal":"*","Action":"s3:*",
 "Resource":["arn:aws:s3:::BUCKET","arn:aws:s3:::BUCKET/*"],
 "Condition":{"Bool":{"aws:SecureTransport":"false"}}}
```

```json
{"Effect":"Deny","Principal":"*","Action":"s3:*",
 "Resource":["arn:aws:s3:::BUCKET","arn:aws:s3:::BUCKET/*"],
 "Condition":{"NumericLessThan":{"s3:TlsVersion":"1.3"}}}
```

Only enforce TLS 1.3 after you confirm that every client supports it. Hybrid ML-KEM groups exist only in TLS 1.3.

## Verification

```bash
# Does the endpoint accept the hybrid group? (needs OpenSSL 3.5+ locally)
openssl s_client -connect s3.us-east-1.amazonaws.com:443 \
  -servername s3.us-east-1.amazonaws.com -groups X25519MLKEM768 -brief </dev/null
# A successful handshake with "Negotiated TLS1.3 group: X25519MLKEM768" means the endpoint supports it.
# A handshake failure means that endpoint (e.g. a FIPS or acceleration hostname) did not accept the group.
```

- CloudTrail S3 data events carry `tlsDetails` (`tlsVersion`, `cipherSuite`). For PQ-capable services, AWS documents a `tlsDetails.keyExchange` value such as `X25519MLKEM768`. Whether S3 data events populate `keyExchange` is [UNVERIFIED]. Check one recent event before you build an alarm on it.
- Client side: for SDK debug logs or a packet capture, look for key share group `X25519MLKEM768` (codepoint 0x11EC) in the ClientHello and ServerHello.

## Interim hardening

- Move SSE-C workloads to SSE-KMS. SSE-C puts the data key on the wire, where HNDL can capture it.
- Require TLS 1.3 (`s3:TlsVersion`) where clients allow it, and deny non-TLS access (`aws:SecureTransport`).
- Use VPC endpoints, so traffic avoids the public internet. PrivateLink interface endpoints for S3 support ML-KEM key exchange since 2026-11-17. Gateway endpoints route to the regional endpoint.
- For internet-facing download paths, put CloudFront in front of the bucket (origin access control). Viewers then get hybrid PQ TLS where CloudFront supports it.
- For data that must stay confidential for 10+ years, encrypt it client-side with AES-256 before upload (S3 Encryption Client, using KMS symmetric keys), so S3 transport is not the only protection.
- Upgrade the AWS CLI, SDKs, and OpenSSL now. Regional S3 endpoints already accept ML-KEM, so the client is the deciding factor.

## Gaps and roadmap

- PQ TLS on FIPS, dual-stack, Transfer Acceleration, and access point hostnames is not named in the AWS announcements [UNVERIFIED]. Test before relying on it.
- No PQ statement was found for SigV4a (ECDSA) [UNVERIFIED].
- The PQ status of AWS-internal transport (replication, S3 to KMS) is not documented here [UNVERIFIED].

## Sources

- AWS What's New, "Amazon S3 now supports post-quantum TLS key exchange on S3 endpoints" (2025-11-19): https://aws.amazon.com/about-aws/whats-new/2025/11/s3-post-quantum-tls-key-exchange-endpoints/ (fetched 2026-12-05)
- AWS What's New, "Amazon S3 adds post-quantum TLS key exchange support to additional S3 endpoints" (2026-11-17): https://aws.amazon.com/about-aws/whats-new/2026/11/amazon-s3-post-quantum-tls-key-exchange-support/ (fetched 2026-12-05)
- AWS SDKs and Tools Reference Guide, hybrid post-quantum TLS details: https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04)
- KMS/ACM/Secrets Manager hybrid ML-KEM endpoints and the CloudTrail `tlsDetails.keyExchange` field: see the `aws-secrets` skill (security plugin), which verified these facts 2026-12-04
- CloudFront viewer PQ TLS and ELB `-PQ-2025-09` policies: sibling-agent verification 2026-12-04, per the batch spec (not refetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- NIST IR 8547 (transition timeline): https://csrc.nist.gov/pubs/ir/8547/ipd (standard; not fetched in this pass)

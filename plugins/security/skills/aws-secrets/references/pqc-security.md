# AWS Secrets Manager + KMS: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Client to Secrets Manager / KMS / ACM API endpoints | TLS key exchange | Harvest-now-decrypt-later (HNDL): `GetSecretValue` responses and KMS `Decrypt`/`GenerateDataKey` plaintext travel inside TLS | Urgent |
| Secrets Manager at rest | Envelope encryption under a KMS symmetric key (AES-256-GCM) | Not quantum-vulnerable at 256 bits | None |
| KMS symmetric keys (`SYMMETRIC_DEFAULT`), HMAC keys | AES-256-GCM, HMAC-SHA2 | Not vulnerable | None |
| KMS RSA `ENCRYPT_DECRYPT` keys, ECDH `KEY_AGREEMENT` keys | RSA-OAEP / ECDH | HNDL: ciphertexts or derived secrets captured today break later | High |
| KMS RSA/ECC/Ed25519 `SIGN_VERIFY` keys (code signing, JWTs, documents) | Classical signatures | Forgery later; long-lived signatures and roots matter | Medium |
| `GetParametersForImport` (BYOK key import wrapping) | RSA-OAEP wrapping key | HNDL on imported key material if the transcript is captured | Medium |
| Rotation Lambdas to databases (RDS, Redshift, DocumentDB) | Database TLS | HNDL on new credentials; decided by the DB engine and the Lambda runtime's TLS library | High |
| Cross-region secret replication, multi-Region KMS keys | AWS internal transport | AWS-managed [UNVERIFIED: no PQ statement found for internal replication] | Unknown |
| ACM-issued public certificates (where ACM fronts your endpoints) | RSA/ECDSA signatures | Forgery later | Medium |

## Vendor PQC status

**Hybrid PQ TLS on service endpoints**
- KMS: hybrid PQ TLS (ECDH + ML-KEM) "in all AWS Regions where it is available, on all endpoints including FIPS 140-3 validated endpoints", served by s2n-tls. CloudTrail shows the negotiated group in `tlsDetails.keyExchange`, for example `X25519MLKEM768`.
- KMS, ACM, Secrets Manager: ML-KEM hybrid key agreement on non-FIPS endpoints in all `aws` partition Regions (AWS Security Blog, 2025-04-07). CRYSTALS-Kyber was supported through 2025 and "will be removed across all AWS service endpoints in 2026 in favor of ML-KEM". Clients that only offer Kyber fall back to classical key agreement.
- Secrets Manager docs: hybrid PQ TLS is supported in all Regions except China Regions.

**Secrets Manager clients (What's New 2026-04-14; Security Blog 2026-04-24, updated 2026-06-12)**
- Workload Credentials Provider (formerly Secrets Manager Agent) v2.0.0+: hybrid PQ preferred by default.
- AWS Lambda extension (Parameters and Secrets) v19+: default.
- Secrets Manager CSI driver / AWS Secrets and Configuration Provider v2.0.0+: default.
- Caching clients inherit the SDK's TLS behaviour. Java caching clients need both the JDBC driver flag and the Java caching flag set.

**AWS SDKs and CLI (SDKs and Tools Reference Guide, "Enabling hybrid post-quantum TLS")**

| Client | PQ TLS status |
|---|---|
| Go SDK | Default with Go 1.24+ (Go `crypto/tls` prefers `X25519MLKEM768`) |
| Java SDK v2 | `AwsCrtHttpClient` enables and prefers PQ by default from v2.35.11. Earlier versions need `postQuantumTlsEnabled(true)` on the CRT client. Other HTTP clients wait on JEP 527 (Candidate, no target release as of 2026-12) |
| Rust SDK | Default for service clients published after 2025-08-29 |
| Node.js SDK | Default on Node.js 22.20+ (LTS) and 24.9.0+ (bundled OpenSSL 3.5) |
| Kotlin SDK | Default on Linux from v1.5.78; macOS/Windows depend on system libraries |
| Python (Boto3) | Needs OpenSSL 3.5+. python.org installers bundle it from Python 3.14.6. On Linux also set a PQ crypto policy, for example `sudo update-crypto-policies --set DEFAULT:PQ` on AL2023.12+ |
| .NET SDK | Linux: OpenSSL 3.5+. Windows/macOS: .NET 10 (Windows 11) |
| C++ SDK | Opt-in: v1.11.673+ with `AwsCrtHttpClient` (`-DUSE_CRT_HTTP_CLIENT=ON -DUSE_TLS_V1_3=ON`), or system OpenSSL 3.5+ |
| PHP, Ruby | System OpenSSL 3.5+ |
| AWS CLI v2 | Default on Linux from v2.34.54 (bundled OpenSSL 3.5.6). macOS via Homebrew with upgraded OpenSSL |
| SAP ABAP, Swift SDKs, Tools for PowerShell | Not planned |

**PQC keys in KMS**
- ML-DSA signing keys: key specs `ML_DSA_44`, `ML_DSA_65`, `ML_DSA_87`. Signing algorithm `ML_DSA_SHAKE_256`. Message types `RAW` (up to 4 KB) or `EXTERNAL_MU` (caller computes the 64-byte μ per FIPS 204 section 6.2; this is not HashML-DSA). Announced June 2025.
- ML-KEM keys: key specs `ML_KEM_512`, `ML_KEM_768`, `ML_KEM_1024`, `KeyUsage` `ENCAPSULATE_DECAPSULATE`, with `Encapsulate` / `Decapsulate` APIs (32-byte shared secret). Not available in China Regions.
- Both are generated and used inside FIPS 140-3 Security Level 3 validated HSMs.
- No SLH-DSA, LMS, or XMSS key specs in the KMS API model as of 2026-12-04.

## Configuration

**Prefer clients that default to PQ.** Upgrade the Workload Credentials Provider to 2.0.0+, the Lambda extension to v19+, the CSI provider to 2.0.0+, the AWS CLI to 2.34.54+, and SDK runtimes per the table above.

**Java SDK v2 earlier than 2.35.11 (explicit opt-in):**

```java
SdkAsyncHttpClient crt = AwsCrtAsyncHttpClient.builder()
        .postQuantumTlsEnabled(true)
        .build();
SecretsManagerAsyncClient sm = SecretsManagerAsyncClient.builder()
        .httpClient(crt)
        .build();
KmsAsyncClient kms = KmsAsyncClient.builder().httpClient(crt).build();
```

**Rust:** enable the rustls `prefer-post-quantum` feature on older crates. Newer clients default to PQ.

**Linux Python/Ruby/PHP hosts:** use OpenSSL 3.5+ and a crypto policy that includes PQ groups (`update-crypto-policies --set DEFAULT:PQ` on AL2023.12+).

**Never pin a group list that drops ML-KEM** (for example a custom `CurvePreferences` in Go or an OpenSSL `Groups` line without `X25519MLKEM768`). Pinning silently reverts to classical key exchange.

**ML-DSA signing key in KMS:**

```bash
aws kms create-key --key-spec ML_DSA_65 --key-usage SIGN_VERIFY \
  --description "PQ release signing"

aws kms sign --key-id alias/pq-release --message fileb://manifest.json \
  --message-type RAW --signing-algorithm ML_DSA_SHAKE_256 \
  --output text --query Signature | base64 -d > manifest.sig

aws kms get-public-key --key-id alias/pq-release   # verify offline with OpenSSL 3.5+
```

For messages over 4 KB, compute μ locally and sign with `--message-type EXTERNAL_MU`.

**ML-KEM key in KMS (key establishment):**

```bash
aws kms create-key --key-spec ML_KEM_768 --key-usage ENCAPSULATE_DECAPSULATE
```

## Verification

- **CloudTrail:** for `GetSecretValue`, `Decrypt`, `GenerateDataKey`, and similar events, check `tlsDetails.keyExchange`. `X25519MLKEM768` means hybrid PQ; `x25519` or a classical curve means the client did not offer ML-KEM. Service-invoked calls (`userIdentity.invokedBy`) have no `tlsDetails`.
- **CloudWatch metric filter** (from the KMS docs) to alarm on non-PQ calls:

```
{ ($.eventSource = "kms.amazonaws.com") &&
  ($.userIdentity.invokedBy NOT EXISTS) &&
  (($.tlsDetails.keyExchange != "*MLKEM*") ||
  ($.tlsDetails.keyExchange NOT EXISTS)) }
```

  Use the same pattern with `secretsmanager.amazonaws.com`.
- **Direct probe** (OpenSSL 3.5+):

```bash
openssl s_client -connect secretsmanager.us-east-1.amazonaws.com:443 -tls1_3 \
  -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

- **Key inventory:** `aws kms describe-key --key-id <id> --query 'KeyMetadata.[KeySpec,KeyUsage]'`. Flag `RSA_*` keys with `ENCRYPT_DECRYPT` and ECC keys with `KEY_AGREEMENT` for HNDL review.

## Interim hardening

- Always encrypt secrets and data with symmetric KMS keys (`SYMMETRIC_DEFAULT`, AES-256-GCM). They are already quantum-resistant.
- Never use KMS RSA `ENCRYPT_DECRYPT` keys or ECDH `KEY_AGREEMENT` keys to protect data with a long confidentiality life. Move to symmetric envelope encryption, or ML-KEM `Encapsulate` where an asymmetric pattern is required.
- Rotate any secret that crossed the network on a non-PQ client after you upgrade. A captured session exposes the value forever, but rotation limits how long it stays useful.
- Use CloudTrail `tlsDetails` to find laggard clients (old SDKs, JDK without CRT, Python on OpenSSL < 3.5, PowerShell tools) and prioritise them.
- Watch for middleboxes and TLS-inspecting proxies that break large ClientHellos (about +1,600 bytes). Test from each network path before enforcing.
- Keep signing-key lifetimes and certificate validity short so a later move to ML-DSA is a rotation, not a migration.

## Gaps and roadmap

- FIPS endpoint parity: KMS documents PQ TLS on FIPS endpoints. The 2025 blog scoped Secrets Manager and ACM support to non-FIPS endpoints; current FIPS status for Secrets Manager [UNVERIFIED]; the Secrets Manager PQ TLS page (re-fetched 2026-12-05) says all Regions except China Regions but does not state FIPS endpoint scope.
- Rotation Lambda to database links depend on the DB engine and runtime; AWS publishes no PQ statement for them [UNVERIFIED].
- PowerShell, Swift, and SAP SDKs have no planned PQ TLS. Run those workloads through a PQ-capable client or proxy.
- ACM does not issue ML-DSA public certificates [UNVERIFIED]; AWS Private CA ML-DSA issuance is covered in the `pki` skill.
- AWS's current list of PQ-ready services is the "AWS Post-Quantum Confidentiality Readiness" page.

## Sources

- https://docs.aws.amazon.com/kms/latest/developerguide/pqtls.html (fetched 2026-12-04)
- https://docs.aws.amazon.com/kms/latest/developerguide/mldsa.html and https://docs.aws.amazon.com/kms/latest/developerguide/pqkeys.html (fetched 2026-12-04)
- https://docs.aws.amazon.com/secretsmanager/latest/userguide/pqtls.html (fetched 2026-12-04)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04)
- https://aws.amazon.com/about-aws/whats-new/2026/04/aws-secrets-manager-post-quantum-tls/ (fetched 2026-12-04)
- https://aws.amazon.com/blogs/security/protecting-your-secrets-from-tomorrows-quantum-risks/ (fetched 2026-12-04)
- https://aws.amazon.com/blogs/security/ml-kem-post-quantum-tls-now-supported-in-aws-kms-acm-and-secrets-manager (fetched 2026-12-04)
- https://aws.amazon.com/about-aws/whats-new/2025/06/aws-kms-post-quantum-ml-dsa-digital-signatures (fetched 2026-12-04)
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/ (AWS's current PQ-ready service list; referenced, not fetched)
- https://github.com/boto/botocore/blob/develop/botocore/data/kms/2014-11-01/service-2.json (KMS API enums: KeySpec, SigningAlgorithmSpec, MessageType; fetched 2026-12-04)
- https://csrc.nist.gov/pubs/fips/203/final, https://csrc.nist.gov/pubs/fips/204/final (standards)
- https://go.dev/doc/godebug (Go 1.24 X25519MLKEM768 default; fetched 2026-12-04)

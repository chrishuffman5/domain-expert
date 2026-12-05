# AWS Platform: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

> Research note: this file reuses AWS facts verified on 2026-12-04 by other skills in this marketplace (`aws-secrets`, `aws-lb`, `aws-waf`, container skills). Re-checked 2026-12-05 against the AWS PQ readiness page, KMS PQ key docs, the AWS migration-plan post and the Private CA announcement; remaining [UNVERIFIED] markers had no vendor source. Service-level detail lives in the `aws-secrets` (KMS/Secrets Manager/ACM) and `aws-lb` (ALB/NLB/CloudFront) skills; this file is the platform map.

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| Client/SDK/CLI to AWS service API endpoints (KMS, Secrets Manager, ACM, S3, STS, ECR, ...) | TLS key exchange | Harvest-now-decrypt-later (HNDL): data keys, secrets, object payloads | Urgent |
| Internet clients to ALB/NLB listeners and CloudFront | TLS key exchange | HNDL | Urgent |
| ALB/NLB/CloudFront to your targets/origins | TLS key exchange | HNDL across VPCs/internet | High |
| Site-to-Site VPN, Client VPN, Direct Connect MACsec | IKE / TLS / MKA | HNDL if classical (S2S VPN: opt-in ML-KEM on IKEv2; Client VPN and MACsec PQ not stated [UNVERIFIED]) | High |
| SSH to EC2 (OpenSSH, EC2 Instance Connect), Transfer Family SFTP | SSH KEX | HNDL | High (decided by guest OpenSSH / Transfer policy) |
| KMS asymmetric keys (RSA `ENCRYPT_DECRYPT`, ECC `KEY_AGREEMENT`) | RSA-OAEP / ECDH | HNDL on stored ciphertext | High |
| KMS symmetric keys, SSE-S3/SSE-KMS, EBS/RDS encryption | AES-256-GCM | Not quantum-vulnerable | None |
| KMS/CloudHSM signing keys, ACM and AWS Private CA certificates, IAM Roles Anywhere trust anchors | RSA/ECDSA signatures | Forgery later; long-lived roots and code signing matter | Medium |
| SigV4 request signing | HMAC-SHA256 (symmetric) | Not Shor-exposed | None |

## Vendor PQC status

**Service endpoints (hybrid ML-KEM TLS)**
- KMS: hybrid PQ TLS (ECDH + ML-KEM) in all Regions where it is available, on all endpoints including FIPS 140-3 endpoints; CloudTrail records the negotiated group in `tlsDetails.keyExchange` (e.g. `X25519MLKEM768`). [KMS pqtls docs]
- KMS, ACM, Secrets Manager: ML-KEM hybrid key agreement on non-FIPS endpoints in all `aws` partition Regions (Security Blog, 2025-04-07). Pre-standard CRYSTALS-Kyber is removed from AWS endpoints in 2026; Kyber-only clients fall back to classical. [AWS Security Blog]
- ECR control-plane endpoints support hybrid PQ key exchange; AWS keeps the current list on its "post-quantum readiness: confidentiality" page. [AWS PQ readiness page]
- S3: regional S3, S3 Tables and S3 Express One Zone endpoints support ML-KEM key exchange since 2025-11-19; S3 Vectors and PrivateLink interface endpoints for S3 since 2026-11-17. No server-side configuration: the client must offer it. [S3 What's New]
- The readiness page also lists hybrid PQ on STS, IAM, IAM Identity Center, IAM Roles Anywhere, Private CA, Payment Cryptography, Network Firewall, DynamoDB (non-FIPS endpoints only; DAX/FIPS coming soon), CloudHSM (control plane only) and many control-plane endpoints; Cognito custom domains and Transfer Family SFTP are opt-in policies; API Gateway REST is listed "coming soon". Check the page per service; do not assume data-plane coverage. [AWS PQ readiness page, fetched 2026-12-05]

**Load balancing and edge**
- ALB/NLB: listener policies `ELBSecurityPolicy-TLS13-*-PQ-2025-09` (plus `-FIPS-PQ-2025-09` variants) add hybrid ML-KEM on TLS 1.3. Console-created listeners default to `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`; CLI/CloudFormation/CDK default to classical `ELBSecurityPolicy-2016-08`. ALB has CNSA 2.0 interop policies offering `MLKEM1024`. [ELB docs, via `aws-lb` skill]
- CloudFront: viewer TLS 1.3 supports `X25519MLKEM768` and `SecP256r1MLKEM768`; policy `TLSv1.3_2025` enables it. CloudFront-to-origin PQ is not documented. [CloudFront docs]

**KMS PQ keys**
- ML-DSA signing keys: `ML_DSA_44`, `ML_DSA_65`, `ML_DSA_87`, algorithm `ML_DSA_SHAKE_256`, message types `RAW` (up to 4 KB) or `EXTERNAL_MU` (announced June 2025). [KMS docs]
- ML-KEM keys: `ML_KEM_512`, `ML_KEM_768`, `ML_KEM_1024` with `KeyUsage` `ENCAPSULATE_DECAPSULATE`. Not in China Regions. [KMS docs]

**Clients (SDKs, CLI)** — PQ is only negotiated when the client offers it. Go SDK (Go 1.24+), Rust SDK (clients after 2025-08-29), Node SDK (Node 22.20+/24.9+), Java SDK v2 CRT client 2.35.11+, Kotlin SDK on Linux 1.5.78+, and AWS CLI v2 on Linux at the versions listed in the SDK reference guide prefer hybrid PQ by default; Python/PHP/Ruby depend on the linked OpenSSL (3.5+). [SDK and Tools Reference Guide]

**Roadmap** — AWS's PQC migration plan (Security Blog, 2024-12-05) runs four workstreams: inventory, hybrid ML-KEM on public endpoints, ML-DSA for long-lived roots of trust (KMS first), then certificates for session authentication once CA/Browser Forum standards allow. AWS states data at rest uses 256-bit symmetric crypto and does not plan to re-encrypt it. [AWS migration plan] AWS Private CA issues ML-DSA CAs, certificates, CRLs and OCSP (2025-11-10; parameter sets not stated in the announcement). [Private CA What's New] IAM Roles Anywhere accepts PQ certificates (What's New 2026-03, located via search, not fetched). Site-to-Site VPN offers opt-in ML-KEM on IKEv2 (methods 35/36/37) since 2026-11-19 [VPN data-protection docs]; Client VPN PQ [UNVERIFIED].

## Configuration

```bash
# 1. Put internet listeners on a PQ policy, and set it explicitly in IaC (IaC default is classical)
aws elbv2 modify-listener --listener-arn "$LISTENER_ARN" \
  --ssl-policy ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09

# 2. CloudFront: viewer security policy TLSv1.3_2025 (or newer) on custom-certificate distributions
aws cloudfront get-distribution-config --id "$DIST_ID" \
  --query 'DistributionConfig.ViewerCertificate.MinimumProtocolVersion'

# 3. New long-lived signing keys in KMS
aws kms create-key --key-spec ML_DSA_65 --key-usage SIGN_VERIFY --description "release signing (PQ)"

# 4. PQ key encapsulation where an asymmetric confidentiality pattern is required
aws kms create-key --key-spec ML_KEM_768 --key-usage ENCAPSULATE_DECAPSULATE
```

```hcl
resource "aws_lb_listener" "https" {
  ssl_policy = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"  # always explicit
  # ...
}
```

Inherited TLS stacks to keep current: Go 1.24+ (with the main module's go.mod `go` line >= 1.24), OpenSSL 3.5+ (Amazon Linux/Debian 13/RHEL 10.1+ hosts), AWS-LC / s2n-tls, the AWS CRT client on the JDK (JDK-native hybrid TLS is pending JEP 527, a Candidate with no target release as of 2026-12), .NET 10 on Windows 11 / OpenSSL 3.5 on Linux. Never pin client group lists (Go `CurvePreferences`, OpenSSL `Groups`) without `X25519MLKEM768`.

## Verification

```bash
# Which callers still negotiate classical key exchange with KMS/Secrets Manager? (CloudTrail Lake / Athena)
#   SELECT tlsDetails.keyExchange, userAgent, count(*) FROM <cloudtrail> 
#   WHERE eventSource IN ('kms.amazonaws.com','secretsmanager.amazonaws.com') GROUP BY 1,2
aws cloudtrail lookup-events --lookup-attributes AttributeKey=EventSource,AttributeValue=kms.amazonaws.com \
  --max-results 20 --query 'Events[].CloudTrailEvent' --output text | grep -o '"keyExchange":"[^"]*"' | sort | uniq -c

# Listener policies that are not PQ
aws elbv2 describe-listeners --load-balancer-arn "$LB_ARN" --query 'Listeners[].[Port,SslPolicy]' --output text | grep -v PQ

# Probe an endpoint (OpenSSL 3.5+ client)
openssl s_client -connect kms.us-east-1.amazonaws.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i 'group'

# KMS asymmetric keys that encrypt or agree keys (HNDL candidates)
for k in $(aws kms list-keys --query 'Keys[].KeyId' --output text); do
  aws kms describe-key --key-id "$k" --query 'KeyMetadata.[KeyId,KeySpec,KeyUsage]' --output text; done \
  | grep -E 'ENCRYPT_DECRYPT|KEY_AGREEMENT' | grep -v SYMMETRIC_DEFAULT
```

## Interim hardening

- Always use symmetric KMS keys (AES-256-GCM) for data protection; retire RSA `ENCRYPT_DECRYPT` and ECDH `KEY_AGREEMENT` usage for long-lived data.
- Keep sensitive service traffic on VPC interface endpoints/PrivateLink to shrink capture opportunity (does not change the crypto).
- Front classical-only services (API Gateway, legacy origins) with CloudFront or a PQ-policy ALB where the architecture allows it.
- Use an AWS Config rule or policy-as-code check that every ELB listener policy contains `PQ`, and that IaC sets `ssl_policy` explicitly.
- Keep certificate lifetimes short (ACM auto-renew) and inventory Private CA roots, Roles Anywhere trust anchors and code-signing keys for an ML-DSA migration.
- For SSH, build AMIs on Amazon Linux/RHEL 10.1+/Debian 13/Ubuntu 26.04-class images whose OpenSSH defaults to `mlkem768x25519-sha256`; prefer Session Manager over open port 22.

## Gaps and roadmap

- Client VPN PQ status not on the readiness page [UNVERIFIED]. API Gateway REST hybrid policies "coming soon"; AppSync listed for control plane only. The readiness page still showed Site-to-Site VPN as "coming soon" on 2026-12-05 while the VPN docs describe the opt-in: test before relying on it.
- No PQ (ML-DSA) certificates from ACM public CA: CA/Browser Forum does not yet allow PQC TLS certificates. AWS Private CA ML-DSA is for private PKI only.
- CloudFront-to-origin and ELB-to-target PQ depend on target stacks; CloudFront origin side is not documented.
- Python/Ruby/PHP SDK PQ depends on the platform OpenSSL; Windows clients need SChannel hybrid groups enabled (off by default).

## Sources

- https://docs.aws.amazon.com/kms/latest/developerguide/pqtls.html (fetched 2026-12-04, wave-1 research)
- https://docs.aws.amazon.com/kms/latest/developerguide/mldsa.html and https://docs.aws.amazon.com/kms/latest/developerguide/pqkeys.html (fetched 2026-12-04, wave-1 research)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04, wave-1 research)
- https://aws.amazon.com/blogs/security/ml-kem-post-quantum-tls-now-supported-in-aws-kms-acm-and-secrets-manager (fetched 2026-12-04, wave-1 research)
- https://aws.amazon.com/about-aws/whats-new/2025/06/aws-kms-post-quantum-ml-dsa-digital-signatures (fetched 2026-12-04, wave-1 research)
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/ (fetched 2026-12-05)
- https://aws.amazon.com/blogs/security/aws-post-quantum-cryptography-migration-plan/ (fetched 2026-12-05)
- https://aws.amazon.com/about-aws/whats-new/2025/11/aws-private-ca-post-quantum-digital-certificates/ (fetched 2026-12-05)
- https://aws.amazon.com/about-aws/whats-new/2026/03/iam-roles-anywhere-post-quantum-digital-certificates/ (located via search 2026-12-05, not fetched)
- https://docs.aws.amazon.com/vpn/latest/s2svpn/data-protection.html (verified in an earlier 2026-12-05 round)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html (fetched 2026-12-04, wave-1 research)
- https://aws.amazon.com/about-aws/whats-new/2025/11/network-load-balancers-post-quantum-key-exchange-tls (fetched 2026-12-04, wave-1 research)
- https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/secure-connections-supported-viewer-protocols-ciphers.html (fetched 2026-12-04, wave-1 research)
- https://aws.amazon.com/about-aws/whats-new/2025/11/s3-post-quantum-tls-key-exchange-endpoints/ (fetched 2026-12-05)
- https://aws.amazon.com/about-aws/whats-new/2026/11/amazon-s3-post-quantum-tls-key-exchange-support/ (fetched 2026-12-05)
- https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (NIST standards; not re-fetched)

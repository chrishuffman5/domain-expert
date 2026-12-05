# AWS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the account, Region and service versions in use. Service depth: `aws-secrets` (KMS/Secrets Manager/ACM) and `aws-lb` (ALB/NLB/CloudFront) skills.

Read this for: platform-wide at-rest defaults, KMS key types (including ML-DSA/ML-KEM), CloudHSM, transport defaults on API endpoints and load balancers, VPN/Direct Connect encryption, client runtime requirements for PQ.

## Storage encryption

- **Symmetric AES-256 is the platform baseline.** AWS states data at rest is encrypted with 256-bit symmetric cryptography and that it does not plan to re-encrypt existing data for quantum reasons. Always keep customer data on symmetric keys.
- **Defaults differ per service.** S3 applies SSE-S3 default encryption to new objects; EBS encryption is an account/Region setting (encryption-by-default) you must turn on; RDS, DynamoDB and others have their own defaults. Never assume one switch covers the estate: check each service's encryption page (see `references/storage.md` and `references/security.md`).
- **Instance store** (NVMe and HDD) is always XTS-AES-256 encrypted on instance hardware with per-volume keys destroyed at stop/terminate; you cannot disable it or bring a key. Graviton2+, recent Intel (TME) and AMD (SME) instances encrypt memory always-on.
- **Key hierarchy:** service data keys wrapped by AWS KMS keys. Options: AWS owned keys, AWS managed keys (`aws/<service>`), customer managed keys (rotation, key policy, grants), imported key material (BYOK). CloudHSM-backed and external (HYOK) custom key stores exist but were not re-checked in this pass [UNVERIFIED].
- **KMS key specs:** `SYMMETRIC_DEFAULT` (AES-256-GCM, recommended for data), HMAC, RSA, ECC, and post-quantum `ML_DSA_44/65/87` (signing, `RAW` up to 4 KB or `EXTERNAL_MU`) and `ML_KEM_512/768/1024` (`ENCAPSULATE_DECAPSULATE`; not in China Regions). PQ keys live in KMS's FIPS 140-3 Level 3 HSMs; custom key store support for PQ keys is not stated.
- **AWS Private CA** issues ML-DSA CAs and certificates for private PKI (2025-11). ACM public certificates remain RSA/ECDSA.

## Transport encryption

- **AWS network:** all traffic between AZs is encrypted; inter-Region traffic on the AWS backbone is encrypted at the physical layer, and cross-Region VPC/TGW peering is additionally bulk-encrypted. Nitro instance-to-instance traffic is AEAD-encrypted (256-bit) automatically only when both instance types support it, same Region, same/peered VPC, and no load balancer or TGW in the path. Always use TLS in the application anyway: customer client traffic is your responsibility.
- **Public API endpoints:** TLS 1.2+; hybrid `X25519MLKEM768` offered with no server setting on KMS, ACM, Secrets Manager, S3 (all bucket types), STS, IAM, Private CA, ECR and many control planes; DynamoDB non-FIPS only. The client must offer it.
- **Load balancers/edge:** ALB/NLB PQ listener policies `ELBSecurityPolicy-TLS13-*-PQ-2025-09` are console default but **opt-in for CLI/CloudFormation/CDK/Terraform** (default `ELBSecurityPolicy-2016-08`, classical). CloudFront viewer side prefers hybrid PQ by default; origin side "coming soon". API Gateway REST hybrid policies "coming soon".
- **Private connectivity:** Site-to-Site VPN is IPsec; hybrid ML-KEM in IKEv2 is opt-in (since 2026-11-19). Direct Connect is unencrypted by default: add MACsec (10/100 Gbps dedicated connections) or run VPN over it (see `references/networking.md`); MACsec PQ is not stated. Client VPN PQ not stated.
- **Session Manager/Run Command** use TLS 1.2 with SigV4; SSH KEX depends on the guest OpenSSH (OpenSSH 10 defaults to `mlkem768x25519-sha256`).

## Post-quantum status

- Endpoints and CloudFront viewers: hybrid ML-KEM available now; ALB/NLB and VPN need explicit opt-in; API Gateway and CloudFront origins pending.
- KMS: ML-DSA signing and ML-KEM keys GA; symmetric AES-256 needs no migration.
- Client runtimes decide: Go 1.24+ with go.mod `go` >= 1.24, OpenSSL 3.5+ (Python/Ruby/PHP SDKs, CLI on Linux), Node 22.20+/24.9+, Java SDK v2 CRT client 2.35.11+ (JDK-native hybrid TLS pending JEP 527, Candidate, unscheduled), Rust SDK after 2025-08-29. Windows SChannel hybrid groups are off by default (see the os plugin's `windows-server` skill).
- Full inventory, CLI/IaC and CloudTrail checks: `references/pqc-security.md`.

## Actions

1. Pin a `-PQ-` ELB policy explicitly in every IaC listener; audit with `describe-listeners | grep -v PQ`.
2. Upgrade SDK runtimes (list above) and confirm with CloudTrail `tlsDetails.keyExchange`.
3. Turn on EBS encryption-by-default per Region and keep data on symmetric KMS keys; retire RSA `ENCRYPT_DECRYPT`/ECDH `KEY_AGREEMENT` for long-lived data.
4. Enable the Site-to-Site VPN ML-KEM option on IKEv2 tunnels; add MACsec or VPN on Direct Connect.
5. Create new long-lived signing roots as `ML_DSA_65/87` KMS keys or ML-DSA Private CA hierarchies.

## Verification gaps

- PQ key support in CloudHSM/custom key stores, Client VPN and Direct Connect MACsec PQ: not stated as of 2026-12-05.
- Private CA ML-DSA parameter sets not stated in the announcement; Roles Anywhere PQ certificates seen only in search results.
- The readiness page lists Site-to-Site VPN as "coming soon" while VPN docs describe the opt-in: test before relying on it.

## Sources

- https://docs.aws.amazon.com/kms/latest/developerguide/pqkeys.html (fetched 2026-12-05)
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/ (fetched 2026-12-05)
- https://aws.amazon.com/blogs/security/aws-post-quantum-cryptography-migration-plan/ (fetched 2026-12-05)
- https://aws.amazon.com/about-aws/whats-new/2025/11/aws-private-ca-post-quantum-digital-certificates/ (fetched 2026-12-05)
- https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/data-protection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/vpn/latest/s2svpn/data-protection.html (verified 2026-12-05, earlier round)
- https://aws.amazon.com/about-aws/whats-new/2025/11/s3-post-quantum-tls-key-exchange-endpoints/ (fetched 2026-12-05, earlier round)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html (fetched 2026-12-04)
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/default-encryption-faq.html (cited by SKILL.md; not re-fetched)
- https://docs.aws.amazon.com/ebs/latest/userguide/encryption-by-default.html (cited by SKILL.md; not re-fetched)

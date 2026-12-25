---
name: aws-s3
description: "Amazon S3 cloud object storage service administration and design: storage classes, lifecycle policies, replication (CRR/SRR/RTC), versioning, Object Lock, encryption, access points, S3 Express One Zone, S3 Tables, Transfer Acceleration, and cost optimization. Use for \"S3\", \"AWS S3\", \"S3 bucket\", \"S3 lifecycle\", \"S3 Glacier\", \"S3 replication\", \"CRR\", \"SRR\", \"S3 Express\", \"S3 storage class\", \"S3 versioning\", \"Object Lock\", \"S3 Transfer Acceleration\", \"S3 access point\", \"MRAP\", \"S3 Select\", \"S3 Tables\", \"S3 Intelligent-Tiering\", \"S3 Storage Lens\", \"S3 Batch Operations\". Do NOT use for general AWS account/VPC/multi-service architecture — that's the `cloud-platforms` plugin."
license: MIT
---

# AWS S3

This skill covers Amazon S3 cloud object storage, including:

- Storage classes (Standard, Express One Zone, IA, One Zone-IA, Intelligent-Tiering, Glacier variants, Deep Archive)
- Lifecycle policies, transition waterfall, and noncurrent version management
- Replication (CRR, SRR, S3 RTC, Batch Replication, bi-directional)
- Versioning, Object Lock (WORM), MFA Delete, and legal hold
- Encryption (SSE-S3, SSE-KMS, DSSE-KMS, SSE-C) and key management
- Access Points, Multi-Region Access Points (MRAP), and VPC endpoints
- S3 Express One Zone (directory buckets) for low-latency workloads
- S3 Tables (Apache Iceberg), S3 Vectors, S3 Metadata, S3 Files
- S3 Select and S3 Object Lambda (existing customers only)
- S3 Batch Operations, S3 Inventory, S3 Storage Lens
- Event notifications (SQS, SNS, Lambda, EventBridge)
- Performance patterns: prefix design, multipart upload, byte-range fetch, Transfer Acceleration
- Security: Block Public Access, IAM policies, bucket policies, Macie, GuardDuty

For cross-platform storage comparisons, see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for access denied, slow transfers, replication lag, cost analysis, CloudWatch metrics
   - **Architecture / design** -- Load `references/architecture.md` for storage classes, versioning, lifecycle, replication, access points, Express One Zone
   - **Best practices** -- Load `references/best-practices.md` for security hardening, lifecycle design, cost optimization, performance patterns, encryption strategy

2. **Load context** -- Read the relevant reference file.

3. **Analyze** -- Consider storage class fit, access patterns, cost model, security requirements, compliance needs.

4. **Recommend** -- Provide actionable guidance with AWS CLI commands, IAM policies, and lifecycle configurations.

## Core Concepts

### Bucket / Object Model

- **Bucket**: Top-level container, globally unique name, exists in a single region
- **Object**: Data + metadata + key + version ID, up to 50 TB. No filesystem hierarchy -- `/` in keys simulates folders
- **Durability**: 99.999999999% (11 nines) across minimum 3 AZs (Standard)

### Storage Classes

| Class | Retrieval | Min Storage | Best For |
|---|---|---|---|
| Standard | Milliseconds | None | Frequently accessed |
| Express One Zone | Single-digit ms | None | ML/AI, HPC (directory buckets) |
| Intelligent-Tiering | Varies | None | Unknown access patterns |
| Standard-IA | Milliseconds | 30 days | Infrequent, long-lived |
| One Zone-IA | Milliseconds | 30 days | Recreatable infrequent data |
| Glacier Instant | Milliseconds | 90 days | Quarterly archives |
| Glacier Flexible | Minutes-hours | 90 days | Annual archives |
| Glacier Deep Archive | 12-48 hours | 180 days | Regulatory, 7-10+ years |

### Lifecycle Transition Waterfall

```
Standard -> Standard-IA -> Intelligent-Tiering -> One Zone-IA
  -> Glacier Instant -> Glacier Flexible -> Glacier Deep Archive
```

Transitions are one-way within a lifecycle rule. Objects under 128 KB do not transition by default (override with an object size filter).

### Replication

| Type | Scope | Use Case |
|---|---|---|
| CRR | Cross-region | Geographic redundancy, compliance |
| SRR | Same-region | Log aggregation, env separation |
| S3 RTC | Either | SLA-backed 15-minute replication |
| Batch | Existing objects | Backfill, retry failures |
| Bi-directional | MRAP | Active-active multi-region |

### Key Security Features

- **Block Public Access** at account and bucket level
- **Object Ownership = Bucket Owner Enforced** (disables ACLs)
- **SSE-S3** default encryption (SSE-C disabled by default since April 2026)
- **VPC Gateway Endpoints** for private S3 access (free)
- **GuardDuty S3 Protection** and **Amazon Macie** for threat/data discovery

## Feature Status (as of 2026-12)

- **Closed to new customers:** S3 Select, S3 Object Lambda (since 2025-11-07). Never design new workloads on them; use Athena or client-side filtering instead of Select.
- **Max object size:** 50 TB (since 2025-12). Upload with multipart; a single GET is limited to 5 TB, so download larger objects with concurrent ranged GETs.
- **S3 Files** (2026-04): NFS 4.1+ file system over a general purpose bucket for EC2, containers and Lambda.
- **S3 Vectors** (GA 2025-12): vector buckets and indexes, up to 2 billion vectors per index.
- **Account regional namespaces** (2026-03): `--bucket-namespace account-regional`, names end `-<account-id>-<region>-an`.
- **ABAC for general purpose buckets** (2025-11): opt in per bucket with `put-bucket-abac`; tag with `TagResource`, since `PutBucketTagging` is then blocked.
- **Default storage class** (2026-11): a bucket can default new objects to Intelligent-Tiering (`put-bucket-default-storage-class`).
- **Conditional writes:** `If-None-Match: *` or `If-Match: <ETag>` on PutObject, CompleteMultipartUpload and CopyObject.
- **Checksums:** S3 applies CRC64NVME when an upload supplies none.

## Official Vendor Sources
Cite and fetch only these domains for Amazon S3; anything else needs owner vetting.
- Vendor: Amazon Web Services
- Domains: `docs.aws.amazon.com`, `aws.amazon.com`
- Key pages: https://docs.aws.amazon.com/AmazonS3/latest/userguide/serv-side-encryption.html, https://docs.aws.amazon.com/AmazonS3/latest/userguide/security-best-practices.html, https://aws.amazon.com/about-aws/whats-new/2026/11/amazon-s3-post-quantum-tls-key-exchange-support/, https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, AWS SDKs and the CLI offer hybrid `X25519MLKEM768` from documented minimum versions (CLI 2.34.54 on Linux, Go 1.24, Node 22.20, Java CRT 2.35.11). Regional S3, S3 Tables, and S3 Express One Zone endpoints have accepted ML-KEM key exchange since 2025-11, and S3 Vectors and PrivateLink endpoints since 2026-11, with no server-side setting. The client decides. At-rest SSE-S3/SSE-KMS (AES-256) is already quantum-resistant.

- Always confirm the negotiated group from your actual client (`openssl s_client -groups X25519MLKEM768`, SDK debug logs). Never assume S3 traffic is PQ-protected: an old client still negotiates classical ECDHE, which is harvest-now-decrypt-later exposed.
- Never use SSE-C for long-lived secrets. The data key travels in a header that only TLS protects. Use SSE-KMS.
- Always upgrade CLI/SDK runtimes (OpenSSL 3.5+, Go 1.24+), since they decide whether PQ is negotiated. Enforce `aws:SecureTransport`, and use `s3:TlsVersion` 1.3 once all clients support it.
- Front public download paths with CloudFront, which offers hybrid PQ TLS to viewers.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, the SDK minimum-version table, bucket-policy guardrails, and verification steps.

## Reference Files

- `references/architecture.md` -- Storage classes, versioning, lifecycle, replication, event notifications, access points, Express One Zone, S3 Select, Object Lambda, Object Lock, S3 Files, S3 Vectors
- `references/best-practices.md` -- Security hardening (10-point checklist), lifecycle design, cost optimization, performance patterns, encryption strategy, monitoring
- `references/diagnostics.md` -- Access denied troubleshooting, slow transfer diagnosis, replication lag, cost analysis, CloudWatch metrics, Storage Lens, diagnostic toolkit
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status summary, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening

## Diagnostic Scripts

Ready-made AWS CLI v2 audit scripts (read-only IAM) in `scripts/`, numbered by investigation order.

- `scripts/01-bucket-governance-audit.sh` -- Region, versioning, encryption, public-access-block per bucket
- `scripts/02-lifecycle-versioning-audit.sh` -- Versioned buckets without noncurrent expiration (cost bombs)
- `scripts/03-bucket-size-metrics.sh` -- Size/object counts from CloudWatch without listing objects

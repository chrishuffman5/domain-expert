---
name: minio
description: "MinIO high-performance S3-compatible object storage: erasure coding, mc client, KES encryption, site replication, ILM, IAM, Kubernetes Operator, and AIStor. Use for \"MinIO\", \"minio\", \"mc client\", \"mc admin\", \"MinIO erasure\", \"MinIO operator\", \"KES\", \"MinIO bucket\", \"MinIO replication\", \"MinIO healing\", \"S3-compatible\", \"AIStor\", \"MinIO console\". Do NOT use for AWS S3, Azure Blob, or GCS specifics — use the `aws-s3`, `azure-blob`, or `gcs` skill instead."
license: MIT
---

# MinIO

This skill covers MinIO S3-compatible object storage, including:

- Erasure coding (Reed-Solomon), drive quorums, and inline bitrot protection
- Server pool architecture, erasure set sizing, and horizontal scaling
- mc client for S3 operations and mc admin for cluster management
- KES key encryption service and SSE-S3/SSE-KMS/SSE-C modes
- Site replication (active-active multi-site), bucket replication, and batch operations
- ILM lifecycle policies, tiering, and object expiration
- IAM (built-in users, LDAP, OIDC, STS) and AWS-compatible policy engine
- MinIO Operator for Kubernetes with Tenant CRD management
- Performance tuning for NVMe, AVX-512, and high-throughput workloads
- Licensing landscape (AGPLv3 archived community vs AIStor commercial)

For cross-platform storage comparisons, see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for drive failures, healing, performance benchmarks, replication lag, and common issues
   - **Architecture / design** -- Load `references/architecture.md` for erasure coding, storage hierarchy, request pipeline, KES, site replication, and Operator
   - **Best practices** -- Load `references/best-practices.md` for hardware sizing, EC selection, bucket design, security hardening, K8s deployment, and backup strategy

2. **Assess edition** -- Determine if the user runs archived community edition or AIStor. Key differences: community (AGPLv3, unmaintained, repository archived 2026-04, no patches) vs AIStor Free / Enterprise Lite / Enterprise (active, proprietary).

3. **Load context** -- Read the relevant reference file.

4. **Analyze** -- Consider erasure set size, drive count, quorum rules, network topology.

5. **Recommend** -- Provide actionable guidance with mc commands and configuration examples.

## Core Architecture

### Storage Hierarchy

```
Server Pools
  └── Erasure Sets (2-16 drives; AIStor up to 32 from RELEASE.2026-02-02T23-40-11Z)
        └── Physical Drives (NVMe recommended)
```

- Each pool manages its own erasure sets independently
- Pool expansion is the only supported horizontal scale-out path
- Object placement: `hash(object_key) -> erasure set index`

### Erasure Coding

For each write: object split into K data shards + M parity shards, written in parallel. Maximum M = N/2 (N = drives per erasure set). The default M is not N/2:

| Drives per set | 1 | 2-3 | 4-5 | 6-7 | 8-16 |
|---|---|---|---|---|---|
| Default parity | EC:0 | EC:1 | EC:2 | EC:3 | EC:4 |

| Operation | Minimum Drives Required |
|-----------|------------------------|
| Read | K |
| Write | K, or K + 1 when K = M |

AVX-512 SIMD acceleration for near wire-speed erasure coding. Inline bitrot protection via HighwayHash-256 on every shard.

### Request Pipeline

```
Client HTTP/S -> TLS -> Auth (IAM) -> S3 API Handler -> ObjectLayer
  -> ErasurePoolsObjects -> ErasureObjects -> Physical Drives
```

## Key Capabilities

| Feature | Detail |
|---|---|
| S3 API compatibility | Near-complete AWS S3 API coverage |
| Object versioning | UUID version IDs, delete markers, noncurrent version management |
| Object locking (WORM) | COMPLIANCE and GOVERNANCE modes |
| Server-side encryption | SSE-S3, SSE-KMS (MinIO KMS on AIStor, or KES), SSE-C |
| Site replication | Active-active multi-site, IAM + data + metadata sync |
| ILM / Lifecycle | Expiration, tiering/transition to warm/cold targets |
| Batch operations | Server-side replicate, expire, keyrotate via YAML jobs |
| Bucket notifications | Kafka, AMQP, NATS, PostgreSQL, Redis, Webhook, and more |
| Kubernetes Operator | Community: Tenant CRD (archived). AIStor: ObjectStore CRD, Helm |

## Licensing and Release Status (as of 2026-12)

| Edition | Scope | License |
|---|---|---|
| Community (OSS) | Unmaintained, archived, source-only | AGPLv3 |
| AIStor Free | Single node only, community support | Proprietary, free license key |
| AIStor Enterprise Lite | Multi-node, under 400 TiB usable | Commercial, quote |
| AIStor Enterprise | Multi-node, no capacity cap, 24/7 support | Commercial, quote |

No list prices are published (https://www.min.io/pricing). Never quote a figure.

| Community repository | State |
|---|---|
| `minio/minio` | Archived 2026-04-25. Last tag `RELEASE.2025-10-15T17-29-55Z` |
| `minio/mc` | Archived 2026-07-14 |
| `minio/operator` | Archived 2026-03-20. Last release v7.1.1 |
| `minio/kes` | Deprecated (2025). Maintained KES ships under the enterprise license |

- No new community binaries are published; build from source. Old binaries and images get no fixes.
- **Security:** the final community code has unfixed vulnerabilities, fixed only in AIStor: unauthenticated object writes (CVE-2026-40344, CVE-2026-41145), SSE metadata injection (CVE-2026-34204), OIDC JWT algorithm confusion (CVE-2026-33322), S3 Select DoS (CVE-2026-39414), ReadMultiple path traversal (CVE-2026-42600). Recommend migrating. AIStor `RELEASE.2026-04-14T21-32-45Z` or later covers these; check https://github.com/minio/minio/security/advisories for newer ones.
- From `RELEASE.2025-05-24T17-08-30Z` the community embedded Console is an object browser (deprecated; LDAP/OIDC console login removed). Administer with `mc admin`.
- AIStor releases use `RELEASE.YYYY-MM-DDTHH-MM-SSZ`; check https://dl.min.io/aistor/minio/release/notes/ for the latest.

## Official Vendor Sources
Cite and fetch only these domains for MinIO / AIStor; anything else needs owner vetting.
- Vendor: MinIO, Inc.
- Domains: `docs.min.io`, `min.io`, `dl.min.io`, `helm.min.io`, `github.com/minio`, `raw.githubusercontent.com/minio`
- Community docs are no longer hosted (since 2025-10; build from https://github.com/minio/docs). `docs.min.io/community/...` URLs redirect to AIStor docs.
- Key pages: https://docs.min.io/community/minio-object-store/operations/server-side-encryption.html, https://docs.min.io/community/minio-object-store/operations/network-encryption.html, https://github.com/minio/minio/blob/master/internal/crypto/crypto.go
- Inherited runtime: Go (`go.dev`).

## Post-Quantum Cryptography (PQC)

As of 2026-12, MinIO inherits PQ from Go `crypto/tls`. MinIO pins `CurvePreferences` in source. From `RELEASE.2025-07-23T15-54-02Z` the list starts with hybrid `X25519MLKEM768`. Earlier releases pin a classical-only list. No MinIO or AIStor PQC documentation exists. At-rest SSE (AES-256-GCM via KES) is already quantum-resistant.

- Always verify the S3 API, KES, and replication targets with `openssl s_client -groups X25519MLKEM768`. Any release before 2025-07-23 is classical.
- Never set `GODEBUG=tlsmlkem=0`. Never leave internode or site-replication traffic unencrypted.
- Use SSE-KMS through KES, not SSE-C, so data keys never travel in requests.
- If the binary is classical, terminate TLS on a PQ-capable proxy (OpenSSL 3.5+, Go 1.24+, AWS-LC).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification steps, and interim hardening.

## Reference Files

- `references/architecture.md` -- Erasure coding, storage hierarchy, request pipeline, KES, site replication, Operator, notifications, ILM, IAM
- `references/best-practices.md` -- Hardware sizing, EC selection, bucket design, security hardening, K8s deployment, performance tuning, backup strategy
- `references/diagnostics.md` -- mc admin commands, health checks, drive failures, healing, performance benchmarks, network diagnostics, common issues
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening

---
name: gcs
description: "Google Cloud Storage service administration and design: storage classes (Rapid, Standard, Nearline, Coldline, Archive), Autoclass, Hierarchical Namespace, lifecycle management, signed URLs, IAM, Pub/Sub notifications, Storage Transfer Service, and cost optimization. Use for \"GCS\", \"Google Cloud Storage\", \"gcloud storage\", \"gsutil\", \"Autoclass\", \"Nearline\", \"Coldline\", \"Archive storage\", \"Rapid storage\", \"signed URL\", \"GCS lifecycle\", \"GCS bucket\", \"HNS bucket\", \"Storage Transfer Service\", \"GCS HMAC\", \"Turbo Replication\". Do NOT use for general GCP project/VPC/multi-service architecture — that's the `cloud-platforms` plugin."
license: MIT
---

# Google Cloud Storage

This skill covers Google Cloud Storage, including:

- Storage classes (Rapid, Standard, Nearline, Coldline, Archive) and Autoclass automatic tiering
- Bucket locations (regional, dual-region with Turbo Replication, multi-region)
- Hierarchical Namespace (HNS) for atomic directory operations and higher QPS
- Lifecycle management rules (SetStorageClass, Delete, AbortIncompleteMultipartUpload)
- Object versioning, soft delete, retention policies, and object holds
- IAM (uniform bucket-level access, POSIX ACLs, IAM Conditions, managed folders)
- Signed URLs (V4), HMAC keys, VPC Service Controls, public access prevention
- Pub/Sub notifications, Compose objects, S3-compatible XML API
- Storage Transfer Service for large-scale migrations
- Rapid Bucket (zonal, GA 2026-03) and Rapid Cache (zonal SSD read cache, formerly Anywhere Cache)
- Batch Operations, Storage Insights, and Object Contexts
- CLI tools: gcloud storage (recommended) and gsutil (legacy)
- Cost optimization: egress management, class selection, soft delete tuning
- Monitoring: Cloud Monitoring metrics, audit logs, RPO tracking

For cross-platform storage comparisons, see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for access denied (403/401), slow transfers, billing analysis, monitoring metrics, audit logs, quota issues
   - **Architecture / design** -- Load `references/architecture.md` for buckets, objects, storage classes, Autoclass, locations, lifecycle, versioning, retention, IAM, notifications
   - **Best practices** -- Load `references/best-practices.md` for bucket design, class selection, security hardening, cost optimization, performance patterns, data lifecycle

2. **Load context** -- Read the relevant reference file.

3. **Analyze** -- Consider location strategy, access patterns, Autoclass fit, GCP ecosystem integration, cost model.

4. **Recommend** -- Provide actionable guidance with gcloud storage commands and JSON lifecycle configs.

## Core Concepts

### Storage Classes

| Class | Min Duration | Retrieval Fee | Best For |
|---|---|---|---|
| Rapid | None | None | AI/ML, analytics (zonal buckets) |
| Standard | None | None | Hot data, streaming, web serving |
| Nearline | 30 days | Yes | Monthly backups |
| Coldline | 90 days | Yes (higher) | Quarterly DR |
| Archive | 365 days | Yes (highest) | Compliance, annual access |

All classes: 11 nines durability, millisecond retrieval latency (no thaw delay for any class).

### Autoclass

Automatic per-object tiering based on access. Objects start Standard and move to Nearline after 30 days without access; only with terminal class ARCHIVE do they go on to Coldline and Archive. Any read of object data returns to Standard. No retrieval or early deletion fees; management and enablement fees apply. Objects < 128 KiB stay Standard.

### Bucket Locations

- **Regional**: Single region, lowest latency for co-located compute
- **Dual-region**: Two specific paired regions. Turbo Replication: 15-minute RPO SLA (`--rpo=ASYNC_TURBO`)
- **Multi-region**: US/EU/ASIA, 99.95% availability SLA

### Key Security Defaults

- Uniform bucket-level access (IAM-only, disables ACLs) -- recommended for all
- Public Access Prevention org policy
- VPC Service Controls for perimeter enforcement
- Google-managed AES-256 encryption by default; CMEK/CSEK available

### CLI Tools

- `gcloud storage` (recommended; less manual tuning for fast transfers)
- `gsutil` (legacy, minimally maintained; no soft delete or managed folder support). Never write new scripts with it.
- Rapid Cache is managed with `gcloud storage buckets anywhere-caches` (old name in the CLI)

## Official Vendor Sources
Cite and fetch only these domains for Google Cloud Storage; anything else needs owner vetting.
- Vendor: Google Cloud
- Domains: `cloud.google.com`, `docs.cloud.google.com`
- Key pages: https://docs.cloud.google.com/storage/docs/encryption, https://docs.cloud.google.com/storage/docs/encryption/enforce-encryption-types, https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls, https://docs.cloud.google.com/docs/security/encryption-in-transit

## Post-Quantum Cryptography (PQC)

As of 2026-12, Google says `*.googleapis.com` endpoints (which include `storage.googleapis.com`) negotiate hybrid ML-KEM with clients that offer it. Google publishes no GCS-specific statement. Load balancers in front of backend buckets offer `X25519MLKEM768` by default since October 2026. CMEK and at-rest encryption are symmetric AES-256 and already quantum-resistant.

- Always run clients on OpenSSL 3.5+ (gcloud/Python), Go 1.24+ with go.mod `go` 1.24 or later, or Node 22.20+. Old runtimes silently negotiate classical key exchange.
- Never pin `CurvePreferences` or OpenSSL `Groups` without `X25519MLKEM768` in custom transports.
- Never use CSEK for long-lived data. Use CMEK, so keys never cross the wire.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, signed URL notes, and verification steps.

## Reference Files

- `references/architecture.md` -- Buckets, objects, storage classes, Autoclass, locations, lifecycle, versioning, retention, IAM/ACLs, HMAC, Pub/Sub, JSON/XML APIs
- `references/best-practices.md` -- Bucket design, class selection, security hardening, cost optimization, performance patterns, data lifecycle
- `references/diagnostics.md` -- Access denied (403/401/412), slow transfers, billing analysis, Cloud Monitoring metrics, audit logs, quota issues, common error codes
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status summary, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening

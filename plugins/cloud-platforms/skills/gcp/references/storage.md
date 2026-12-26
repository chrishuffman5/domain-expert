# GCP Storage Reference

> Prices are us-central1 list prices, on demand unless noted. Each priced section names the date and the Google page it was read from. Monthly figures are hourly rates x 730. Recheck before quoting.

## 1. Cloud Storage (Object Storage)

### Storage Classes

> Prices as of 2026-12-26: https://cloud.google.com/storage/pricing
> Ranges run from the us-central1 region to the US multi-region.

| Class | Min Duration | Storage $/GB/mo | Retrieval $/GB | Use Case |
|-------|-------------|-----------------|----------------|----------|
| Standard | None | $0.020-0.026 | $0.00 | Frequently accessed |
| Nearline | 30 days | $0.010-0.015 | $0.01 | Monthly access |
| Coldline | 90 days | $0.004-0.00875 | $0.02 | Quarterly access |
| Archive | 365 days | $0.0012-0.003 | $0.05 | Annual access, compliance |

### Autoclass (Unique to GCP)

Automatically transitions objects between classes based on access patterns:
- No lifecycle policy configuration needed. GCP monitors and moves objects to optimal class.
- Objects start in Standard and move to Nearline after inactivity. They continue to Coldline and Archive only if the terminal storage class is set to `ARCHIVE`.
- Moves back to Standard when accessed again.
- Eliminates lifecycle policy guesswork. Valuable for unpredictable access patterns.
- Management fee: $0.0025 per 1,000 objects per 30 days. As of 2026-12-26: https://cloud.google.com/storage/pricing

### Location Types

| Type | Coverage | Availability | Use Case |
|------|----------|-------------|----------|
| Region | Single region | 99.9% | Lowest latency for that region |
| Dual-region | Two specific regions | 99.95% | Automatic replication |
| Multi-region | Continental (US/EU/Asia) | 99.95% | Broadest coverage |

Turbo Replication (dual-region only): 15-minute RPO. Premium pricing.

### Operations Pricing

> Prices as of 2026-12-26, us-central1, flat namespace: https://cloud.google.com/storage/pricing

- Class A (writes, list), per 1,000: Standard $0.005, Nearline $0.01, Coldline $0.02, Archive $0.05
- Class B (reads), per 1,000: Standard $0.0004, Nearline $0.001, Coldline $0.01, Archive $0.05
- Deletes and bucket metadata reads: free

### Key Features

- **Object Versioning:** Retain previous versions (storage cost per version).
- **Lifecycle Management:** Rules to delete, transition class, abort multipart by age/conditions.
- **Retention policies + bucket locks:** Compliance/WORM support.
- **Signed URLs:** Time-limited access without authentication.
- **Parallel composite uploads** for large objects.

### Transfer Services

- **Transfer Service:** Managed bulk transfer from S3, Azure Blob, on-prem, HTTP.
- **Transfer Appliance:** Physical appliance for offline migration (100TB, 480TB).
- **`gcloud storage`:** CLI for object management (prefer it over `gsutil`).

---

## 2. Persistent Disks and Hyperdisk

### Disk Types

> Prices as of 2026-12-26: https://cloud.google.com/compute/disks-image-pricing

Start with Hyperdisk for new VMs: IOPS and throughput are provisioned independently of size, and many current machine series do not support Persistent Disk.

| Type | IOPS (max) | Throughput (max) | $/GB/mo | Use Case |
|------|-----------|-----------------|---------|----------|
| pd-standard (HDD) | 7,500 R / 15K W | 240/400 MB/s | $0.040 | Bulk storage, logs |
| pd-balanced | 80,000 | 1,200 MB/s | $0.100 | General purpose (default) |
| pd-ssd | 100,000 | 1,200 MB/s | $0.170 | Databases, high IOPS |
| pd-extreme | 120,000 | 2,400 MB/s | $0.125 + $0.065/IOPS | Ultra-high performance |
| Hyperdisk Extreme | 350,000 | 5,000 MB/s | Provisioned | Maximum IOPS |
| Hyperdisk Throughput | 3,000 | 2,400 MB/s | Provisioned | Streaming, analytics |
| Hyperdisk Balanced | 160,000 | 2,400 MB/s | $0.080 + $0.005/IOPS above 3,000 + $0.04/MBps above 140 | General, dynamic resize |

### Regional Persistent Disks (Unique to GCP)

Synchronous replication between two zones in same region:
- HA for stateful workloads without app-level replication.
- Automatic failover if one zone fails.
- 2x cost of zonal disks (paying for two copies).
- Supported: pd-standard, pd-balanced, pd-ssd.
- Use for databases and stateful apps needing transparent zone failover.

### Snapshots

- Incremental (only changed blocks after first full snapshot).
- Standard snapshots: regional $0.05/GiB/month, US multi-regional $0.083/GiB/month. Archive snapshots: $0.019 and $0.031 (90-day minimum plus retrieval). As of 2026-12-26: https://cloud.google.com/compute/disks-image-pricing
- Snapshot schedules: automated periodic snapshots with retention policies.

---

## 3. Filestore (Managed NFS)

> Prices as of 2026-12-26: https://cloud.google.com/filestore/pricing

| Tier | $/GB/mo | HA | Use Case |
|------|---------|-------|----------|
| Basic HDD | $0.16 | No | Dev/test file shares |
| Basic SSD | $0.30 | No | Performance file shares |
| Zonal | $0.25 | Zonal | Cost-effective SSD |
| Regional | $0.45 | Regional | Production, mission-critical |
| Enterprise | $0.45 | Regional (99.99%) | Existing deployments; use Regional for new ones where possible |

NFSv3 (default) or NFSv4.1 (`--protocol`, tier-dependent) for GCE and GKE workloads. Basic: 1-63.9 TB. Enterprise: 1-10 TB (scales higher on request).

Use for: shared filesystems, media rendering, EDA workflows, legacy app migration.

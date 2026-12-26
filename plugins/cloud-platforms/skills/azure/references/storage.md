# Azure Storage Reference

> Prices are US East, pay-as-you-go, checked 2026-12-26 against the Azure Retail Prices API: https://prices.azure.com/api/retail/prices. Monthly figures are the hourly rate x 730. Prices change: query the API again before quoting one.

## 1. Blob Storage

Azure's foundational object storage. Data Lake Storage, static websites, and backup targets all build on it.

### Access Tiers

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage': https://prices.azure.com/api/retail/prices (LRS, flat namespace)

| Tier | Storage $/GB/mo | Read $/10K | Write $/10K | Min Retention | Retrieval $/GB |
|------|----------------|------------|-------------|---------------|----------------|
| Hot | $0.0208 | $0.004 | $0.05 | None | None |
| Cool | $0.0152 | $0.01 | $0.10 | 30 days | $0.01 |
| Cold | $0.0036 | $0.10 | $0.18 | 90 days | $0.03 |
| Archive | $0.00099 | $5.00 | $0.10 | 180 days | $0.02 |

Early deletion penalty: Deleting before minimum retention charges for remaining days.

### Archive Rehydration

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage': https://prices.azure.com/api/retail/prices

Archive blobs are offline. To read, you must rehydrate:
- **Standard:** Up to 15 hours. No priority fee.
- **High-priority:** Under 1 hour for objects <10 GB. $0.10/GB plus $50 per 10K reads.
- Rehydrate by changing tier (in-place) or copying to Hot/Cool blob.

### Tier Strategy

- **Account default:** Set to Cool if most data is infrequently accessed. Override individual blobs to Hot as needed.
- **Blob level:** Only way to set the Archive tier. Archive requires LRS, GRS or RA-GRS (not ZRS/GZRS/RA-GZRS).

### Lifecycle Management

Automate tier transitions with JSON rules:
- Rules run once/day (24-48 hour delay).
- Rules tier downward (Hot > Cool > Cold > Archive); the one upward action is auto-tier from Cool back to Hot on access.
- Block blobs, plus append blobs for delete actions; not page blobs.
- **Smart tier** is the alternative to rules: it moves objects between Hot, Cool and Cold by access pattern.
- Filter by prefix, blob index tags, or blob type.

### Redundancy Options

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage': https://prices.azure.com/api/retail/prices

| Type | Copies | Regions | Storage $/GB/mo (Hot) | Use Case |
|------|--------|---------|----------------------|----------|
| LRS | 3, 1 DC | 1 | $0.0208 | Dev/test, reproducible data |
| ZRS | 3, 3 AZs | 1 | $0.026 | Production single-region HA |
| GRS | 6 | 2 | $0.0458 | DR (secondary not readable) |
| RA-GRS | 6, readable secondary | 2 | $0.0589 | DR with read failover |
| GZRS | 6 (3 zones + 3 secondary) | 2 | $0.0468 | Maximum durability + zone HA |
| RA-GZRS | GZRS + readable secondary | 2 | $0.0585 | Maximum protection |

**Strategic guidance:** LRS for dev/test. ZRS for production. GRS/RA-GRS for compliance and DR. GZRS/RA-GZRS for mission-critical (2-3x LRS cost).

### Immutable Storage (WORM)

For compliance (SEC 17a-4, HIPAA, FINRA):
- **Time-based retention:** Lock blobs for specified interval. Once locked, cannot be shortened.
- **Legal hold:** Indefinite hold, apply/remove independently.
- Immutable blobs can still be tiered to save costs.

### Data Lake Storage Gen2

Hierarchical namespace (HNS) enabled on Blob Storage:
- POSIX-like directory operations, ACLs at directory level.
- Required for Synapse, Databricks, and big data workloads.
- About 1% storage premium over standard Blob in Hot LRS (2026-12-26, Azure Retail Prices API: https://prices.azure.com/api/retail/prices).
- HNS cannot be disabled once enabled -- plan at account creation.
- Enable for analytics/Spark workloads. Standard Blob for pure application storage.

### Blob Cost Optimization

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage': https://prices.azure.com/api/retail/prices

**Right-sizing redundancy by data class:**
- Application logs: LRS + lifecycle to Archive after 30 days (~$0.001/GB/mo after archival).
- User uploads: ZRS Hot, lifecycle to Cool after 60 days (~$0.026/GB/mo initially).
- Compliance archives: GRS Archive + immutable policy (~$0.003/GB/mo with geo-redundancy).

**Reserved capacity:**
- 100 TiB Hot LRS: ~16% savings (1-year), ~33% (3-year). Cool: ~18% / ~34%. Archive: ~11% / ~18%.
- Minimum 100 TiB/month (Hot/Cool). Applies only to storage capacity, not transactions.

---

## 2. Azure Files

Managed file shares via SMB 3.x and NFS 4.1.

### Tiers

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage': https://prices.azure.com/api/retail/prices (LRS)

Use the **provisioned v2** model (SSD or HDD) for new shares: storage, IOPS and throughput are provisioned separately and you pay for what you provision. The older models remain:

| Tier | Media | Protocol | Storage $/GB/mo | Billing Model |
|------|-------|----------|----------------|---------------|
| Premium (provisioned v1) | SSD | SMB + NFS | $0.16 (provisioned) | Provisioned capacity; IOPS scale with size |
| Transaction Optimized | HDD | SMB only | $0.06 | Pay-as-you-go |
| Hot | HDD | SMB only | $0.0287 | Pay-as-you-go |
| Cool | HDD | SMB only | $0.0228 | Pay-as-you-go |

| Storage account limit | SSD v2 | HDD v2 | SSD v1 | HDD pay-as-you-go |
|---|---|---|---|---|
| Capacity | 256 TiB | 4 PiB | 100 TiB | 5 PiB |
| IOPS | 102,400 | 50,000 | 102,400 | 20,000 (40,000 in select regions) |

NFS runs on SSD (NFS on HDD is in preview) and requires a VNet. Sources: https://learn.microsoft.com/en-us/azure/storage/files/understanding-billing, https://learn.microsoft.com/en-us/azure/storage/files/storage-files-scale-targets

### Azure File Sync

Extends Azure Files to on-premises Windows Servers:
- **Cloud tiering:** Replace infrequently accessed files with stubs. Recall transparently on access.
- **Multi-site sync:** Multiple servers sync to same share. Last-writer-wins conflict resolution.
- Sync service itself is free. Pay for Azure Files storage and transactions.

### Files vs Blob Decision

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage': https://prices.azure.com/api/retail/prices

| Requirement | Azure Files | Blob Storage |
|---|---|---|
| SMB/NFS protocol | Yes | No (REST/SDK only) |
| POSIX semantics | NFS shares only | No |
| Object storage | No | Yes |
| Lifecycle tiering | No | Yes |
| Cost per GB (standard) | $0.023-$0.06 | $0.001-$0.021 |

Use Azure Files for file system semantics (legacy apps, config, shared logs). Use Blob for everything else.

---

## 3. Managed Disks

### Disk Types

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage': https://prices.azure.com/api/retail/prices

| Type | IOPS (max) | Throughput | $/GB/mo (256 GiB) | Use Case |
|------|-----------|------------|-------------------|----------|
| Standard HDD | 500 | 60 MiB/s | ~$0.04 | Dev/test, non-critical |
| Standard SSD | 6,000 | 750 MiB/s | ~$0.075 | Web servers, light workloads |
| Premium SSD (P-series) | 20,000 | 900 MiB/s | ~$0.13-0.15 | Production databases |
| Premium SSD v2 | 80,000 | 2,000 MB/s | ~$0.080 + IOPS/throughput above baseline | Flexible production (sweet spot) |
| Ultra Disk | 400,000 | 10,000 MB/s | ~$0.12 + IOPS/throughput | SAP HANA, top-tier databases |

### Premium SSD v2 vs P-series

- **P-series:** IOPS/throughput fixed by disk size. P30 (1 TiB) = 5,000 IOPS, 200 MiB/s.
- **Premium SSD v2:** Set IOPS (3K-80K) and throughput (125-2,000 MB/s) independently.
- v2 is typically 30-50% cheaper for high-IOPS workloads.
- v2 (and Ultra) cannot be OS disks and v2 has no host caching -- use P-series or Standard SSD for OS disks. Standard HDD OS disks retire 2028-09-08.

### Bursting

- **Credit-based (free):** Premium SSD P20 and smaller, Standard SSD E30 and smaller. Accumulate credits when idle; up to 30 minutes of burst (e.g. P4 to 3,500 IOPS and 170 MB/s).
- **On-demand:** Premium SSD larger than 512 GiB. Burst to 30,000 IOPS and 1,000 MB/s. Billed as an hourly enablement fee plus per-transaction charges. Enable explicitly.

### Encryption

All managed disks encrypted at rest (256-bit AES) by default:
- **Platform-managed keys (PMK):** Default. Zero effort.
- **Customer-managed keys (CMK):** Via Key Vault. Required for FedRAMP High, PCI-DSS.
- **Encryption at host:** Covers temp disks and caches. Must be enabled per VM.

### Disk Cost Optimization by Environment

| Environment | Recommended Disk | Rationale |
|---|---|---|
| Dev/test | Standard SSD | 50% cheaper than Premium |
| Web/app tier | Standard SSD or Premium SSD v2 | Balance cost and latency |
| Production databases | Premium SSD v2 or Ultra | Decouple IOPS from capacity |
| SAP HANA | Ultra Disk | Sub-ms latency, highest IOPS |

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage': https://prices.azure.com/api/retail/prices

**Snapshots:** Incremental, $0.05/GB/month. 1 TiB disk with 10% daily change ~$5/mo.

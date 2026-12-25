---
name: dell-unity
description: "Dell Unity XT midrange unified storage: dual-SP architecture, storage pools, FAST VP tiering, FAST Cache, NAS servers, UnityVSA, Unisphere management, replication, and migration planning to PowerStore. Use for \"Dell Unity\", \"Unity XT\", \"UnityVSA\", \"Unisphere\", \"FAST VP\", \"FAST Cache\", \"Unity pool\", \"Unity replication\", \"Unity migration\", \"UEMCLI\"."
license: MIT
---

# Dell Unity XT

This skill covers Dell Unity XT midrange unified storage running Unity OE 5.x, including:

- Hardware: 380/480/680/880 models (hybrid and all-flash F variants)
- Dual active-active SP controllers with ALUA block path management
- Storage pools: dynamic pools (Mapped RAID), traditional pools
- FAST VP automated tiering (Extreme Performance, Performance, Capacity tiers)
- FAST Cache SSD-based secondary cache layer
- Block storage: LUNs, consistency groups, VMware VMFS datastores, vVols
- File storage: NAS servers, multiprotocol SMB/NFS, file systems, quotas
- UnityVSA: Community Edition (4 TB), Professional Edition (10/25/50 TB; 350 TB dual-SP)
- Unisphere HTML5 management, UEMCLI CLI, REST API
- Replication: async, synchronous (native MetroSync over FC), NDMP backup, cloud tiering
- Lifecycle: AFA and UnityVSA past end-of-sale, hybrid ends 2028-01-28, migration to PowerStore

**Critical context**: Unity XT all-flash (2025-08-01) and UnityVSA (2025-12-31) are past end-of-sale; hybrid models can be ordered until 2028-01-28. Plan migration to Dell PowerStore and do not propose Unity for new long-life designs.

For cross-platform storage questions, see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for Unisphere monitoring, SP utilization, pool exhaustion, replication failures, UEMCLI commands
   - **Architecture / design** -- Load `references/architecture.md` for SP design, pools, FAST VP/Cache, block/file, UnityVSA, Unisphere
   - **Best practices** -- Load `references/best-practices.md` for pool design, FAST VP scheduling, NAS design, replication, PowerStore migration
   - **Migration planning** -- Load `references/best-practices.md` for PowerStore USI migration guidance

2. **Identify OE version** -- As of 2026-12: latest 5.5.5.0.5.073 (2026-10), recommended target 5.5.4.0.5.037. Key versions:
   - 5.4 (Feb 2024): FIPS/STIG recertification, SMB2 disable, MFT transfer channel
   - 5.5 (Feb 2025): TLS 1.2 enforcement (TLS 1.0/1.1 must be disabled before upgrade)

3. **Consider lifecycle** -- Always factor in Unity's end-of-sale status and migration timeline when providing recommendations.

## Core Architecture

### Dual SP Controllers
Active-active. Both SPs process I/O simultaneously. On SP failure, surviving SP takes over all resources. ALUA for block path management. System cache NVRAM-backed.

### Storage Pools
Single pool per system recommended. Dynamic Pools (Mapped RAID): extent-level RAID, distributed spares (~1 drive per 32), incremental expansion. RAID 5 (12+1 recommended for AFA), RAID 6 (14+2 for large hybrid), RAID 1/0.

### FAST VP Tiering
Moves data in 256 MB chunks based on hourly I/O analysis. Policies: Start High then Auto-tier (default/recommended), Auto-tier, Highest Available, Lowest Available. Schedule during off-peak. Size flash tier at 20-30% of active working set.

### FAST Cache
Secondary SSD cache at 64 KB granularity. For hybrid pools only (not applicable for AFA). Complements FAST VP for random hot I/O bursts.

### Data Reduction
Inline dedup + compression on AFA. Up to 5:1 claimed, 3:1 guaranteed for AFA models.

## Lifecycle Status

| Product | End of sales life | End of security support |
|---|---|---|
| Unity XT All-Flash | 2025-08-01 | 2030-07-31 |
| UnityVSA | 2025-12-31 | 2028-12-31 |
| Unity XT Hybrid | 2028-01-28 | 2033-01-31 |

Hardware support end depends on the service contract; check it per serial number.

**Migration target**: Dell PowerStore (end-to-end NVMe, 5:1 DRR (6:1 Gen 3), scale-out). Use PowerStore Universal Storage Import for non-disruptive migration.

## Official Vendor Sources
Cite and fetch only these domains for Dell Unity; anything else needs owner vetting.
- Vendor: Dell Technologies
- Domains: `www.dell.com`, `infohub.delltechnologies.com`
- Key pages: https://www.dell.com/support/kbdoc/en-au/000208328/end-of-life-security-support-policy-for-converged-infrastructure-midrange-and-enterprise-storage-and-storage-networking-products, https://www.dell.com/support/kbdoc/en-us/000020641/dell-emc-unity-oe-revision-matrix, https://www.dell.com/en-us/infohub/articles/dell-unity-best-practices-guide-1, https://www.dell.com/support/kbdoc/en-us/000019181/dell-emc-unity-dare-keystore-backup-best-practices-user-correctable, https://www.dell.com/en-us/dt/documentation/unity-family/unity-p-security-config-guide/data-security-settings.htm

## Post-Quantum Cryptography (PQC)

As of 2026-12, no Unity OE PQC support was found. Given the end-of-sale status, expect none. OE 5.5 enforces TLS 1.2, and TLS 1.3, which hybrid ML-KEM requires, was not confirmed. D@RE (controller-based, symmetric; AES-256 [UNVERIFIED]) is not Shor-exposed.

- Always tunnel inter-site replication through PQ-capable IPsec or MACsec. Unity cannot protect it against harvest-now-decrypt-later.
- Isolate KMIP and Unisphere management. Keep certificates short-lived.
- Prioritize migrating to PowerStore (Universal Storage Import) for systems whose replicated or KMIP-protected data must stay confidential past 2030. Then apply the `dell-powerstore` PQC guidance.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification steps, and compensating controls.

## Reference Files

- `references/architecture.md` -- Hardware models, dual SP design, pools, FAST VP/Cache, block/file, UnityVSA, Unisphere
- `references/best-practices.md` -- Pool design, FAST VP scheduling, NAS server design, replication, PowerStore migration
- `references/diagnostics.md` -- Unisphere monitoring, SP utilization, pool exhaustion, replication troubleshooting, UEMCLI reference
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status summary, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening

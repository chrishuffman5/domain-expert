---
name: pure-storage
description: "Pure Storage FlashArray (Everpure): Purity OS, DirectFlash modules, ActiveCluster, ActiveDR, SafeMode, Pure1 AIOps, Evergreen subscriptions, Pure Fusion, CSI driver, Cloud Block Store, and Portworx integration. Use for \"Pure Storage\", \"FlashArray\", \"Everpure\", \"Purity\", \"DirectFlash\", \"ActiveCluster\", \"ActiveDR\", \"SafeMode\", \"Pure1\", \"Pure Fusion\", \"Evergreen\", \"FlashArray//X\", \"FlashArray//C\", \"FlashArray//E\", \"Cloud Block Store\", \"Portworx\"."
license: MIT
---

# Pure Storage FlashArray

This skill covers Pure Storage FlashArray (marketed as Everpure since February 2026), including:

- FlashArray models: //XL R5, //X R5, //C R5 (capacity), //E (archival), //ST (ultra-high-performance block)
- Purity OS: always-on inline data reduction, global dedup, compression, pattern removal
- DirectFlash Modules (DFMs): proprietary flash media with no per-device controller/FTL
- ActiveCluster: synchronous active/active replication (zero RPO/RTO)
- ActiveDR: continuous async replication (near-zero RPO)
- SafeMode: immutable snapshots for ransomware protection
- Pure1: AIOps platform with Meta AI, Workload Planner, VM Analytics, Security Assessment
- Evergreen subscription model: Forever, Flex, One (STaaS with 99.9999% SLA)
- Pure Fusion: autonomous storage delivery control plane
- CSI driver: Portworx CSI (PX-CSI), successor to the retired Pure Service Orchestrator (PSO)
- Everpure Cloud Dedicated (formerly Cloud Block Store): Purity on AWS and Azure for hybrid cloud DR; Everpure Cloud Azure Native
- Portworx: Kubernetes-native storage and data management
- File services (NFS/SMB), S3 object buckets, vVols, NVMe-oF (FC/RoCE/TCP); FlashBlade for scale-out file and object

For cross-platform storage questions, see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for Pure1 monitoring, performance analysis, connectivity issues, replication lag, hardware health, support workflow
   - **Architecture / design** -- Load `references/architecture.md` for model family, Purity OS, DirectFlash, ActiveCluster, ActiveDR, Pure1, Evergreen, Fusion, CSI, FlashBlade, Portworx
   - **Best practices** -- Load `references/best-practices.md` for volume provisioning, protection groups, SafeMode, ActiveCluster design, Kubernetes integration, performance optimization

2. **Identify context** -- Purity version (releases move from Feature Release, about 9 months of features, to Long-Life Release, typically 3 more years of fixes; 6.10.x and 6.12.x are recent lines as of 2026-12, confirm LLR status and EOL in Purity release notes), model generation (R4 vs R5), protocol (NVMe/TCP preferred for new Ethernet).

3. **Apply Pure philosophy** -- Do not manually tune garbage collection, data reduction, or QoS unless isolation is specifically required. Purity manages these globally by design.

## Core Architecture

### DirectFlash Modules (DFMs)
Proprietary flash with no embedded controller, DRAM, or per-device FTL. All management (wear leveling, GC, bad block) done globally by Purity OS. Eliminates SSD "write cliff" and GC jitter. DFM capacities change often: check the current datasheet. 39-54% fewer watts/TiB vs competitors.

### Always-On Data Reduction
Inline global dedup + LZ4 compression + zero-block pattern removal on every write. Cannot be disabled. Average 5:1 effective ratio. No performance-vs-efficiency trade-off.

### Model Selection

| Model | Use Case | Key Differentiator |
|---|---|---|
| //X R5 (X20-X90; RX20 recertified) | Mission-critical OLTP, VDI, databases | Up to 4.4 PB effective |
| //XL R5 (XL130/170/190) | Extreme-scale mission-critical | Up to 9.4 PB effective |
| //C R5 (C50/C70/C90; RC20) | Enterprise file, general, secondary | Cost-optimized, up to 16.3 PB effective |
| //E | Archival, cold flash | Lowest $/TB in family |
| //ST | Ultra-performance in-memory/OLTP | Block only, NVMe/RoCE, 18M IOPS, up to 409 TB raw |

### Replication

| Method | Type | RPO | RTO |
|---|---|---|---|
| Protection Groups | Schedule-based async | Minutes | Minutes |
| ActiveDR | Continuous async | Seconds | Minutes |
| ActiveCluster | Synchronous active/active | Zero | Zero |
| Everpure Cloud Dedicated | Async to cloud | Minutes | Minutes |

ActiveCluster: max 11 ms RTT, requires Pure1 Cloud Mediator or on-premises mediator, Uniform or Non-Uniform topology.

### SafeMode
Immutable snapshots locked for configurable period (24h default, up to 30 days). Only Pure Support can release after identity verification. Enable on all production arrays with minimum 72-hour eradication delay.

### Evergreen Model

| Tier | Ownership | SLA |
|---|---|---|
| Evergreen//Forever | Customer (perpetual + refresh) | Best-effort |
| Evergreen//Flex | Customer (term subscription) | Best-effort |
| Evergreen//One | Pure (STaaS) | 99.9999% + performance + energy |

## Top 10 Best Practices

1. Enable SafeMode on all production arrays (72h+ eradication delay)
2. Always configure multipath I/O — minimum 4 paths per host on FC
3. Set host personality on every host object
4. Group volumes by application consistency in protection groups
5. Deploy ActiveCluster with Pure1 Cloud Mediator on third network
6. Use NVMe/TCP for new Ethernet deployments (lower latency than iSCSI)
7. Set MTU 9000 end-to-end for iSCSI and NVMe/TCP
8. Set CSI StorageClass `reclaimPolicy: Retain` for production PVCs
9. Use Pure1 Workload Planner quarterly for capacity/performance forecasting
10. Do not manually tune GC, data reduction, or QoS — Purity manages globally

## Official Vendor Sources
Cite and fetch only these domains for Pure Storage; anything else needs owner vetting.
- Vendor: Pure Storage (purestorage.com pages now redirect to everpuredata.com)
- Domains: `support.purestorage.com`, `www.purestorage.com`, `blog.purestorage.com`, `www.everpuredata.com`, `blog.everpuredata.com`, `support.everpuredata.com`, `docs.portworx.com`
- Key pages: https://www.everpuredata.com/content/dam/pdf/en/datasheets/ds-everpure-flasharray-family.pdf, https://docs.portworx.com/portworx-csi/release-notes, https://blog.everpuredata.com/purely-technical/puritys-release-model-is-now-even-simpler-2/, https://www.everpuredata.com/content/dam/pdf/en/white-papers/wp-flasharray-data-security-and-compliance.pdf, https://support.purestorage.com/FlashArray/FlashArray_Security/FlashArray_Certifications_and_Compliance/FIPS-140-2_Certification_and_Common_Criteria_Submission_for_Pure_Storage

## Post-Quantum Cryptography (PQC)

As of 2026-12, no Pure Storage (Purity//FA, Purity//FB) PQC support or roadmap was confirmed in this review. Always-on D@RE is AES-256 and already quantum-resistant. The exposure is replication links, KMIP, management TLS/SSH, Pure1 phone-home, and FlashBlade S3.

- Never send replication across untrusted networks unencrypted. Use native encryption where Purity offers it, or a PQ-capable IPsec tunnel.
- Always test management and S3 endpoints with `openssl s_client -groups X25519MLKEM768`. Assume classical until a handshake proves otherwise.
- Isolate KMIP and management networks, and keep certificates short-lived.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification steps, and interim hardening.

## Reference Files

- `references/architecture.md` -- Model family, Purity OS, DirectFlash, ActiveCluster, ActiveDR, Pure1 Meta AI, Evergreen, Pure Fusion, CSI driver, FlashBlade, Portworx, Cloud Block Store
- `references/best-practices.md` -- Volume provisioning, protection groups, SafeMode, ActiveCluster design, Kubernetes integration, performance optimization, capacity planning
- `references/diagnostics.md` -- Pure1 monitoring, performance troubleshooting, connectivity issues, replication lag, hardware health, support workflow, common issues
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening

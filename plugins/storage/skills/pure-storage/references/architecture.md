# Pure Storage FlashArray Architecture

## FlashArray Model Family

**//XL R5**: Highest performance at extreme scale. XL130 (5.5 PB effective), XL170 (7.4 PB), XL190 (9.4 PB, Purity Turbo).

**//X R5**: Mission-critical, 100% NVMe with DFMs. NVMe-oF (FC/RoCE/TCP), FC, iSCSI, NFS, SMB. X20 (435 TB effective), X50 (900 TB), X70 (2.5 PB), X90 (4.4 PB). //RX20 is a recertified prior-generation option.

**//C**: Capacity-optimized. C50 R5 (1.9 PB effective), C70 R5 (5.3 PB), C90 R5 (16.3 PB), //RC20 (918 TB). Replaces tiered/hybrid arrays.

**//E**: High-density archival, cold-tier flash. Lowest $/TB. Up to 6 PB raw. Introduced with Purity//FA 6.6.0.

**//ST**: Ultra-high performance for in-memory and OLTP databases. Block only over NVMe/RoCE. 18M IOPS, 200 GB/s, up to 409 TB raw. Snapshots, clones, replication via Purity.

## Purity Operating Environment (Purity//FA)

All enterprise features in software, not hardware ASICs. Consistent across generations. NDU foundational. Releases are Feature Releases that later become Long-Life Releases; 6.10.x and 6.12.x are recent lines (2026-12).

Capabilities: always-on inline dedup/compression/pattern removal, global wear leveling, QoS (continuous non-intrusive), snapshots/clones, replication (async/sync/continuous), file services (NFS/SMB; NFS over TLS from 6.10.6), S3 object, vVols 2.0, NVMe-oF (FC/RoCE/TCP), AES-256 encryption, SafeMode, NDU for OS/controllers/DFMs.

## DirectFlash Technology

DFMs: only NAND cells — no embedded controller, DRAM, or per-device FTL. All management by Purity globally. Eliminates SSD "write cliff" and GC jitter. 6x more reliable than HDDs, 3x more reliable than enterprise SSDs. 2-5x more capacity-efficient than COTS SSDs. 39-54% fewer watts/TiB.

## Always-On Data Reduction

Global inline dedup (cross-volume, entire array), LZ4 compression, zero-block pattern removal. Never optional, never schedulable. Average 5:1 effective. Real-time ratio displayed in dashboard and Pure1.

## ActiveCluster (Synchronous Replication)

Two FlashArrays form stretch cluster. Both serve read/write simultaneously. Synchronous writes to both arrays before host ack. Volumes in stretched pods.

**Mediator**: Pure1 Cloud Mediator (SaaS, recommended) or on-premises VM. Resolves split-brain. Built-in pre-election from Purity 5.3+.

**Network**: Max 11 ms RTT. Min 4x 10GbE replication ports per array. Redundant switched network required.

**Topologies**: Uniform (hosts at both sites access both arrays, stretched fabric, full active/active with cross-site failover) or Non-Uniform (hosts access local array only, simpler, higher RTO).

**ActiveCluster for File**: synchronous replication of NFS shares.

## ActiveDR (Continuous Async)

Streams data continuously to target. Near-zero RPO (seconds). No schedule. No write performance impact. Test failovers without interrupting replication. Single-command promotion. Snapshot history replicated.

## Pure1 AIOps

Cloud SaaS management platform. All arrays phone home continuously.

**Pure1 Meta AI**: Analyzes global fleet telemetry (trillions of data points). Predictive capacity, performance trending, anomaly detection. Workload Planner for upgrade recommendations. VM Analytics. Proactively resolves 70%+ of issues before downtime.

**AI Copilot** (2025-2026): Natural-language management. MCP integration targeted GA Q4 FY26.

**Security Assessment**: SafeMode coverage, Purity version currency, snapshot policy recommendations.

## Evergreen Subscription

**//Forever**: Perpetual + refresh. Controllers upgraded non-disruptively, DFMs retained. **//Flex**: Term subscriptions with NR-Capacity/NR-Components options. **//One**: STaaS, Pure owns hardware. 99.9999% availability + performance + energy efficiency SLA. Gartner MQ Leader 2025.

## Pure Fusion

Autonomous storage management control plane above individual arrays. Abstracts FlashArrays/FlashBlades into unified pools. Self-service provisioning via APIs/GUI. AI-driven workload placement. Powers Evergreen//One.

## CSI Driver (Kubernetes)

Portworx CSI (PX-CSI), provisioner `pxd.portworx.com`; 26.4.0 as of 2026-12. Replaces Pure Service Orchestrator (PSO), which is retired. Backends (`parameters.backend`): `pure_block` (FlashArray block), `pure_fa_file` (FlashArray File Services), `pure_file` (FlashBlade). Also supports Everpure Cloud Dedicated. Some features need newer Purity (6.8.7+ cross-array group snapshots, 6.12.4+ snapshot/clone on FlashArray File).

## FlashBlade (Companion)

Parallel file and object storage for AI/ML, analytics, backup. FlashBlade//EXA (2025): 2x MLPerf performance. Multi-tenancy for object (Purity//FB 4.6.3). Snapshot offload target for FlashArray. CSI driver backend.

## Portworx Integration

Kubernetes-native storage/data management (acquired 2020). FlashArray Direct Access volumes. FlashBlade Direct Access filesystems. CSI topology for multi-site. Autopilot, PX-Backup, PX-DR, Stork scheduler. AWS instance store durability (Dec 2025). Pure CoPilot for AI-driven K8s recommendations.

## Everpure Cloud Dedicated (formerly Cloud Block Store)

Purity on AWS and Azure cloud infrastructure, customer-managed or as a service. Managed identically to on-prem. Same GUI, CLI, API, Pure1. Use cases: cloud DR target, cloud-native workloads, hybrid mobility, backup/recovery. Everpure Cloud Azure Native is the Azure-integrated managed service.

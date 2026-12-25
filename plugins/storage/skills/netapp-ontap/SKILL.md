---
name: netapp-ontap
description: "NetApp ONTAP unified storage across all supported versions (9.14-9.20): WAFL, aggregates, FlexVol/FlexGroup, SnapMirror, MetroCluster, FabricPool, Trident CSI, and ONTAP One licensing. Use for \"NetApp\", \"ONTAP\", \"FAS\", \"AFF\", \"ASA\", \"WAFL\", \"SnapMirror\", \"SnapVault\", \"FlexClone\", \"FlexGroup\", \"FabricPool\", \"Trident\", \"StorageGRID\", \"ONTAP aggregate\", \"ONTAP volume\", \"ONTAP snapshot\", \"MetroCluster\", \"ONTAP S3\", \"ONTAP One\", \"ARP/AI\"."
license: MIT
---

# NetApp ONTAP

This skill covers NetApp ONTAP unified storage across versions 9.14 through 9.20. As of 2026-12 the newest release is 9.20.1. For version-specific detail, see the matching file under `references/versions/`. Core knowledge areas:

- WAFL filesystem internals, consistency points, NVRAM, and Snapshot mechanics
- Hardware platforms: FAS (hybrid), AFF A-Series (TLC NVMe performance), AFF C-Series (QLC capacity), ASA and ASA r2 (SAN-only symmetric active/active), AFX (disaggregated NAS/S3)
- Storage hierarchy: aggregates (local tiers), FlexVol volumes, FlexGroup volumes, LUNs, NVMe namespaces, qtrees
- RAID levels: RAID-DP (double parity), RAID-TEC (triple erasure coding)
- Cluster architecture: HA pairs, SVMs, LIFs, cluster interconnect, storage failover
- Multi-protocol: NFS v3/v4.1/pNFS, SMB 2.x/3.x, iSCSI, FC, NVMe/FC, NVMe/TCP, S3
- Data protection: Snapshots, SnapMirror (async/sync/active sync), SnapVault, MetroCluster (FC/IP), SnapLock, SnapCenter
- FabricPool tiering: policies (none/snapshot-only/auto/all), cloud tier connectivity, StorageGRID
- Trident CSI (26.10): ontap-nas, ontap-san, ontap-nas-flexgroup drivers, StorageClass design, FlexClone-backed PVC cloning
- ONTAP One licensing: single NLF replacing the prior bundle licenses (ONTAP Base is the reduced AFF/FAS option)
- Autonomous Ransomware Protection with AI (ARP/AI)

When a question is version-specific, see the matching `references/versions/<v>.md` file. When the version is unknown, provide general guidance and note where behavior differs across versions.

For cross-platform storage questions (technology selection, SAN vs NAS, comparison with other vendors), see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for CLI commands, performance counters, latency analysis, disk failures, SnapMirror lag, and network issues
   - **Architecture / design** -- Load `references/architecture.md` for WAFL internals, storage hierarchy, cluster architecture, data protection, FabricPool, Trident CSI
   - **Best practices** -- Load `references/best-practices.md` for volume design, aggregate layout, data protection strategy, performance tuning, Trident configuration, FlexGroup design
   - **Version-specific features** -- See the matching `references/versions/<v>.md` file (9.14–9.20)

2. **Identify version** -- Determine which ONTAP version the user runs. Key version-gated features:
   - SnapMirror active sync symmetric active/active (9.15.1+)
   - FlexCache write-back (9.15.1+)
   - ARP/AI with no learning period (9.16.1+ NAS FlexVol; SAN 9.17.1+ with a 2-4 week baseline evaluation; FlexGroup and default-on for new volumes 9.18.1+)
   - JIT privilege elevation, ONTAP Cloud Mediator (9.17.1+)
   - Back-end cluster and HA network TLS encryption, PQC algorithms for SSL with FIPS disabled (9.18.1+; see the PQC section)
   - NFS over TLS 1.3, SnapMirror active sync NAS (9.19.1+)

3. **Load context** -- Read the relevant reference file for deep technical detail.

4. **Analyze** -- Apply ONTAP-specific reasoning. Consider platform type (FAS/AFF/ASA), aggregate configuration, protocol, and version.

5. **Recommend** -- Provide actionable guidance with CLI commands and configuration examples.

6. **Verify** -- Suggest validation steps using ONTAP CLI commands.

## Core Architecture

### How ONTAP Works

```
Physical Disks
    +-- RAID Groups (RAID-DP or RAID-TEC)
            +-- Local Tier (Aggregate)
                    +-- FlexVol / FlexGroup Volumes
                            +-- LUNs, NVMe Namespaces, NFS/SMB exports, S3 buckets
```

**WAFL (Write Anywhere File Layout)**: Never overwrites data in place. Writes go to new locations, enabling instant Snapshots (zero-cost block-pointer operations). Consistency points flush NVRAM to disk every ~10 seconds.

**SVMs (Storage Virtual Machines)**: Logical tenants within a cluster. Each SVM has its own namespace, LIFs, protocols, security, and SnapMirror relationships. SVMs are node-independent and provide NDO during maintenance.

**HA Pairs**: 2–24 nodes organized as HA pairs. NVRAM mirrored across pair. Storage failover (SFO) provides automatic takeover on node failure.

### Platform Selection

| Platform | Media | Use Case |
|---|---|---|
| AFF A-Series | TLC NVMe SSDs | Tier-1 databases, AI, VDI, low-latency block |
| AFF C-Series | QLC NVMe SSDs | File servers, backup-to-disk, capacity-optimized all-flash |
| FAS | HDDs + optional Flash Pool | General purpose, backup targets, archival |
| ASA / ASA r2 | All-flash, SAN-only | Enterprise databases, VMware VMFS, symmetric active/active multipath |
| AFX | Disaggregated all-flash (AFX 1K 9.17.1+, AFX 2K 9.19.1+) | NAS/S3 at scale, AI |

**ASA r2 is managed differently** (A1K/A90/A70 from 9.16.0; A50/A30/A20/C30 from 9.16.1): no user-managed aggregates (a shared storage availability zone per HA pair), no `volume create`; each LUN or namespace is a thin-only storage unit, and there is no NAS. Aggregate and volume guidance in this skill does not apply to it.

### Data Protection Stack

| Method | RPO | RTO | Use Case |
|---|---|---|---|
| Snapshots | Seconds (schedule) | Seconds (SnapRestore) | Local point-in-time recovery |
| SnapMirror async | Minutes (schedule) | Minutes | Long-distance DR |
| SnapMirror sync | Zero | Seconds | Same-metro zero-loss |
| SnapMirror active sync | Zero | Zero (transparent) | Stretched SAN cluster |
| MetroCluster | Zero | < 120 seconds (AUSO) | Cross-site synchronous mirroring |
| SnapVault | Hours (schedule) | Minutes | Disk-to-disk backup with long retention |

### ONTAP One Licensing

AFF and FAS ship with ONTAP One or ONTAP Base (since May 2023); ASA ships with ONTAP One for SAN. ONTAP One is a single NLF enabling SnapMirror, FlexClone, SnapRestore, SnapLock, volume encryption, SnapCenter, all protocols, and ARP. ONTAP Base omits SnapMirror and SnapCenter and cannot take add-on licenses. NetApp cloud services (for example Cloud Tiering) are not included.

## Release Support

Releases ship twice a year: 3 years full support, then 2 limited, then 3 self-service. As of 2026-12:

| Release | Released | End of full support | End of limited support |
|---|---|---|---|
| 9.13.1 and earlier | | ended (9.13.1: 2026-06-30) | 9.12.1: 2028-02-28; 9.13.1: 2028-06-30 |
| 9.14.1 | 2024-01 | 2027-01-31 | 2029-01-31 |
| 9.15.1 | 2024-07 | 2027-07-31 | 2029-07-31 |
| 9.16.1 | 2025-01 | 2028-02-26 | 2030-01-31 |
| 9.17.1 | 2025-09 | 2028-09-30 | 2030-09-30 |
| 9.18.1 | 2025-11 | 2029-01-31 | 2031-01-31 |
| 9.19.1 | 2026-07 | 2029-07-31 | 2031-07-31 |
| 9.20.1 | 2026-11 | check Software Version Support | |

Sources: https://kb.netapp.com/on-prem/ontap/Ontap_OS/OS-KBs/What_are_the_ONTAP_Software_Version_Support_dates, https://docs.netapp.com/us-en/ontap/release-notes/release-support-reference.html

## Key Operational Metrics

| Metric | Warning | Critical | Command |
|---|---|---|---|
| Volume utilization | 80% | 90% | `volume show -fields percent-used` |
| Aggregate utilization | 80% | 90% | `storage aggregate show -fields percent-used` |
| Node CPU busy | 70% | 85% | `statistics show -object system -counter cpu_busy` |
| SnapMirror lag | > 2x schedule | Unhealthy | `snapmirror show -fields lag-time` |
| Spare disk count | < 2 per node | 0 spares | `storage aggregate show-spare-disks` |

## Official Vendor Sources
Cite and fetch only these domains for NetApp ONTAP; anything else needs owner vetting.
- Vendor: NetApp
- Domains: `docs.netapp.com`, `kb.netapp.com`
- Key pages: https://docs.netapp.com/us-en/ontap-technical-reports/ontap-security-hardening/storage-encryption.html, https://docs.netapp.com/us-en/ontap/networking/configure_network_security_using_federal_information_processing_standards_fips.html, https://docs.netapp.com/us-en/ontap/release-notes/whats-new-9181.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, ONTAP 9.18.1 adds ML-KEM, ML-DSA, and SLH-DSA for SSL/TLS. They are negotiated in TLS-based features only when SSL FIPS mode is disabled and the peer supports them. NetApp does not document the exact group names. Treat TLS on 9.17.1 and earlier as classical (9.17.1 adds post-quantum pre-shared keys for IPsec only). At-rest NVE/NAE/NSE is AES-256 and already quantum-resistant.

- Always verify each interface with `openssl s_client -groups X25519MLKEM768` (management) or a handshake capture (KMIP, intercluster). Never cite 9.16.1 or earlier as PQ-capable.
- Always encrypt cluster peering (`tls-psk`) with a long random passphrase. A PSK is symmetric, so its secrecy protects SnapMirror traffic.
- KMIP to external key managers is the main harvest-now-decrypt-later target. Isolate it, and require hybrid groups on both ONTAP and the KMS when available.
- Enabling SSL FIPS mode on 9.18.1 disables PQC. Choose FIPS or PQ key exchange deliberately, and re-check `security config show` after changes.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification steps, and interim hardening.

## Version-specific guidance

| Version | Reference | What's version-specific |
|---|---|---|
| ONTAP 9.14.1 | `references/versions/9.14.md` | Full support ends 2027-01-31; WAFL reserve reduction for FAS, ONTAP Select KVM reinstatement, OAuth 2.0 for the REST API, S3 on MetroCluster |
| ONTAP 9.15.1 | `references/versions/9.15.md` | SnapMirror active sync symmetric active/active, FlexCache write-back, ONTAP Select cluster expansion |
| ONTAP 9.16.1 | `references/versions/9.16.md` | ARP/AI ransomware detection with no learning period, NVMe namespace space deallocation, IPsec hardware offload |
| ONTAP 9.17.1 | `references/versions/9.17.md` | JIT privilege elevation, Microsoft Entra as SAML IdP, ONTAP Cloud Mediator, ARP/AI for SAN volumes |
| ONTAP 9.18.1 | `references/versions/9.18.md` | mTLS for cluster back-end network, post-quantum algorithm support (scope unverified; see `references/pqc-security.md`), ARP/AI for FlexGroup and default-on |
| ONTAP 9.19.1 | `references/versions/9.19.md` | NFS over TLS 1.3, SnapMirror active sync for NAS, ARP/AI with synchronous replication, AFX 2K |
| ONTAP 9.20.1 | `references/versions/9.20.md` | ARP/AI snapshot policies and new defaults, higher active sync and consistency group limits, FC replication |

## Reference Files

- `references/architecture.md` -- WAFL internals, storage hierarchy, RAID, cluster architecture, multi-protocol, data protection, FabricPool, Trident CSI, StorageGRID
- `references/best-practices.md` -- Volume design, aggregate layout, data protection strategy, performance tuning, Trident for Kubernetes, FlexGroup, FlexClone, FabricPool tiering
- `references/diagnostics.md` -- Performance counters, latency analysis, disk failures, SnapMirror lag, network troubleshooting, key CLI command reference, investigation workflow
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening

## Diagnostic Scripts

Ready-made SSH command bundles (readonly-role admin) in `scripts/`, numbered by investigation order. All read-only.

- `scripts/01-cluster-health.sh` -- Node state, failover readiness, aggregate capacity, health alerts
- `scripts/02-volume-capacity.sh` -- Volume fill levels, snapshot-reserve spill detection
- `scripts/03-network-lif-status.sh` -- LIF placement/home status, port health, failover coverage
- `scripts/04-performance-snapshot.sh` -- 30-second latency/IOPS sample per volume + QoS view

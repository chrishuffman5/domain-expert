---
name: storage-spaces-direct
description: "Windows Storage Spaces Direct (S2D) hyper-converged storage: Software Storage Bus, SBL cache, storage pools, virtual disks, ReFS, CSV, fault domains, RDMA/SMB Direct, Hyper-V integration, nested resiliency, and Azure Local. Use for \"Storage Spaces Direct\", \"S2D\", \"Azure Stack HCI\", \"Azure Local\", \"ReFS\", \"CSV\", \"Cluster Shared Volume\", \"Software Storage Bus\", \"nested resiliency\", \"mirror-accelerated parity\", \"S2D cache\", \"Get-PhysicalDisk\", \"Get-VirtualDisk\", \"HCI Windows\", \"Hyper-V storage\". Do NOT use for general Windows Failover Clustering not involving S2D storage (quorum, CSV without S2D, cluster networking) — that's the `failover-clustering` skill in the `os` plugin."
license: MIT
---

# Storage Spaces Direct

This skill covers Windows Storage Spaces Direct (S2D), the software-defined storage engine in Windows Server Datacenter and Azure Local (formerly Azure Stack HCI), including:

- Software Storage Bus: software-defined storage fabric over Ethernet replacing physical SANs
- Storage Bus Layer (SBL) cache: server-side NVMe/SSD caching for write absorption and read acceleration
- Storage pools: unified pool from all cluster drives (up to 4 PB, 16 nodes)
- Virtual disks: two-way mirror, three-way mirror, mirror-accelerated parity, nested resiliency
- ReFS: recommended filesystem with integrity streams, VHDX acceleration, real-time tiering, dedup (WS2025+)
- CSV: Cluster Shared Volumes unified namespace (`C:\ClusterStorage\`)
- Fault domains: site, rack, chassis, node awareness for data placement
- SMB Direct / RDMA: iWARP and RoCE for low-latency inter-node storage I/O
- Hyper-V integration: hyperconverged VMs, live migration, Storage QoS
- Azure Local (Azure Stack HCI): Azure Arc integration, Lifecycle Manager, cloud-based monitoring
- Performance history (WS2019+): 1-year metric retention via `Get-ClusterPerf`
- Windows Server 2025: thin provisioning, ReFS dedup/compression, campus (rack-level) clusters

For cross-platform storage questions, see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for PowerShell commands, drive/pool/virtual disk health states, repair workflows, event logs, performance counters
   - **Architecture / design** -- Load `references/architecture.md` for full stack layers, SBL cache, pool, virtual disks, ReFS, CSV, fault domains, RDMA, Hyper-V, Azure Local
   - **Best practices** -- Load `references/best-practices.md` for hardware selection, network design, cache configuration, volume sizing, fault domains, monitoring, maintenance

2. **Identify platform** -- Key differences:
   - Windows Server S2D: hyperconverged + converged (SoFS), manual deployment, on-premises
   - Azure Local: S2D is hyperconverged only (1-16 machines), Azure Arc, cloud-managed deployment/updates. Hyperconverged instances can add an external FC/iSCSI SAN; disaggregated (1-64 machines) and multi-rack deployments use SAN storage instead of S2D for workloads

3. **Identify version** -- Feature-gated capabilities:
   - WS2016: core S2D, 1 PB max
   - WS2019: nested resiliency, performance history, 4 PB max, 400 TB/server
   - WS2022: SMB east-west encryption, SMB compression
   - WS2025: thin provisioning, ReFS dedup/compression; campus clusters (Rack Level Nested Mirror) with KB5072033 (2025-12) or later
   - WS2028 Preview (not for production): NVMe-oF initiator (TCP/RDMA, command line only, no multipath), ReFS boot
   - Azure Local: monthly releases named YYMM (solution 12.YYMM.x, OS build 26100). Latest is 2611 as of 2026-12; rack-aware clusters need 2510+

## Support Status (as of 2026-12)

| Release | Status |
|---|---|
| WS2025 | Current LTSC. Mainstream to 2029-11-13, extended to 2034-11-14 |
| WS2022 | Mainstream ended 2026-10. Extended to 2031-10-14 |
| WS2019 | Extended only, to 2029-01-09 |
| WS2016 | Extended support ends **2027-01-12**. ESU available for up to 3 years after; plan migration now |
| Azure Local | Supported only within N-6 released builds (2605 is the oldest when 2611 is latest) |
| Azure Stack HCI 23H2 OS (build 25398) | End of support April 2026 |
| Azure Stack HCI 22H2 | End of support 2025-05-31; upgrade path goes through 23H2 |

## Core Architecture

```
[Networking]      Physical NICs (10 Gbps min; 25 Gbps+ RDMA recommended)
[Clustering]      Windows Failover Cluster
[Storage Bus]     Software Storage Bus (software-defined SAN fabric over Ethernet)
[Cache]           SBL Cache (NVMe/SSD write-back cache for capacity tier)
[Pool]            Single unified storage pool (all drives, all nodes)
[Spaces]          Virtual disks with resiliency (mirror/parity)
[ReFS]            Resilient File System (checksums, VHDX acceleration, tiering)
[CSV]             Cluster Shared Volumes (C:\ClusterStorage\)
[Hyper-V]         VMs on CSV volumes (hyperconverged)
```

### Resiliency Options

| Type | Copies | Efficiency | Min Nodes | Use Case |
|---|---|---|---|---|
| Two-way mirror | 2 | ~50% | 2 | 2-node clusters |
| Three-way mirror | 3 | ~33% | 3 | All-flash performance |
| Mirror-accelerated parity | 1.5-2x | varies | 4+ | General purpose, file servers |
| Nested two-way mirror | 4 | 25% | 2 (exactly) | 2-node max resilience |
| Nested MAP | varies | 35-40% | 2 (exactly) | 2-node balanced |
| Four-copy mirror (RLNM) | 4 | 25% | 4+ in two racks (1+1 uses nested mirror) | WS2025 campus / Azure Local rack-aware |

### SBL Cache Logic

| Media Present | Cache | Capacity |
|---|---|---|
| NVMe + SSD | NVMe | SSD |
| NVMe + HDD | NVMe | HDD |
| SSD + HDD | SSD | HDD |
| All same type | Disabled | All drives |

### Key Limits

| Resource | WS2016 | WS2019+ |
|---|---|---|
| Max pool | 1 PB | 4 PB |
| Max per server | 100 TB | 400 TB |
| Max nodes | 16 | 16 |

Keep to 64 volumes per cluster and 64 TB per volume (Microsoft recommendation; 10 TB when backup uses VSS/Volsnap).

## Critical Rules

- Define fault domains BEFORE enabling S2D — data does not retroactively redistribute
- Run `Test-Cluster` before deployment and after hardware changes
- Use storage maintenance mode before node patching
- All SSDs must have power-loss protection (no consumer SSDs)
- RAID controllers must be in HBA pass-through mode
- Make capacity drives a whole multiple of cache drives (recommendation, for even performance)
- Same number and type of drives in every server; same manufacturer and model (recommended on WS, required on Azure Local)

## Official Vendor Sources
Cite and fetch only these domains for Storage Spaces Direct; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `support.microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-security, https://learn.microsoft.com/en-us/windows-server/get-started/whats-new-in-windows-server-2022, https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, S2D east-west SMB 3.1.1 encryption, live migration, and cluster traffic are symmetric (AES with Kerberos-derived keys), so Shor's algorithm does not apply. SMB over QUIC, Windows Admin Center, and WinRM HTTPS use SChannel, whose hybrid ML-KEM groups (2026 updates) are off by default.

- Always set SMB `EncryptionCiphers` to AES-256-GCM/CCM, cluster `SecurityLevel` 2, and BitLocker `XtsAes256` on CSVs. AES-256 meets CNSA 2.0, and AES-128 does not.
- Always restrict Kerberos to AES-256, and remove RC4/NTLM. SMB session keys are only as strong as the authentication that derives them.
- Enable the SChannel hybrid groups for SMB over QUIC and WAC once tested. Until then, those TLS sessions are harvest-now-decrypt-later exposed.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification steps, and interim hardening.

## Reference Files

- `references/architecture.md` -- Full S2D stack, SBL cache, storage pool, virtual disks, fault domains, SMB Direct/RDMA, ReFS, CSV, Hyper-V integration, Azure Local
- `references/best-practices.md` -- Hardware selection, network design, cache configuration, volume sizing, fault domain planning, Windows Admin Center monitoring, performance tuning, maintenance
- `references/diagnostics.md` -- PowerShell diagnostic commands, drive/pool/virtual disk health states, repair workflows, event log analysis, performance counters, common scenarios
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening

## Diagnostic Scripts

Ready-made PowerShell (run elevated on a cluster node) in `scripts/`, numbered by investigation order. All read-only.

- `scripts/01-pool-and-disk-health.ps1` -- Subsystem, pool, virtual disk, physical disk, health faults
- `scripts/02-repair-jobs-status.ps1` -- Repair/rebalance job progress (the maintenance gate)

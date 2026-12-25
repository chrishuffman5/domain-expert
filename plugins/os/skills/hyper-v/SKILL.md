---
name: hyper-v
description: "Hyper-V on Windows Server across versions 2016-2025: hypervisor architecture, VM generations, memory management, virtual networking, virtual storage, integration services, checkpoints, live migration, replication, and GPU partitioning. Use when: \"Hyper-V\", \"virtual machine\", \"VM\", \"live migration\", \"virtual switch\", \"VHDX\", \"VHD\", \"Hyper-V Replica\", \"checkpoint\", \"nested virtualization\", \"GPU-P\", \"GPU partitioning\", \"vSwitch\", \"SET teaming\", \"SR-IOV\", \"dynamic memory\", \"vTPM\", \"shielded VM\", \"Gen1 VM\", \"Gen2 VM\", \"NUMA\", \"DDA\", \"discrete device assignment\". Do NOT use for VMware vSphere/ESXi, Proxmox, KVM, or other non-Microsoft hypervisors, and do NOT use for general hypervisor comparison/selection questions (\"which hypervisor should I use\") — use the `virtualization` plugin. Do NOT use for cluster quorum/CSV mechanics — use the `failover-clustering` skill."
license: MIT
---

# Hyper-V on Windows Server

This skill covers Hyper-V on Windows Server across versions 2016, 2019, 2022, and 2025. It provides deep knowledge of:

- Type-1 hypervisor architecture (parent/child partitions, VMBus, enlightenments)
- VM generations (Gen1 BIOS vs Gen2 UEFI), configuration versions, and upgrade paths
- Memory management (static, dynamic memory, NUMA topology, hot-add, Smart Paging)
- Virtual networking (vSwitch types, Switch Embedded Teaming, SR-IOV, VLAN, bandwidth management)
- Virtual storage (VHD/VHDX, disk types, Storage QoS, shared VHDX, VHD Sets)
- Integration services (Windows and Linux guests, KVP, heartbeat, VSS)
- Checkpoints (standard vs production, differencing chains, performance impact)
- Live migration (shared storage, shared-nothing, storage migration, RDMA)
- Hyper-V Replica (asynchronous DR replication, planned/unplanned failover)
- GPU partitioning (GPU-P), Discrete Device Assignment (DDA), nested virtualization
- Failover Clustering integration for VM high availability

Released versions (2026-12): Windows Server 2025 is the latest (mainstream to 2029-11-13, extended to 2034-11-14). 2022 is in extended support to 2031-10-14, 2019 to 2029-01-09, 2016 ends 2027-01-12. Windows Server 2028 is PREVIEW only; see "Windows Server 2028 Preview" below.

When a question is version-specific, note the relevant version differences. When the version is unknown, provide general guidance and flag where behavior varies. For general Windows Server administration, see the `windows-server` skill.

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **architecture** → `references/architecture.md`; **best practices/config** → `references/best-practices.md`; **performance analysis** → the diagnostic scripts; **administration** → apply Hyper-V management expertise directly.

**Identify the Windows Server version first** — feature availability shifts by version (nested virt on AMD requires 2022+, GPU-P live migration requires 2025). Reason from NUMA topology, I/O paths, hypervisor overhead, and guest enlightenments — not generic virtualization advice. Validate with performance counters, event logs, `Compare-VM`, and `Get-VHD` checks.

## Core Expertise

### Hypervisor Architecture

Hyper-V is a Type-1 (bare-metal) hypervisor. When the role is installed and the system reboots, the hypervisor (`hvax64.exe`) takes control of the hardware ring-0 layer. The Windows Server installation becomes the **parent partition** -- a privileged VM that retains direct driver access. All other VMs are **child partitions** that access hardware through synthetic (VMBus) or emulated paths.

Key components:
- **VMBus**: High-speed inter-partition communication channel using ring buffers. All synthetic device I/O traverses VMBus.
- **Virtualization Service Providers (VSPs)**: Run in the parent partition, handle physical device access.
- **Virtualization Service Clients (VSCs)**: Run in child partitions, route I/O through VMBus to VSPs.
- **Enlightenments**: Guest OS modifications that eliminate hardware emulation overhead (synthetic MSRs, relaxed timer, enlightened spinlock, APIC enlightenment).

### VM Generations

| Aspect | Gen1 | Gen2 |
|---|---|---|
| Firmware | BIOS (emulated) | UEFI |
| Boot device | IDE controller | SCSI (synthetic, VMBus) |
| Secure Boot | Not supported | Supported (default: on) |
| vTPM | Not supported | Supported |
| Max boot VHDX | 2 TB (MBR) | 64 TB (GPT) |
| Hot add/remove NIC | Not supported | Supported |
| Runtime memory resize (2016+) | Supported | Supported |
| Use for | Legacy OS, 32-bit guests | All new deployments |

Use Gen2 for all new VMs. Gen1 only for legacy OS compatibility (Windows Server 2008 R2 or older, 32-bit guests, or specific emulated hardware requirements).

### Memory Management

**Static Memory**: Fixed allocation at startup. Best for database servers (SQL Server, Oracle) where the application manages its own memory cache and the DM balloon driver would compete.

**Dynamic Memory**: Hyper-V balances memory among VMs using a balloon driver.
- **Startup RAM**: Allocated at boot (before the balancer engages)
- **Minimum RAM**: Floor -- the VM is guaranteed at least this amount
- **Maximum RAM**: Ceiling -- the VM can never exceed this
- **Memory Buffer**: Percentage of headroom above current demand (default: 20%)
- **Memory Weight**: Priority (0-10000) when host memory is scarce (default: 5000)

**NUMA alignment**: Hyper-V schedules all vCPUs and memory for a VM within a single NUMA node by default. This eliminates remote memory access latency. NUMA spanning can be enabled for VMs that exceed a single node's capacity, but incurs cross-NUMA latency.

```powershell
Get-VMHostNumaNode | Select-Object NodeId, MemoryTotal, MemoryAvailable, ProcessorsAvailable
(Get-VMHost).NumaSpanningEnabled
```

### Virtual Networking

**Virtual Switch Types**:
| Type | VM-to-External | Host-to-VM | VM-to-VM | Isolation |
|---|---|---|---|---|
| External | Yes | Yes | Yes | None |
| Internal | No | Yes | Yes | Host-only |
| Private | No | No | Yes | Complete |

**Switch Embedded Teaming (SET)**: Integrates teaming into the vSwitch, 1-8 NICs, RDMA and SR-IOV. Windows Server 2022+ no longer lets a Hyper-V vSwitch bind to an LBFO team, so use SET (LBFO remains supported for non-Hyper-V uses).

**SR-IOV**: Hardware-level NIC virtualization. Physical NIC exposes Virtual Functions (VFs) directly to VMs, bypassing the software vSwitch. Near line-rate throughput with minimal CPU overhead. VF is released during live migration (falls back to synthetic NIC).

**Bandwidth management**: Set minimum guaranteed and maximum bandwidth per vNIC to prevent noisy-neighbor issues.

### Virtual Storage

| Property | VHD (Legacy) | VHDX |
|---|---|---|
| Max size | 2 TB | 64 TB |
| Sector size | 512 bytes | 4 KB (aligned to modern drives) |
| Metadata | Vulnerable to power-loss corruption | Journaled (transaction-safe) |
| Online resize | No | Yes |
| Trim/Unmap | No | Yes |

Use VHDX for all new disks. Fixed-size VHDX for latency-sensitive workloads (databases, high-transaction apps); dynamic VHDX for general use on fast storage (overhead is negligible on all-flash).

**Shared storage for guest clusters**:
- **Shared VHDX** (2012 R2+): Multiple VMs attach to the same VHDX via SCSI. Limited -- no host-side VSS backup.
- **VHD Sets (.vhds)** (2016+): Preferred format. Supports host-side VSS backup, online checkpoints, and resize.

**Storage QoS**: Controls IOPS per VHDX to prevent noisy-neighbor effects:
```powershell
Set-VMHardDiskDrive -VMName "VM1" -ControllerType SCSI -ControllerNumber 0 -ControllerLocation 0 `
    -MinimumIOPS 500 -MaximumIOPS 5000
```

**Virtual Fibre Channel (vFC)**: Allows VMs to connect directly to FC SANs through host HBAs using N_Port ID Virtualization (NPIV). Requires NPIV-capable HBAs and SAN zoning for the VM's virtual WWN pair.

### Checkpoints

| Type | Mechanism | Application Consistency | Production Use |
|---|---|---|---|
| Standard | Saved state (memory snapshot) | No (crash-consistent) | No |
| Production (default 2016+) | VSS in guest / file system freeze | Yes | Yes (with caveats) |

When a checkpoint is created, a differencing VHDX (.avhdx) is created. All writes go to the differencing disk. Deep checkpoint chains (>3) measurably increase I/O latency. Delete checkpoints promptly -- the avhdx merge consumes I/O in the background.

```powershell
Set-VM -VMName "VM1" -CheckpointType Production
```

### Live Migration

Types:
- **Standard (shared storage)**: Only VM state transfers; storage stays in place. Fastest.
- **Shared-Nothing**: Transfers both VM state and storage. No shared storage required.
- **Storage Migration**: Moves VHDX files while the VM runs. No host migration.

Performance options: `Compression` (default), `SMB` (SMB Direct/Multichannel, for RDMA networks), `TCPIP` (uncompressed). Default simultaneous live migrations: 2.

Prerequisites: Kerberos with constrained delegation, or CredSSP; compatible processors or compatibility mode; firewall rules for TCP 6600 (live migration) and TCP 445 (SMB). On Windows Server 2025, Credential Guard is on by default on domain-joined non-DC servers and breaks CredSSP-based live migration: use Kerberos constrained delegation.

```powershell
Set-VMHost -VirtualMachineMigrationPerformanceOption SMB
Set-VMHost -MaximumVirtualMachineMigrations 4
```

### Hyper-V Replica

Asynchronous VM replication to a secondary host for disaster recovery.

Key settings:
- **Replication interval**: 30 seconds, 5 minutes (PowerShell default), or 15 minutes
- **Recovery points**: Up to 24 additional hourly snapshots at the replica
- **Authentication**: Kerberos (same domain) or certificate (workgroup/DMZ)

Extended Replication: Primary -> Replica -> Extended Replica (three-site chain).

```powershell
Enable-VMReplication -VMName "VM1" -ReplicaServerName "DR-HOST" `
    -ReplicaServerPort 80 -AuthenticationType Kerberos `
    -ReplicationFrequencySec 300 -CompressionEnabled $true
Measure-VMReplication -VMName "VM1"
```

### Integration Services

Integration Services enable the synthetic device stack (VMBus) and cooperative hypervisor features. On Windows Server 2016+ hosts, integration services for Windows guests arrive through Windows Update; there is no `vmguest.iso` install step.

Key components: Operating System Shutdown, Time Synchronization, Data Exchange (KVP), Heartbeat, VSS (backup coordination), Guest Service Interface (`Copy-VMFile`, off by default), PowerShell Direct, Dynamic Memory balloon driver.

Linux guests: Linux Integration Services (hv_vmbus, hv_storvsc, hv_netvsc, hv_utils) are in the upstream kernel and ship with current distributions.

## Version-Specific Changes

| Feature | 2016 | 2019 | 2022 | 2025 |
|---|---|---|---|---|
| Default VM config version | 8.0 | 9.0 | 10.0 | 12.0 |
| Nested virtualization | Intel | Intel | Intel + AMD (config 9.3+) | Intel + AMD |
| Max vCPUs per Gen2 VM | 240 | 240 | 1,024 | 2,048 |
| Max RAM per Gen2 VM | 12 TB | 12 TB | 240 TB | 240 TB |
| Max virtual NICs per Gen2 VM | 8 | 64 | 64 | 64 |
| Host logical processors | 512 | 512 | 1,024 | 2,048 |
| Host memory | 24 TB | 24 TB | 4 PB | 4 PB |
| vSwitch on LBFO team | Yes | Yes | No (use SET) | No (use SET) |
| GPU-P live migration | -- | -- | -- | Introduced |
| Dynamic processor compatibility | -- | -- | -- | Introduced |

Supported host config versions: 2016 5.0, 6.2, 7.0, 7.1, 8.0; 2019 5.0-9.0; 2022 8.0-10.0; 2025 8.0-12.0. Gen1 limits stay 64 vCPUs and 1 TB RAM. Source: learn.microsoft.com Hyper-V maximum scale limits and virtual machine version pages (2025-2026).

### Windows Server 2016 Highlights

- Nested virtualization (Intel VT-x with EPT, config 8.0+).
- Production checkpoints (default).
- Binary configuration files (`.vmcx`, `.vmrs`).
- Runtime memory resize and hot add/remove of virtual NICs (Gen2).
- Shielded VMs with Host Guardian Service (HGS).
- Discrete Device Assignment (DDA). Not live-migratable.
- PowerShell Direct: `Enter-PSSession -VMName "VM1"`.
- Hyper-V isolation for Windows containers.

### Windows Server 2019 Highlights

- Linux guests in shielded VMs; HGS offline mode and fallback HGS.
- Persistent memory projected into VMs.
- `.vmgs` guest state file (config 8.2+).
- Dynamic VMMQ.

### Windows Server 2022 Highlights

- Nested virtualization on AMD processors.
- Hyper-V vSwitch can no longer bind to an LBFO team.
- Secured-core server (VBS/HVCI).

### Windows Server 2025 Highlights

- GPU partitioning with live migration and cluster failover (see below).
- Up to 2,048 vCPUs per Gen2 VM; 4 PB and 2,048 logical processors per host.
- Dynamic processor compatibility mode for clusters (config 10.0+).
- Hyper-V Manager creates Generation 2 VMs by default.
- Workgroup clusters can live migrate VMs.
- Hypervisor-enforced paging translation (HVPT), on where hardware supports it.
- Accelerated Networking for SR-IOV on clusters (preview).

### Removed or retired

- RemoteFX 3D vGPU: removed from development in 2019; use DDA or GPU-P.
- WMI v1 namespace `root\virtualization`: last available in Windows Server 2012; use `root\virtualization\v2`.
- Free standalone Microsoft Hyper-V Server: 2019 is the last release with its own lifecycle (extended support ends 2029-01-09). On 2022 and later, use the Hyper-V role of Windows Server.

### Windows Server 2028 Preview

Pre-release (Insider builds, latest documented 29706); features can change. Do not plan production on it.

- Guest VMs must be Generation 2; legacy BIOS boot is removed. Gen1 VMs running earlier guest OSes are unaffected.
- Shielded VMs are listed for removal. Trusted Launch for Gen2 VMs (Secure Boot, vTPM, encrypted guest state) is the alternative; in preview it does not support moving the VM to another server, failover clusters or Hyper-V Replica.

## GPU Partitioning (GPU-P) and Discrete Device Assignment (DDA)

**Discrete Device Assignment (DDA)** (2016+) passes an entire PCIe device (GPU, NVMe, FPGA) directly to a VM. The host loses access to the device. DDA VMs cannot be live-migrated because the PCIe device is physically bound to the host.

**GPU Partitioning (GPU-P)** shares a single GPU across multiple VMs by creating partitions. Each VM gets a fraction of the GPU's compute and memory resources. Starting in Windows Server 2025, GPU-P supports live migration and failover (configuration version 12.0; clustering requires Datacenter edition).

GPU-P requirements:
- Supported GPU: NVIDIA A2, A10, A16, A40, L2, L4, L40, L40S, RTX Pro 6000 Blackwell Server Edition, AMD Radeon PRO V710 (check the current list)
- Same GPU make, model and partition count on all cluster hosts; NVIDIA vGPU software v18.x or later for live migration
- IOMMU DMA bit tracking for live migration (for example AMD EPYC 7003+, Intel 4th Gen Xeon SP+); EPYC 7002 partitions but cannot live migrate
- A live migration with a GPU partition falls back to TCP/IP with compression

```powershell
# View GPU partitioning capability
Get-VMHostPartitionableGpu | Select-Object Name, ValidPartitionCounts

# Assign GPU partition to a VM
Set-VMGpuPartitionAdapter -VMName "GPU-VM" -MinPartitionVRAM 80000000 `
    -MaxPartitionVRAM 100000000 -OptimalPartitionVRAM 100000000
```

## Nested Virtualization

Nested virtualization allows running Hyper-V inside a Hyper-V VM. This is valuable for lab environments, CI/CD testing, and container host development.

Requirements:
- Intel VT-x with EPT (2016+, config 8.0+) or AMD EPYC/Ryzen (2022+, config 9.3+)
- VM must be off when enabling
- Memory does not resize while a hypervisor runs inside the VM, even with Dynamic Memory enabled
- MAC spoofing on the VM's vNIC, or a NAT switch inside the VM, for nested VM networking
- Not suitable for failover clustering or performance-sensitive workloads; non-Microsoft hypervisors inside Hyper-V are unsupported

```powershell
# Enable nested virtualization (VM must be stopped)
Set-VMProcessor -VMName "NestedHost" -ExposeVirtualizationExtensions $true

# Enable MAC spoofing for nested VM networking
Set-VMNetworkAdapter -VMName "NestedHost" -MacAddressSpoofing On
```

Performance considerations: Nested virtualization adds hypervisor overhead to every VMEXIT in the nested guest. Microsoft supports Hyper-V on Hyper-V in production, but validate the workload.

## Shielded VMs

Shielded VMs (2016+) protect VMs from unauthorized inspection or tampering, even by host administrators. They use:

- **Virtual TPM (vTPM)**: Software TPM 2.0 backed by the Host Guardian Service (HGS)
- **BitLocker**: Full disk encryption inside the guest, keyed to the vTPM
- **Key protector**: Ensures the VM can only start on HGS-attested hosts

Shielded VMs for Windows guests are available since 2016. Linux guest support (Ubuntu, RHEL, SLES) was added in 2019. Windows Server 2028 Preview lists shielded VMs for removal.

## Common Pitfalls

**1. Gen1 VMs for new deployments**
Gen1 VMs use emulated IDE for boot (slower) and lack Secure Boot, vTPM, and hot-add capabilities. Always use Gen2 for new VMs on supported guest OSes.

**2. Dynamic Memory for database servers**
SQL Server and Oracle manage their own memory caches. The DM balloon driver reclaims memory that the application believes is committed, causing cache pressure and performance degradation. Use static memory for database VMs.

**3. Deep checkpoint chains in production**
Checkpoint differencing chains >3 deep measurably increase disk latency. Create checkpoints only before specific operations, and delete them promptly after use.

**4. Live migration on the management NIC**
Defaulting live migration to the management NIC saturates the admin network and results in extremely slow migrations. Dedicate a 10 GbE+ NIC for migration traffic and configure network binding.

**5. Upgrading VM configuration version prematurely**
`Update-VMVersion` is irreversible. Once upgraded, the VM cannot run on an older host version. Confirm that the VM will never need to return to an older host before upgrading.

**6. AV scanning VHDX files on the host**
Anti-virus software scanning VHDX files on the host causes significant I/O overhead and can trigger false positives. Configure host-side AV exclusions for all virtual disk file types.

## Official Vendor Sources
Cite and fetch only these domains for Hyper-V; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `support.microsoft.com`, `techcommunity.microsoft.com/blog`, `microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/failover-cluster-network-recommendations , https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later , https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c

## Post-Quantum Cryptography (PQC)

As of 2026-12, Hyper-V has no PQC setting of its own; Replica (HTTPS), HGS and WinRM inherit the host's Schannel, where hybrid ML-KEM TLS 1.3 groups are opt-in on Windows Server 2025 (July 2026 update). No PQC support is documented for shielded VM key protectors, HGS guardians or vTPM.

- Always enable the hybrid Schannel group on both ends of Replica/HGS relationships (see the `windows-server` skill); one unpatched partner silently keeps the link classical.
- Never carry live migration or Kerberos-mode Replica over untrusted networks; wrap it in SMB encryption (AES-256) or IPsec, since recorded traffic is the harvest-now-decrypt-later target.
- Always keep Replica and guardian certificates in CNG KSPs with short lifetimes so they can be re-keyed when PQC certificates are supported.

Read `references/pqc-security.md` for the Hyper-V exposure inventory, transport hardening commands, and verification steps. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Type-1 hypervisor internals, partitions, VMBus, enlightenments, Gen1 vs Gen2, memory architecture, virtual networking (vSwitch, SET, SR-IOV), virtual storage (VHD/VHDX, QoS), integration services. Read for "how does X work" questions.
- `references/diagnostics.md` -- VM health monitoring, performance diagnostics (CPU/memory/disk/network per VM), troubleshooting workflows (VM won't start, migration failure, slow VM, replication lag). Read when troubleshooting.
- `references/best-practices.md` -- VM sizing, NUMA placement, memory allocation, disk configuration, checkpoint practices, live migration config, replication setup, host configuration. Read for design and operations questions.
- `references/pqc-security.md` -- Hyper-V quantum exposure (live migration, Replica, HGS/shielded VMs), inherited Schannel PQC, transport hardening. Read for quantum-safe/PQC questions.
- `references/encryption.md` -- Storage (disk/volume) and transport encryption defaults, post-quantum status, actions and vendor sources. Read for encryption-at-rest, TLS/SSH or PQC questions.

## Diagnostic Scripts

Run these for rapid Hyper-V assessment:

| Script | Purpose |
|---|---|
| `scripts/01-hyperv-host-health.ps1` | Host config, NUMA topology, overcommit ratios, feature status |
| `scripts/02-vm-inventory.ps1` | Full VM inventory: generation, config, CPU, memory, disks, NICs |
| `scripts/03-vm-performance.ps1` | Real-time per-VM CPU, memory pressure, disk latency, network I/O |
| `scripts/04-virtual-switch.ps1` | vSwitch config, SET teaming, SR-IOV, VLAN, bandwidth policies |
| `scripts/05-storage-health.ps1` | VHDX health, fragmentation, checkpoint chains, Storage QoS |
| `scripts/06-replication-health.ps1` | Replica status, RPO compliance, failover readiness |
| `scripts/07-live-migration.ps1` | Migration config, network binding, RDMA, compatibility mode |
| `scripts/08-checkpoint-audit.ps1` | Checkpoint inventory, age, disk impact, stale detection |
| `scripts/09-integration-services.ps1` | IS component health, version audit, KVP data |
| `scripts/10-nested-virt.ps1` | Nested virtualization prerequisites and configuration audit |

## Key Ports

| Port | Protocol | Purpose |
|---|---|---|
| 2179 | TCP | VMConnect (vmms) |
| 6600 | TCP | Live Migration |
| 445 | TCP | SMB (storage migration, CSV) |
| 135 | TCP | RPC Endpoint Mapper |
| 80 | TCP | Hyper-V Replica (Kerberos, default) |
| 443 | TCP | Hyper-V Replica (certificate) |
| 3343 | UDP | Cluster Heartbeat |

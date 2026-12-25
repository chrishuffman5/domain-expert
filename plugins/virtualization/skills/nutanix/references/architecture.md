# Nutanix AHV Architecture Reference

## Node Architecture

Each Nutanix node runs three software layers: the AHV hypervisor (KVM/QEMU + OVS), the Controller VM (CVM) for storage services, and user VMs. This hyperconverged model removes the need for a separate SAN or NAS. NCI also supports external arrays: Pure Storage FlashArray over NVMe/TCP (from 7.5) and Dell PowerStore (from 7.6). With external storage, the DSF sections below do not apply to data on the array.

### AHV Hypervisor Layer

AHV is KVM/QEMU plus a Nutanix management layer. Unlike raw KVM, AHV bundles storage (DSF), networking (OVS), and orchestration (Prism/Acropolis) into a single integrated platform. The hypervisor is intentionally thin -- it runs the KVM kernel module, QEMU for device emulation, and OVS for networking. All storage intelligence lives in the CVM.

### Controller VM (CVM)

Each AHV host runs exactly one CVM. The CVM is a dedicated VM with reserved CPU and memory (typically 8-12 vCPUs, 32-48 GB RAM on production nodes) that user VMs cannot consume.

The CVM handles all storage I/O. On AHV, VM disks are presented as SCSI devices and I/O goes over iSCSI to the local CVM through a redirector, which switches to another CVM if the local one is down. Frodo (AHV Turbo) handles this path with multiple queues and is on by default. The CVM manages actual disk access via the Distributed Storage Fabric.

### CVM Service Stack

| Service | Role |
|---------|------|
| Stargate | Data I/O engine -- reads, writes, erasure coding, compression, deduplication |
| Cassandra | Metadata store -- distributed key-value ring for DSF block maps |
| Zookeeper | Cluster coordination -- leader election, configuration consistency |
| Curator | Background tasks -- garbage collection, rebalancing, EC scheduling, tiering |
| Acropolis | VM lifecycle management -- interfaces with KVM/QEMU on the AHV host |
| Genesis | Process manager -- starts/stops services, handles rolling upgrades |
| Prism | Web UI and REST API server (Prism Element on each cluster) |

All services run as processes within the CVM. Monitor with `genesis status`. Restart individual services with `genesis restart <service_name>`.

---

## Distributed Storage Fabric (DSF)

### Data Locality

AHV places VM data on the same node where the VM runs. Write path: data goes to local CVM storage first, then replicates to one or more remote CVMs (depending on RF). Read path: served locally without crossing the network.

Data locality is disrupted by VM migration. After migration, the VM reads from the previous host's storage over the network. Curator background processes re-converge data to the new host over time.

### Replication Factor

| RF | Copies | Node Failures Tolerated | Minimum Nodes |
|----|--------|------------------------|---------------|
| RF2 | 2 | 1 | 3 |
| RF3 | 3 | 2 | 5 (recommended) |

RF is set per storage container. RF3 writes three copies instead of two (about 1.5x the write I/O of RF2) and consumes 3x raw capacity. Use RF3 for production databases and critical workloads where a second failure during rebuild would be catastrophic.

### Storage Tiers

| Tier | Media | Role |
|------|-------|------|
| P0 | NVMe / SSD | Hot data -- random I/O, active working set |
| P1 | HDD | Cold data -- sequential access, bulk storage |
| P2 | S3-compatible | Archive -- Intelligent Tiering extension |

Curator promotes and demotes data between tiers based on access frequency. The hot tier should hold at least 20% of the active working set.

### Data Efficiency

| Feature | Behavior |
|---------|----------|
| Inline compression | LZ4 (fast, default) or ZSTD (high ratio) applied on first write |
| Post-process dedup | Fingerprints computed inline; dedup map applied post-process by Curator |
| Erasure Coding (EC-X) | Background re-encoding of cold data (e.g., 4+2 parity across 6 nodes) |
| Zero detection | All-zero blocks skipped entirely -- never written to disk |
| Snapshots | Redirect-on-write (ROW) -- instantaneous, no data copy overhead |
| Clones | Space-efficient linked clones via block map sharing |

EC-X reduces capacity overhead from 2x (RF2) to approximately 1.25-1.5x for cold data. It runs as a low-priority Curator background task and does not affect write performance.

### Storage Containers

Containers are logical storage pools within a cluster. Each container has independent settings for RF, compression, dedup, and erasure coding. VMs are assigned to containers.

```bash
ncli ctr create name=prod-data sp-name=<storage-pool>
# Set RF, compression, dedup and erasure coding in Prism, or list options with: ncli ctr edit help=true
```

---

## Networking

### Open vSwitch (OVS)

AHV uses OVS as its virtual switch. The default bridge is `br0`. Physical NICs are bonded and uplinked into OVS bridges. VM NICs connect via tap interfaces.

Bond modes: `active-backup` (failover), `balance-slb` (MAC hash load balancing), `LACP` (802.3ad with upstream switch cooperation).

### Networks and IPAM

An AHV network maps a VLAN ID to an OVS port group. Networks optionally include Prism-managed IPAM with IP pools, gateway, and DNS settings. VMs connect NICs to named networks.

### Flow Network Security (Prism Central)

Flow Network Security (often called Flow microsegmentation) provides stateful L4 microsegmentation enforced at the hypervisor vNIC level via OVS flow rules. No separate appliance required.

- **Security policies** -- Allow/deny rules by port, protocol, source/destination category
- **Categories** -- Tag-based VM grouping (not subnet-based)
- **App-centric model** -- Policies written in terms of tiers (web, app, db)
- **Quarantine mode** -- Instant VM isolation for forensics or remediation
- Policies follow VMs across host migrations

### VPCs (Overlay Networking)

Flow Virtual Networking provides VPCs: Geneve-encapsulated overlays managed from Prism Central through an OVN-based network controller. VXLAN is used only by VTEP gateways that extend a subnet to outside networks. Each VPC has its own private IP space. External connectivity uses floating IPs or VPN attachments through virtual routers.

---

## Data Protection

### Protection Domains (Prism Element)

A Protection Domain is a named consistency group of VMs and volume groups that are snapshotted and replicated together.

| Mode | RPO | Mechanism |
|------|-----|-----------|
| Async DR | 1 hour minimum | Scheduled snapshot replication to remote cluster |
| NearSync | 1 minute minimum [UNVERIFIED]; used automatically at 15 minutes or less | Lightweight snapshots (LWS) held in the OpLog |
| Metro Availability | 0 (synchronous) | Synchronous write commit at both sites |

### NearSync

Uses lightweight snapshots (LWS) stored entirely in the OpLog, plus an hourly vDisk snapshot. It starts automatically when the schedule is 15 minutes or less. Replication must keep up: if a transfer takes longer than 60 minutes, the system falls back to vDisk snapshots until it catches up. Suits WAN links whose latency is too high for Metro.

### Metro Availability

Synchronous replication across two clusters (under 5 ms RTT recommended). Both sites maintain RF2. A witness VM (or Prism Central) arbitrates split-brain. Failover can be automatic (witness-triggered) or manual.

### Nutanix Disaster Recovery (formerly Leap, Prism Central)

Policy-driven DR: categories select the VMs, protection policies set RPO and retention, and recovery plans run the failover. Prefer it to Protection Domains for new deployments. It orchestrates failover and failback across sites:
- **Recovery Plans** -- Ordered VM boot sequences with network mapping between source and target
- **One-click failover/failback** -- Prism Central drives the full sequence
- **Test failover** -- Non-disruptive DR test in isolated network bubble
- **Runbook automation** -- Pre/post-failover scripts via Self-Service (Calm) integration

---

## Prism Management Planes

### Prism Element (PE)

Embedded in CVMs. Exposed at the cluster virtual IP on port 9440. Manages single-cluster operations: VM lifecycle, storage containers, networking, protection domains, alerts.

API: v2 REST API (deprecated; see API versions below).

### Prism Central (PC)

Separate scale-out VM deployment for multi-cluster management. Adds:
- Flow Network Security and Flow Virtual Networking
- Self-Service automation (formerly Calm)
- Nutanix Kubernetes Platform (NKP; replaced Karbon/NKE)
- Multi-cluster analytics and capacity planning
- Disaster recovery orchestration
- Categories and cross-cluster policies

### API Versions

| API | Status |
|---|---|
| **v4** | Current. GA since pc.2024.3 / AOS 7.0. Consistent across products, with official SDKs. Use for all new work |
| v3 (intent-based) | Legacy. GET the spec, change the `spec` block, PUT the whole object back with `metadata` unchanged |
| v2 / v1 / v0.8 | Deprecated |

v0.8 through v3 become unsupported with the AOS and Prism Central release planned for Q4 2027. v4 updates require the current `ETag` in an `If-Match` header, so read an object before changing it.

Source: https://www.nutanix.dev/api-versions/ (fetched 2026-12-25)

### Key Internal Ports

| Port | Service |
|------|---------|
| 9440 | Prism Element/Central HTTPS |
| 2010 | Acropolis (CVM to AHV host) |
| 3261 | iSCSI redirector (AHV host to CVM) |
| 8776 | Inter-CVM DSF replication |
| 2009 | Stargate HTTP stats (diagnostics) |

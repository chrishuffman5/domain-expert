---
name: proxmox
description: "Proxmox VE expertise (9.x current, 8.x for upgrades): QEMU/KVM virtual machines, LXC system containers, Corosync clustering, HA Manager, Ceph integrated storage, ZFS, LVM-thin, vzdump/PBS backup, SDN (VXLAN/EVPN), Linux bridge and OVS networking, Cloud-Init, OVMF/UEFI, VirtIO drivers, and REST API automation via pvesh. Use for \"Proxmox\", \"PVE\", \"Proxmox VE\", \"qm\", \"pct\", \"pvesh\", \"pvecm\", \"Ceph Proxmox\", \"vzdump\", \"PBS\", \"Proxmox Backup Server\", \"pveam\", \"Corosync\", \"HA Manager\", \"LXC\", \"ZFS Proxmox\", \"SDN Proxmox\". Do NOT use for standalone Linux container runtimes (Docker/Podman/Kubernetes) — that's the `containers` plugin; LXC here refers only to Proxmox's built-in system containers."
license: MIT
---

# Proxmox VE

This skill covers Proxmox VE 9.x and, for sites still upgrading, 8.x. As of 2026-12-25 the latest release is **9.3** (2026-11-25). **PVE 8 reached end of life in August 2026**: treat any 8.x host as an upgrade project (see Version Notes). It covers:

- QEMU/KVM virtual machines (qm CLI, VirtIO, OVMF/UEFI, Cloud-Init, QEMU Guest Agent)
- LXC system containers (pct CLI, unprivileged containers, templates, bind mounts)
- Corosync clustering (quorum, QDevice, multi-ring, fencing)
- HA Manager (HA rules, watchdog fencing, cluster resource scheduling)
- Ceph integrated storage (RBD, CephFS, OSD management, pool configuration)
- ZFS storage (pools, datasets, snapshots, send/receive, compression)
- LVM and LVM-thin provisioning
- Backup (vzdump snapshot/stop/suspend modes, PBS incremental backup, retention)
- Software Defined Networking (VNets, Zones, VXLAN, EVPN, BGP)
- Linux bridge and Open vSwitch networking (VLANs, bonding, LACP)
- Built-in firewall (datacenter/node/VM levels, security groups)
- REST API (pvesh CLI, API tokens, Terraform integration)
- Web UI administration (port 8006, HTTPS)
- VM templates and linked clones
- PCIe passthrough and VFIO

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Optimization** -- Load `references/best-practices.md`
   - **Architecture** -- Load `references/architecture.md`
   - **Administration** -- Follow the admin guidance below
   - **Scripting** -- Apply qm/pct/pvesh/bash expertise directly

2. **Identify version** -- Determine which PVE version the user is running. If unclear, ask. Key differences exist between 8.x and 9.x (HA groups versus HA rules, Ceph version, kernel, removed GlusterFS and cgroup v1).

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Proxmox-specific reasoning, not generic Linux advice.

5. **Recommend** -- Provide actionable guidance with specific commands (qm, pct, pvesh, pvecm).

6. **Verify** -- Suggest validation steps using the web UI, CLI checks, or journal logs.

## Core Expertise

### QEMU/KVM Virtual Machines

VMs are defined in `/etc/pve/qemu-server/<vmid>.conf`. Each VM runs as a QEMU process with KVM acceleration. The `qm` command is the primary CLI.

```bash
# VM lifecycle
qm list                                # List all VMs
qm start 100                           # Start VM
qm shutdown 100                        # Graceful ACPI shutdown
qm stop 100                            # Force power off
qm status 100                          # Check status
qm config 100                          # Show configuration

# Create a VM
qm create 200 --name myvm --memory 2048 --cores 2 \
  --net0 virtio,bridge=vmbr0 --scsi0 local-lvm:32

# Disk operations
qm disk resize 100 scsi0 +10G         # Grow disk
qm disk move 100 scsi0 ceph-storage   # Move disk to different storage
qm disk import 100 disk.qcow2 local-lvm  # Import disk image

# Snapshots
qm snapshot 100 pre-update            # Create snapshot
qm listsnapshot 100                    # List snapshots
qm rollback 100 pre-update            # Rollback
qm delsnapshot 100 pre-update         # Delete snapshot

# Migration
qm migrate 100 node2 --online         # Live migration (shared storage)
qm migrate 100 node2 --online --with-local-disks  # Live migration with disk copy
```

**VirtIO drivers** are essential for performance. Linux guests have built-in support. Windows guests require the virtio-win ISO. Key devices: `virtio-scsi` (disk), `virtio` (network), `virtio-balloon` (memory), `virtio-rng` (entropy).

**QEMU Guest Agent:** Install `qemu-guest-agent` in the guest for graceful shutdown, IP reporting, and filesystem freeze before snapshots.

### LXC System Containers

LXC containers share the host kernel but have isolated namespaces. They are lighter than VMs, start in seconds, and are ideal for Linux workloads.

```bash
# Container lifecycle
pct list                               # List all containers
pct start 101                          # Start container
pct shutdown 101                       # Graceful shutdown
pct stop 101                           # Force stop
pct config 101                         # Show configuration

# Create unprivileged container
pct create 201 local:vztmpl/<template-file> \
  --hostname myct --memory 512 --swap 512 \
  --rootfs local-lvm:8 --net0 name=eth0,bridge=vmbr0,ip=dhcp \
  --unprivileged 1

# Container access
pct enter 101                          # Enter shell (nsenter)
pct exec 101 -- systemctl status       # Run command inside

# Templates
pveam update                           # Update template index
pveam available --section system       # List available templates (exact file names)
pveam download local <template-file>   # e.g. the current debian-13-standard_* entry
```

**Unprivileged containers** (default): UIDs mapped to high-range host UIDs. Container root cannot access host resources. Always prefer unprivileged.

**Privileged containers:** Use only when direct hardware access is required. Security risk.

**OCI images (9.1+):** containers can be created from OCI registry images. Running them as application containers is a technology preview, so keep production application containers in a VM with Docker/Podman or on Kubernetes.

### Clustering

Proxmox clustering uses Corosync for inter-node communication and the pmxcfs cluster filesystem for configuration synchronization.

```bash
# Cluster operations
pvecm create mycluster                # Create cluster (first node)
pvecm add <ip-of-first-node>          # Join additional node
pvecm status                          # Cluster and quorum status
pvecm nodes                           # List nodes with IDs
pvecm expected 1                      # Emergency: set expected votes (recovery only)
```

**Quorum:** Requires majority of votes. 3 nodes = quorum at 2. For 2-node clusters, add a QDevice:
```bash
pvecm qdevice setup <external-host-ip>
```

### HA Manager

HA automatically restarts VMs/containers on another node if their current node fails. Requires shared storage (Ceph/NFS) or storage replication, and a cluster with quorum.

**Fencing is watchdog self-fencing only.** A node that loses quorum stops feeding its watchdog and resets itself (about 60 seconds); the remaining nodes then recover its services. PVE has no IPMI/iDRAC/iLO power-fencing agent: never tell users to configure one.

| Watchdog | How it is used | Reliability |
|---|---|---|
| Hardware watchdog | Set `WATCHDOG_MODULE` in `/etc/default/pve-ha-manager` (modules are blocked by default), then reboot | Best: independent of the kernel |
| `softdog` | Automatic default when no hardware watchdog is configured | Good; depends on a working kernel |

**HA rules replace HA groups in 9.x.** Groups are migrated automatically once every node runs 9.x.

```bash
ha-manager add vm:100 --state started
# Prefer or pin nodes (node:priority)
ha-manager rules add node-affinity db-nodes --resources vm:100 --nodes "node1:2,node2:1"
# Keep two guests on different nodes, or together with --affinity positive
ha-manager rules add resource-affinity keep-separate --affinity negative --resources vm:200,ct:300
ha-manager status
```

**Cluster resource scheduling:** `basic` (default), `static`, or `dynamic`. The load balancer added in 9.2 needs `static` or `dynamic`; set it under Datacenter > Options > Cluster Resource Scheduling. It covers HA-managed guests, so it is not a full DRS equivalent.

### Storage

**Local storage types:**
| Type | Snapshots | Thin Provisioning | Use Case |
|---|---|---|---|
| Directory (qcow2) | Yes | Yes | Simple, default |
| LVM | 9.x: yes, opt-in volume chains; 8.x: no | No | Block storage, including shared SAN LUNs |
| LVM-thin | Yes | Yes | Good balance |
| ZFS | Yes (instant) | Yes | Best for single-node |

**Shared storage types:**
| Type | Live Migration | Use Case |
|---|---|---|
| Ceph RBD | Yes | Best for HA clusters |
| CephFS | N/A (files) | Templates, backups, ISOs |
| NFS | Yes | Simple shared storage |
| LVM on iSCSI/FC | Yes | SAN environments; snapshots via `snapshot-as-volume-chain` (preview in 9.0, supported from 9.3) |

GlusterFS support was dropped in PVE 9. Move Gluster-backed guests to other storage before upgrading.

### Backup

**vzdump** creates backups in `.vma` (VM) or `.tar.zst` (LXC) format:
```bash
vzdump 100 --storage pbs --mode snapshot   # Backup to PBS
vzdump --all --storage local               # Backup everything
```

**Proxmox Backup Server (PBS):** Separate product providing incremental, deduplicated, encrypted backups. Client-side encryption with AES-256-GCM. Verification and retention policies.

Backup modes:
- **snapshot** (recommended): uses LVM/ZFS/Ceph snapshots, minimal downtime
- **suspend**: suspends VM during backup
- **stop**: stops VM for maximum consistency

### Networking

**Linux bridges** (`vmbr0`, etc.) are the default. Physical NICs enslaved to bridges; VMs/containers attach virtual interfaces.

```bash
# VLAN-aware bridge (in /etc/network/interfaces)
# auto vmbr0
# iface vmbr0 inet static
#   address 192.168.1.10/24
#   gateway 192.168.1.1
#   bridge-ports eno1
#   bridge-stp off
#   bridge-fd 0
#   bridge-vlan-aware yes
#   bridge-vids 2-4094
```

**SDN (Software Defined Networking, PVE 8.x+):**
- VNets: virtual networks spanning the cluster
- Zones: Simple, VLAN, QinQ, VXLAN, EVPN
- EVPN/BGP for multi-site overlays
- Fabrics (9.0+): routed underlays using OpenFabric or OSPF
- Apply SDN config: `pvesh set /cluster/sdn`

**Bonding modes:** active-backup (mode 1), 802.3ad LACP (mode 4), balance-alb (mode 6).

### pvesh REST API

`pvesh` exposes the full Proxmox REST API from CLI:
```bash
pvesh get /cluster/status                    # Cluster health
pvesh get /cluster/resources --type vm       # All VMs
pvesh get /nodes/<node>/status               # Node CPU/RAM/uptime
pvesh get /nodes/<node>/qemu/<vmid>/config   # VM config
pvesh create /nodes/<node>/qemu/<vmid>/status/start  # Start VM
```

All web UI operations are API calls. API tokens can be created for automation.

## Common Pitfalls

**1. Enabling HA without testing the watchdog and quorum**
A node with HA services reboots itself when it loses quorum, so an unstable corosync network causes surprise reboots. Give corosync its own low-latency link plus a second link, then test by cutting a node's cluster network in a maintenance window.

**2. Overcommitting memory without KSM monitoring**
Proxmox enables KSM (Kernel Same-page Merging) by default. For VMs, do not overcommit memory in production. LXC containers are safer to overcommit.

**3. Using privileged containers in production**
Privileged containers give container root host-level device access. Use unprivileged containers exclusively unless a specific application requires privileged.

**4. Running Ceph on spinning disks without separate journal**
Ceph OSD performance on HDDs is poor without NVMe journal/WAL devices. Use NVMe for OSD WAL/DB, HDDs only for bulk capacity.

**5. Not separating Ceph and cluster networks**
Ceph replication traffic can saturate the cluster network. Use dedicated NICs/VLANs for Ceph public and cluster networks.

**6. Using pvecm expected in production without understanding**
`pvecm expected` temporarily overrides quorum requirements. Misuse can cause split-brain. Only use for controlled single-node recovery.

**7. Ignoring ZFS ARC memory usage**
ZFS ARC (Adaptive Replacement Cache) uses available RAM aggressively. Set `zfs_arc_max` to leave sufficient memory for VMs. Check with `cat /proc/spl/kstat/zfs/arcstats`.

**8. Not backing up /etc/pve/ before cluster operations**
The cluster filesystem `/etc/pve/` contains all VM/container/storage/network configuration. Back up before any cluster modification.

**9. Forgetting QEMU Guest Agent for snapshot consistency**
Without the guest agent, vzdump snapshot mode cannot freeze the filesystem. Install `qemu-guest-agent` in all VMs.

**10. Thin provisioning without disk space monitoring**
LVM-thin, qcow2, and Ceph all allow overcommit. Monitor actual usage; set alerts at 80% to avoid pool exhaustion.

**11. Assuming nftables is active on 9.x**
The iptables-based `pve-firewall` is still the default in 9.3. The nftables `proxmox-firewall` is opt-in per node (`nftables: 1` in `host.fw`, or Node > Firewall > Options). Restart running guests after switching.

## Official Vendor Sources
Cite and fetch only these domains for Proxmox VE; anything else needs owner vetting (forum.proxmox.com is a forum: never cite).
- Vendor: Proxmox Server Solutions (base OS: Debian, for Debian facts only)
- Domains: `pve.proxmox.com`, `pbs.proxmox.com`, `pdm.proxmox.com`, `www.proxmox.com`, `www.debian.org`
- Key pages: https://pve.proxmox.com/wiki/Roadmap (release notes), https://pve.proxmox.com/wiki/FAQ (support dates), https://pve.proxmox.com/pve-docs/pve-admin-guide.html, https://pve.proxmox.com/wiki/Manual:_datacenter.cfg, https://www.debian.org/releases/stable/release-notes/whats-new.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, Proxmox VE has no PQC setting of its own; it inherits Debian. PVE 9.x (Debian 13) ships OpenSSL 3.5 (hybrid `X25519MLKEM768` TLS 1.3 by default upstream) and OpenSSH 10.0 (`mlkem768x25519-sha256` default KEX); PVE 8.x (Debian 12, OpenSSL 3.0) is classical for TLS. No Proxmox PQC roadmap was located [UNVERIFIED].

- Always upgrade to PVE 9 for PQ key exchange on the web UI, cluster SSH and secure migrations. Why: migration streams over classical SSH are harvest-now-decrypt-later exposed.
- Never use `migration: insecure` outside an isolated network, and never pin `KexAlgorithms` to classical-only lists.
- Always enable PBS client-side encryption (AES-256-GCM) and keep the master key offline; any RSA-wrapped key copy is quantum-exposed.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory (pveproxy, SSH, corosync, Ceph, PBS), verification commands, and interim hardening for PVE 8.

## Version Notes

Checked 2026-12-25 against the Proxmox roadmap and press releases. Re-check the roadmap before quoting "latest".

| Release | Date | Debian | Kernel (opt-in) | QEMU | LXC | ZFS | Ceph |
|---|---|---|---|---|---|---|---|
| **9.3 (latest)** | 2026-11-25 | 13.8 | 7.0 (7.3) | 11.1 | 7.0 | 2.4 | Tentacle 20.2 (Umbrella 21.2 preview) |
| 9.2 | 2026-05-21 | 13.5 | 7.0 | 11.0 | 7.0 | 2.4 | Squid 19.2, Tentacle 20.2 |
| 9.1 | 2025-11-19 | 13 | see roadmap | see roadmap | see roadmap | see roadmap | see roadmap |
| 9.0 | 2025-08-05 | 13 | 6.14 | 10.0 | 6.0 | 2.3 | Squid 19.2 |
| 8.4 (last 8.x, **EOL Aug 2026**) | 2025-04-09 | 12 | 6.8 (6.14) | 9.2 | 6.0 | 2.2 | Squid 19.2 |

### What each 9.x release added
- **9.0:** HA rules, SDN fabrics, snapshots on thick LVM as volume chains (preview)
- **9.1:** LXC from OCI images, vTPM state in qcow2 (snapshots of vTPM guests)
- **9.2:** dynamic load balancer for HA guests, arm64 ISO (August 2026)
- **9.3:** volume-chain snapshots and nftables firewall out of preview (both still opt-in), HA maintenance mode in the web UI

### Upgrading 8.x to 9.x
- Update to the latest 8.4 first, then run `pve8to9 --full` on every node and clear its findings.
- Upgrade hyper-converged Ceph to Squid before the PVE upgrade.
- Move data off GlusterFS storage (dropped in 9).
- cgroup v1 is gone: containers with systemd 230 or older (for example CentOS 7) do not run on 9.x. Move them to VMs.
- `/tmp` becomes a tmpfs: do not leave large files there.
- Upgrade one node at a time and finish quickly; do not run a mixed cluster longer than needed.

### Companion products
- **Proxmox Backup Server 4.2** (2026-04-29)
- **Proxmox Datacenter Manager 1.2** (2026-12-02): one view over many PVE clusters and PBS hosts, including cross-cluster migration. Suggest it when a user asks for a vCenter-like view of several clusters.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- KVM+LXC internals, storage backends, networking models, clustering, backup. Read for "how does X work" questions.
- `references/best-practices.md` -- ZFS vs LVM-thin selection, Ceph design, network architecture, HA fencing, resource overcommit. Read for design and operations questions.
- `references/pqc-security.md` -- Post-quantum exposure and status inherited from Debian (PVE 9 OpenSSL 3.5 / OpenSSH 10.0), migration/PBS guidance, verification. Read for quantum-readiness or TLS/SSH hardening questions.
- `references/diagnostics.md` -- Web UI monitoring, qm/pct diagnostics, cluster health, Ceph status, log locations. Read when troubleshooting.
- `references/encryption.md` -- Storage and transport encryption baseline (disk/VM encryption, key providers, management TLS, migration encryption), PQ status, actions and vendor sources. Read for encryption-at-rest, TLS or migration-encryption questions.

## Script Library

- `scripts/01-pve-health.sh` -- Cluster status, node health, storage, Ceph, VM/CT counts
- `scripts/02-pve-inventory.sh` -- Full inventory report (VMs, containers, storage, nodes)

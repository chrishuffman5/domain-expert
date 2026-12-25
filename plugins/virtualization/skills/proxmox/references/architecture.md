# Proxmox VE Architecture Reference

Comprehensive architecture reference for Proxmox VE. Covers KVM+LXC virtualization, storage backends, networking, clustering, and backup.

---

## Platform Architecture

### Debian Linux Base

Proxmox VE is built on Debian Linux (PVE 9.x on Debian 13 "Trixie"; the end-of-life PVE 8.x used Debian 12 "Bookworm"). The Proxmox team ships a custom kernel with patches for KVM, ZFS, and hardware support. The platform is managed through a web UI on HTTPS port 8006 and a full CLI via SSH.

### KVM Hypervisor

Proxmox uses QEMU/KVM for full virtualization. KVM is a Linux kernel module that turns the kernel into a Type-1 hypervisor. QEMU provides device emulation (storage, NIC, USB, display). Together they deliver near-native CPU performance.

**Hardware requirements:**
- Intel VT-x (`vmx` flag) with EPT, or AMD-V (`svm` flag) with NPT
- Verify: `grep -E 'vmx|svm' /proc/cpuinfo`

### LXC System Containers

LXC containers provide OS-level virtualization. They share the host kernel but have isolated namespaces (PID, network, mount, user). Containers start in seconds, have no hardware emulation overhead, and are ideal for Linux-only workloads.

**Key distinction:** LXC system containers run a full Linux init system (systemd), not a single application process. They are NOT Docker/Podman-style application containers.

### Component Architecture

```
Proxmox VE Node
  ├── Custom Linux Kernel (KVM module, ZFS, patches)
  ├── QEMU/KVM (VM execution)
  ├── LXC (container execution)
  ├── pvedaemon (Proxmox API daemon)
  ├── pveproxy (web UI proxy, port 8006)
  ├── Corosync (cluster communication)
  ├── pmxcfs (cluster filesystem, /etc/pve/)
  ├── HA Manager (resource failover)
  └── Storage Layer (ZFS, LVM, Ceph, NFS, etc.)
```

---

## VM Architecture

### Configuration Files

VM configs live at `/etc/pve/qemu-server/<vmid>.conf`. The VMID is a numeric identifier (100-999999999). On a cluster, `/etc/pve/` is a shared filesystem (pmxcfs) backed by Corosync.

### Disk Formats

| Format | Snapshots | Thin | Performance | Use Case |
|---|---|---|---|---|
| `qcow2` | Yes (internal) | Yes | Good | Default for directory/NFS/CIFS storage |
| `raw` | No, except on ZFS/Ceph/LVM-thin where the storage does it | No | Best | High performance; ZFS uses raw zvols |
| `vmdk` | N/A | N/A | N/A | VMware import/export only |
| LVM/LVM-thin | LVM-thin; thick LVM on 9.x via volume chains | LVM-thin only | Very good | Block storage |
| RBD (Ceph) | Yes | Yes | Very good | Distributed HA |

### VirtIO Devices

Always use VirtIO for best performance:

| Device | Function | Notes |
|---|---|---|
| `virtio-scsi` | Disk controller | Recommended; supports hot-plug, TRIM |
| `virtio-blk` | Disk controller | Simpler; one queue per disk |
| `virtio` (net) | Network adapter | Highest throughput, lowest CPU |
| `virtio-balloon` | Memory ballooning | Dynamic memory reclaim |
| `virtio-rng` | Entropy device | From host `/dev/urandom` |
| `virtio-serial` | Serial channel | QEMU Guest Agent communication |

Windows VMs require the VirtIO Windows drivers ISO installed during setup.

### OVMF (UEFI) Boot

UEFI boot via OVMF (EDK2). Set BIOS to `ovmf` in VM Options. Requires EFI disk added to VM. Needed for Windows 11, Secure Boot, and modern OS installations.

### Cloud-Init

Cloud-Init enables unattended VM provisioning. Proxmox adds a Cloud-Init drive (cdrom) with `user-data`, `meta-data`, and `network-config`. Configure via VM Cloud-Init tab: username, SSH keys, IP configuration, DNS.

### Templates and Clones

- **Template:** `qm template <vmid>`. Templates cannot be started. Base images for cloning.
- **Full Clone:** Copies all disk data. Independent of template. Use for production.
- **Linked Clone:** Delta disk referencing template base (requires snapshot-capable storage). Fast creation, saves space, but depends on template.

---

## Container Architecture

### Unprivileged vs Privileged

**Unprivileged (default, recommended):** UID/GID mapping -- container UID 0 maps to host UID 100000+. Container root has no host privileges.

**Privileged (not recommended):** Container UID maps directly to host UID. Container root = host root for device access. Use only if an application requires direct hardware access.

### Container Templates

Stored in storage pools. Download via web UI or CLI:
```bash
pveam update
pveam available --section system
pveam download local <template-file>   # name from the list above
```

Sources: Debian, Ubuntu, Fedora, Alpine, CentOS Stream, TurnkeyLinux appliances. From 9.1, OCI registry images can also be used (application containers are a technology preview).

### Container Features

Enable special capabilities per container:
- `nesting=1` -- Docker/Podman inside LXC
- `keyctl=1` -- Keyctl syscall (needed for some apps)
- `fuse=1` -- FUSE filesystem support

### Bind Mounts

Share host directories into containers:
```bash
pct set <ctid> -mp0 /host/data,mp=/container/mountpoint
```

---

## Storage Architecture

### Local Storage

**Directory:** Files (qcow2, raw, ISO) in a path. Simplest option. Snapshots via qcow2.

**LVM:** Logical Volumes on local disk. Raw block performance, no thin provisioning. On 9.x, `snapshot-as-volume-chain` adds qcow2-based snapshots, including on shared iSCSI/FC LUNs (preview in 9.0, supported from 9.3, opt-in). On 8.x there are no snapshots.

**LVM-thin:** Thin-provisioned LVM pool. Snapshots supported. Good balance of performance and features. Faster provisioning than ZFS on spinning disk.

**ZFS:** First-class support. Pooled storage with copy-on-write, instant snapshots, checksumming, compression (lz4/zstd), and send/receive replication. Proxmox can boot from ZFS. Managed via web UI or `zpool`/`zfs` CLI.

### Shared Storage

**Ceph RBD:** Distributed block storage. Required for live VM migration in HA clusters. Self-healing with replication. Ceph is installable directly from the Proxmox web UI.

**CephFS:** POSIX filesystem on Ceph. Use for templates, ISOs, backups -- not for VM disks (use RBD for VMs).

**NFS:** Simple shared storage. Good for templates, ISOs, and backups. Usable for VM disks with adequate network bandwidth.

**iSCSI:** Block storage over IP. SAN integration, normally with shared LVM on top.

**GlusterFS:** 8.x only. Support was dropped in PVE 9.

### Storage Selection Guide

| Scenario | Recommended Storage |
|---|---|
| Single node, general use | ZFS (mirror or RAID-Z2) |
| Single node, high performance | ZFS zvols or LVM-thin on NVMe |
| HA cluster | Ceph RBD for VMs, CephFS for files |
| Backup target | PBS with ZFS dedup, or NFS |
| Templates and ISOs | Local directory, CephFS, or NFS |
| Development | Directory with qcow2 |

---

## Networking Architecture

### Linux Bridges

Default model. Physical NICs enslaved to bridges (`vmbr0`, `vmbr1`). VMs and containers attach virtual interfaces to bridges. Configuration in `/etc/network/interfaces`.

### VLAN-Aware Bridges

Enable "VLAN aware" on a bridge to use 802.1Q VLAN tagging. VMs specify VLAN tag on their NIC. Multiple VLANs share one bridge.

### Open vSwitch

Install `openvswitch-switch` for OVS. Provides flow tables, VLAN trunking, tunneling (VXLAN, GRE). OVS bridges created alongside Linux bridges.

### Bonding

Bond physical NICs for redundancy or throughput:
- `active-backup` (mode 1): failover only
- `802.3ad LACP` (mode 4): aggregation, requires switch support
- `balance-alb` (mode 6): adaptive, no switch config needed

### SDN (Software Defined Networking)

Cluster-wide virtual networking. PVE 9.0 added fabrics (OpenFabric, OSPF) for routed underlays:

| Zone Type | Description |
|---|---|
| Simple | Basic bridge-based L2 |
| VLAN | 802.1Q VLAN zones |
| QinQ | Stacked VLANs |
| VXLAN | Overlay tunneling |
| EVPN | BGP-based overlay with routing |

### Built-in Firewall

Three levels: Datacenter (cluster-wide), Node (per-hypervisor), VM/CT (per-guest). Rules stored in `/etc/pve/firewall/`. Security Groups apply rule sets across multiple VMs.

Backend: iptables (`pve-firewall`) is the default on all releases including 9.3. The nftables backend (`proxmox-firewall`) is opt-in per node; it left technology preview in 9.3.

---

## Clustering Architecture

### Corosync

Corosync handles cluster communication via heartbeat messages. Dedicated cluster network recommended (<1 ms RTT). Edit `/etc/pve/corosync.conf` and increase `config_version`; PVE copies it to `/etc/corosync/corosync.conf` on each node. Supports redundant links (link0 + link1).

### pmxcfs (Proxmox Cluster Filesystem)

`/etc/pve/` is a cluster-wide filesystem backed by SQLite and Corosync. All node configurations, VM configs, and storage definitions are synchronized cluster-wide. Changes on any node are immediately visible on all nodes.

### Quorum

Each node has 1 vote. Quorum = majority of total votes. Without quorum, `/etc/pve` becomes read-only, so guests cannot be started or changed. Running guests keep running, except on nodes with active HA services: those nodes self-fence (reboot) after about 60 seconds.

| Nodes | Quorum | Fault Tolerance |
|---|---|---|
| 2 | 2 (needs QDevice) | 0 without QDevice |
| 3 | 2 | 1 node failure |
| 4 | 3 | 1 node failure |
| 5 | 3 | 2 node failures |

### HA Manager

Monitors HA-managed resources. A failed node fences itself through its watchdog, and the cluster restarts its resources on a surviving node. Placement is controlled by HA rules (node affinity, resource affinity), which replaced HA groups in 9.x.

**HA service states you will see:** `started`, `stopped`, `starting`, `stopping`, `request_stop`, `queued`, `migrate`, `freeze`, `fence`, `recovery`, `ignored`, `disabled`, `error`. (`relocate` is a command: stop, move, start.)

**Fencing sequence:**
1. The node loses quorum (crash, or cut off from the cluster network)
2. Its LRM can no longer renew its lock, stops feeding the watchdog, and the node resets after about 60 seconds
3. The current HA master marks the services `fence` and waits until it can take the failed node's lock
4. Services move to `recovery` and start on a surviving node allowed by the HA rules

There is no external power fencing (IPMI, PDU) in this sequence.

---

## Backup Architecture

### vzdump

Creates `.vma` (VM) or `.tar.zst` (LXC) archives. Three modes:

| Mode | Downtime | Consistency | How It Works |
|---|---|---|---|
| snapshot | Minimal | Good (with guest agent) | LVM/ZFS/Ceph snapshot during backup |
| suspend | Seconds-minutes | Good | Suspends VM, backs up, resumes |
| stop | Full downtime | Best | Stops VM, backs up, starts |

### Proxmox Backup Server (PBS)

Separate product for enterprise backup:
- **Incremental:** Only changed data chunks transmitted
- **Deduplication:** Chunk-level across all backups
- **Encryption:** Client-side AES-256-GCM
- **Verification:** Automated integrity checks
- **Retention:** Keep N daily/weekly/monthly backups

### Backup Scheduling

Configure in Datacenter > Backup:
- Storage target (PBS, NFS, local)
- Schedule (cron syntax)
- Retention policy
- Compression (zstd recommended)
- Notification on success/failure

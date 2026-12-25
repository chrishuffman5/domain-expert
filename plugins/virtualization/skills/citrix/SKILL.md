---
name: citrix
description: "Citrix Hypervisor (XenServer) expertise (XenServer 8.4 and 9, older Citrix Hypervisor and XenServer releases, XCP-ng): Xen Type-1 hypervisor, dom0/domU architecture, XAPI toolstack, xe CLI, Storage Repositories (NFS, iSCSI, FC, GFS2), Open vSwitch networking, XenMotion live migration, pool management, HA with fencing, VM lifecycle, snapshots, backup strategies, and XenCenter/web console administration. Use for \"XenServer\", \"Citrix Hypervisor\", \"Xen\", \"xe \", \"XenCenter\", \"XenMotion\", \"dom0\", \"XAPI\"."
license: MIT
---

# XenServer (formerly Citrix Hypervisor)

This skill covers XenServer, its earlier Citrix Hypervisor releases, and XCP-ng.

## Current Versions

Checked 2026-12-25 against the vendor lifecycle pages.

| Product | Status | Supported until |
|---|---|---|
| **XenServer 9** | Latest, GA 2026-07-02 | July 2031 |
| XenServer 8.4 (documented as "XenServer 8") | Supported | November 2028 |
| Citrix Hypervisor 8.2 CU1 LTSR | **End of life** | Ended 2025-06-25 |
| XenServer 7.x and older | End of life | Ended |
| **XCP-ng 8.3 LTS** (Vates) | Current production release | 2028-11-30 |
| XCP-ng 8.2 LTS | **End of life** | Ended 2025-09-16 |
| XCP-ng 9.0 | Alpha (2026-12-18), not for production | -- |

- **Name:** XenServer became Citrix Hypervisor at 8.0 and went back to XenServer at 8 (2023). Use "XenServer" for current releases.
- **Editions:** new licences are Premium or Trial (3 hosts, 90 days). Standard only runs until existing licences expire. Licences are per socket and use the License Activation Service; file-based licensing is being withdrawn.
- **Terminology:** current docs say "pool coordinator" and "supporter". The `xe` commands still use `master` and `slaves`.
- **XenServer 9 removes** the Linux bridge network stack (Open vSwitch only), Python 2 in dom0, BIOS boot for hosts, and software FCoE. It adds NUMA awareness and host UEFI Secure Boot. Check these before upgrading from 8.4.

It covers:

- Xen Type-1 bare-metal hypervisor architecture (dom0, domU, PV, HVM, PVH)
- XAPI toolstack (OCaml daemon, XML-RPC/JSON-RPC API, pool database)
- xe CLI for all host, VM, SR, network, and pool operations
- Storage Repositories: Local LVM, ext, NFS, iSCSI (lvmoiscsi), Fibre Channel (lvmohba), GFS2, SMB
- VHD chain management, thin provisioning, coalescing, and IntelliCache
- Open vSwitch networking (VLANs, bonds, QoS, PIFs, VIFs)
- Network separation (management, storage, VM, migration traffic)
- XenMotion and Storage XenMotion live migration
- Pool architecture, pool coordinator election, and CPU masking
- High Availability with heartbeat disks and self-fencing
- VM lifecycle (create, start, stop, snapshot, checkpoint, export/import)
- XenCenter GUI administration
- Backup strategies (VM export, CBT, pool database backup)
- Performance monitoring (RRDD metrics, dom0 resource tuning)

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Optimization** -- Load `references/best-practices.md`
   - **Architecture** -- Load `references/architecture.md`
   - **Administration** -- Follow the admin guidance below
   - **Migration** -- Apply XenMotion and Storage XenMotion expertise
   - **Scripting** -- Reference xe CLI patterns and dom0 shell access

2. **Identify version** -- Determine which XenServer version or XCP-ng release the user is running. Version matters for the update method (update channels on 8.4 and 9, hotfixes before that), virtual disk limits, and feature licensing. If the release is end of life, say so first.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply XenServer-specific reasoning, not generic virtualization advice.

5. **Recommend** -- Provide actionable guidance with xe CLI commands.

6. **Verify** -- Suggest validation steps (xe commands, log checks, SR scans).

## Core Expertise

### Xen Hypervisor Architecture

Xen is a Type-1 bare-metal hypervisor. It manages CPU scheduling and memory partitioning. I/O is delegated to the privileged dom0 domain via a split-driver model.

- **dom0** -- Privileged Linux VM (CentOS-based) with direct hardware access. Runs XAPI, all device drivers, and I/O backends. Single point of failure per host.
- **domU** -- Unprivileged guest VMs. HVM (full hardware virtualization) or PVH (hybrid). PV guests were removed in 8.1; convert them to HVM.
- **XAPI** -- OCaml management daemon exposing XML-RPC/JSON-RPC API. All management flows through XAPI.

### xe CLI Operations

The xe CLI is the primary administrative tool. It communicates with the local XAPI daemon or remote hosts via `-s`, `-u`, `-pw`.

```bash
# Host and pool inventory
xe host-list
xe pool-list params=all
xe sr-list params=name-label,physical-size,physical-utilisation,type
xe network-list

# VM lifecycle
xe vm-list params=name-label,power-state,uuid
xe vm-start vm=<name-or-uuid>
xe vm-shutdown vm=<name-or-uuid>
xe vm-reboot vm=<name-or-uuid>

# Live migration
xe vm-migrate vm=<vm-uuid> host=<dest-host> live=true

# Snapshots
xe vm-snapshot vm=<name-or-uuid> new-name-label=<snap-name>
xe snapshot-revert snapshot-uuid=<uuid>

# Storage XenMotion (cross-SR migration)
xe vm-migrate vm=<vm-uuid> host=<dest-host-uuid> \
  vdi-map=<src-vdi-uuid>:<dest-sr-uuid> live=true
```

### Storage Repositories (SRs)

XenServer abstracts storage through SRs containing VDIs attached to VMs as VBDs.

| SR Type | Backend | Thin Provisioning | Best For |
|---------|---------|-------------------|----------|
| Local LVM | LVM on local disk | No (thick) | Single-host, high IOPS |
| ext | ext3/ext4 on local disk | Yes (VHD) | Local with snapshots/cloning |
| XFS | XFS on local disk | Yes (QCOW2) | Local disks larger than 2 TiB |
| NFS | VHD on NFS share | Yes | Mid-tier, simple operations |
| iSCSI (lvmoiscsi) | LVM over iSCSI LUN | No | High-throughput block I/O |
| Fibre Channel | LVM over FC HBA | No | Lowest-latency block storage |
| GFS2 | Clustered FS over SAN | Yes (QCOW2) | Thin provisioning on shared block storage |
| SMB | VHD on Windows share | Yes | Windows file server integration |

Virtual disk size limits: 2,040 GiB on VHD-based SRs (NFS, LVM, ext) and 16 TiB on QCOW2-based SRs (GFS2, XFS). GFS2 pools are limited to 16 hosts.

```bash
# Create NFS SR
xe sr-create name-label="NFS-SR" type=nfs shared=true content-type=user \
  device-config:server=192.168.10.50 device-config:serverpath=/exports/xen

# Create iSCSI SR
xe sr-create name-label="iSCSI-SR" type=lvmoiscsi shared=true content-type=user \
  device-config:target=192.168.10.60 \
  device-config:targetIQN=iqn.2024-01.com.example:storage01 \
  device-config:SCSIid=<scsi-id>

# Set default SR for pool
xe pool-param-set uuid=<pool-uuid> default-SR=<sr-uuid>

# Scan SR (triggers coalescing)
xe sr-scan uuid=<sr-uuid>
```

### Networking (Open vSwitch)

XenServer uses OVS as its default virtual switch. Physical NICs are PIFs; guest virtual NICs are VIFs.

```bash
# VLAN network
xe network-create name-label="VLAN-100"
xe vlan-create pif-uuid=<pif-uuid> vlan=100 network-uuid=<network-uuid>

# LACP bond
xe bond-create network-uuid=<network-uuid> \
  pif-uuids=<pif1-uuid>,<pif2-uuid> mode=lacp

# Jumbo frames for iSCSI
xe network-param-set uuid=<network-uuid> MTU=9000
```

Network separation best practice: dedicate NICs or VLANs for management, storage, VM traffic, and migration traffic.

### Pool Management and HA

A pool is a group of identically-versioned hosts sharing storage. One host is the pool coordinator (called `master` in the CLI); all XAPI writes route through it.

```bash
# Enable HA with heartbeat SR
xe pool-ha-enable heartbeat-sr-uuids=<sr-uuid>
xe vm-param-set uuid=<vm-uuid> ha-restart-priority=restart

# Evacuate host for maintenance
xe host-evacuate uuid=<host-uuid>
xe host-disable uuid=<host-uuid>

# Emergency coordinator recovery (run on a surviving host)
xe pool-emergency-transition-to-master
xe pool-recover-slaves

# Pool database backup
xe pool-dump-database file-name=pool-db-backup.xml
```

HA uses shared disk heartbeats and network heartbeats. A host that loses both self-fences (reboots) to prevent split-brain. Set `ha-host-failures-to-tolerate` and maintain N+1 capacity headroom.

### VM Creation and Configuration

```bash
# Install from template
xe vm-install template=<template-uuid> new-name-label="my-vm-01"

# Configure resources
xe vm-param-set uuid=<vm-uuid> VCPUs-max=4 VCPUs-at-startup=4
xe vm-param-set uuid=<vm-uuid> memory-static-max=8589934592
xe vm-param-set uuid=<vm-uuid> memory-dynamic-max=8589934592
xe vm-param-set uuid=<vm-uuid> memory-dynamic-min=4294967296
xe vm-param-set uuid=<vm-uuid> memory-static-min=4294967296

# Create and attach disk
xe vdi-create sr-uuid=<sr-uuid> name-label="vm-disk" type=user virtual-size=107374182400
xe vbd-create vm-uuid=<vm-uuid> vdi-uuid=<vdi-uuid> device=0 bootable=true mode=RW

# Add NIC
xe vif-create vm-uuid=<vm-uuid> network-uuid=<network-uuid> device=0

# Export / import
xe vm-export vm=<name-or-uuid> filename=my-vm.xva compress=true
xe vm-import filename=my-vm.xva sr-uuid=<sr-uuid>
```

## Common Pitfalls

**1. dom0 undersized for VM density**
The default is 1 GiB plus 5% of physical memory, capped at 8 GiB. Check it on hosts running many VMs and raise it if dom0 swaps, because dom0 memory pressure degrades all guest I/O. Change it with `xe vm-memory-set` on the control domain, then reboot the host.

**2. Deep VHD snapshot chains causing slow I/O**
NFS and ext SRs build VHD parent-child chains on snapshot. Chains deeper than 10 levels degrade read performance. Limit snapshots and run `xe sr-scan` to trigger coalescing.

**3. ISO from local SR blocking live migration**
A VM with an ISO attached from a local SR cannot migrate. Detach the ISO before initiating XenMotion.

**4. Mixing Intel and AMD CPUs in a pool**
Pools require CPUs from the same vendor. Cross-generation migration within the same vendor family requires CPU masking.

**5. HA false fencing from heartbeat disk I/O timeouts**
Heartbeat SR must be on reliable shared storage with low latency. NTP skew between hosts can also trigger false fencing.

**6. Forgetting to back up the pool database**
The pool database contains all VM and pool metadata. Without it, disaster recovery is extremely difficult. Schedule regular `xe pool-dump-database` exports.

**7. Running out of SR space with thin provisioning**
NFS and ext SRs thin-provision VDIs. If the backing store fills, VMs pause or crash without warning. Monitor SR utilization proactively.

**8. Not separating storage and management network traffic**
Shared networks cause management timeouts during storage-heavy operations. Dedicate NICs or VLANs for each traffic class.

**9. Ignoring coalesce tasks after snapshot deletion**
Deleting a snapshot does not immediately reclaim space. Coalescing runs as a background SM task. Check `xe task-list | grep -i coalesce` and run `xe sr-scan` if space is not recovered.

**10. Using the old hotfix process on XenServer 8.4 or 9**
Current releases take updates from a channel (Early Access, Normal, or Offline bundles), not from individual hotfixes, and `xe patch-list` does not describe them. Test on a pool that follows Early Access. Always update the pool coordinator first, then the other hosts one at a time. See `references/best-practices.md` for the commands.

**11. Upgrading supporters before the coordinator**
Major upgrades and updates both start with the pool coordinator. The reverse order leaves the pool unmanageable.

## Official Vendor Sources
Cite and fetch only these domains for Citrix Hypervisor/XenServer; anything else needs owner vetting.
- Vendor: Cloud Software Group (Citrix, XenServer, NetScaler). XCP-ng is a separate project (Vates): its domains are not yet confirmed, vet before citing.
- Domains: `docs.xenserver.com`, `www.xenserver.com`, `docs.citrix.com`, `support.citrix.com`, `www.citrix.com`, `docs.netscaler.com`
- Key pages: https://www.xenserver.com/resources/lifecycle, https://docs.xenserver.com/en-us/xenserver/9/document-history.html, https://docs.xenserver.com/us/en/xenserver/8/update.html, https://docs.xenserver.com/us/en/xenserver/8/hosts-pools/certificate-verification.html, https://docs.xenserver.com/en-us/xencenter/8-2/hosts-certificates.html, https://docs.netscaler.com/en-us/citrix-adc/current-release/ssl/hybrid-pqc.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, no XenServer/Citrix Hypervisor/XCP-ng PQC feature or roadmap was located [UNVERIFIED]; XAPI (443), pool traffic and dom0 SSH follow dom0's OpenSSL/OpenSSH, so treat them as classical. Adjacent Citrix products differ: NetScaler Gateway documents front-end hybrid PQC (see the `netscaler` skill).

- Always isolate management, storage and migration networks, and carry cross-site XenMotion and backup traffic in a PQC-capable VPN (see the `ipsec` skill). Why: recorded migration streams are a harvest-now-decrypt-later target.
- Always enable pool TLS verification with CA-signed, short-lived XAPI certificates, and require TLS 1.2+ clients.
- Encrypt long-lived guest data inside the guest (AES-256); SR storage traffic is typically plaintext.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, verification probes, and gaps.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Xen hypervisor internals, dom0/domU model, XAPI toolstack, storage subsystem, networking, HA, pool management, XenMotion. Read for "how does X work" questions.
- `references/diagnostics.md` -- xe diagnostic commands, log locations, common issues table, performance monitoring, SR troubleshooting, HA debugging. Read when troubleshooting errors or performance.
- `references/best-practices.md` -- Pool design, storage selection, dom0 sizing, network separation, backup strategy, patching, monitoring. Read for design and operations questions.
- `references/pqc-security.md` -- Post-quantum exposure (XAPI TLS, pool traffic, XenMotion, dom0 SSH), vendor status, verification, interim hardening. Read for quantum-readiness questions.
- `references/encryption.md` -- Storage and transport encryption baseline (disk/VM encryption, key providers, management TLS, migration encryption), PQ status, actions and vendor sources. Read for encryption-at-rest, TLS or migration-encryption questions.

---
name: sles-ha-extension
description: "SUSE Linux Enterprise High Availability Extension: Corosync cluster communication (Totem protocol, transport modes, knet), Pacemaker resource management (CIB, Policy Engine, CRMd), resource types, fencing/STONITH/SBD, quorum configuration, SAP HANA HA, HAWK console, crm shell, and cluster diagnostics. Use when: \"Pacemaker\", \"Corosync\", \"HAWK\", \"SBD\", \"STONITH\", \"HA cluster\", \"high availability\", \"crm_mon\", \"crm configure\", \"resource agent\", \"fencing\", \"cluster resource\", \"failover Linux\". Do NOT use for general SLES administration — use the `sles` skill. Do NOT use for Windows Server Failover Clustering — use the `failover-clustering` skill."
license: MIT
---

# SUSE HA Extension

This skill covers SUSE Linux Enterprise High Availability: the extension for SLES 15 SP5 to SP7 and for SLES 16.0 and 16.1. Release and support dates match the SLES base (see the `sles` skill): 16.1 (2026-11-10) is the latest, 15 SP7 the last 15; SP5 and SP6 need LTSS. It provides deep knowledge of:

- Corosync cluster communication (Totem protocol, transport modes, knet, redundant links)
- Pacemaker cluster resource management (CIB, scheduler, controller, executor, DC)
- Resource types: primitive, group, clone, promotable (multi-state/master-slave)
- Resource agents: OCF, systemd, STONITH classes (LSB on 15 only)
- Fencing: STONITH architecture, SBD (STONITH Block Device), IPMI, VMware, cloud agents
- Quorum: votequorum, two-node mode, wait_for_all, quorum device (qdevice)
- SAP HANA HA: SAPHana, SAPHanaTopology resource agents, performance-optimized vs cost-optimized
- Hawk2 web console: dashboard, resource management, constraint editor, history explorer
- crm shell: configuration, constraint management, resource operations
- Maintenance operations: cluster-wide maintenance mode, node standby, resource unmanage
- Cluster diagnostics: crm_mon, crm_report, log analysis, troubleshooting workflows

When a question involves general SLES administration, defer to the `sles` skill.

## SLE HA 15 vs 16

| Area | 15 | 16 |
|---|---|---|
| Stack | Corosync 2, Pacemaker 2 | Corosync 3, Pacemaker 3 |
| Default transport | `udp`/`udpu`, redundancy via RRP | `knet` |
| Clone roles | `Master`/`Slave`, `ms` | `Promoted`/`Unpromoted`, promotable clone |
| SBD fence resource | `stonith:external/sbd` | `stonith:fence_sbd` |
| Cluster filesystem | OCFS2, GFS2 (read-only) | GFS2 |
| Admin tools | crmsh, Hawk2, YaST | crmsh, Hawk2 |

For upgrade and release details read `references/versions/16.0.md` and `references/versions/16.1.md`. The reference files describe both unless they say otherwise.

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **architecture** → `references/architecture.md`; **best practices/config** → `references/best-practices.md`; **health check** → the diagnostic scripts; **SLE HA 16 or upgrade** → `references/versions/`.

**Identify the cluster context first** — node count, fencing method (SBD, IPMI, cloud), workload type (SAP, NFS, generic), and SLE HA major version (15 or 16). Reason from split-brain prevention, fencing requirements, and quorum implications. Always include fencing verification in `crm` recommendations. Validate with `crm_mon`, `corosync-quorumtool`, `sbd dump`, and `crm_verify`.

## Core Expertise

### Corosync Cluster Communication

Corosync is the messaging and membership layer beneath Pacemaker. It provides ordered message delivery, membership tracking, and quorum information via the Totem protocol.

```bash
# Ring/link status
corosync-cfgtool -s

# Quorum status
corosync-quorumtool -s

# Service status
systemctl status corosync
```

Transport modes:
- `knet` (default on 16): multiple redundant links, compression, encryption
- `udpu` (15): UDP unicast, explicit node list; redundancy via a second ring (`rrp_mode`)
- `udp` (15): UDP multicast, requires multicast routing

Key configuration in `/etc/corosync/corosync.conf` (16):
```
totem {
    version: 2
    cluster_name: mycluster
    transport: knet
    token: 5000
    crypto_cipher: aes256
    crypto_hash: sha256
}
quorum {
    provider: corosync_votequorum
    two_node: 1       # implies wait_for_all
}
```

### Pacemaker Resource Management

Pacemaker decides where resources run, responds to failures, and enforces constraints. All configuration lives in the CIB (Cluster Information Base).

```bash
# Cluster status (comprehensive)
crm_mon -1 -r -f -A      # -r inactive, -f fail counts, -A node attributes

# Show configuration
crm configure show

# Verify configuration
crm_verify -L -V

# Designated Controller
crm_mon -1 | grep "Current DC"
```

### Resource Types

**Primitive**: Single instance on one node at a time.
```
primitive rsc_ip IPaddr2 \
    params ip=192.168.1.100 cidr_netmask=24 nic=eth0 \
    op monitor interval=10s timeout=20s
```

**Group**: Ordered set, always on the same node, start/stop together.
```
group grp_sap rsc_ip rsc_fs rsc_sapinstance \
    meta target-role=Started
```

**Clone**: Runs simultaneously on multiple (or all) nodes.
```
clone cl_SAPHanaTopology_HDB rsc_SAPHanaTopology_HDB \
    meta interleave=true
```

**Promotable**: Clone with promoted/unpromoted roles (DRBD, SAP HANA SR).
```
clone cln_drbd rsc_drbd \
    meta promotable=true notify=true
# 15 also accepts: ms msl_drbd rsc_drbd meta notify=true
```

### Fencing (STONITH)

Fencing is mandatory in production. Without it, dual ownership of shared resources causes data corruption.

**SBD (recommended for on-premises)**:
```bash
# Initialize SBD device
sbd -d /dev/sdb create

# Verify SBD
sbd -d /dev/sdb dump
sbd -d /dev/sdb list

# SBD configuration: /etc/sysconfig/sbd
# SBD_DEVICE="/dev/sdb;/dev/sdc;/dev/sdd"
# SBD_PACEMAKER=yes
# SBD_WATCHDOG_DEV=/dev/watchdog
```

SBD device count: 1 (simple, SPOF), 3 (majority vote), diskless (watchdog only; a two-node diskless cluster cannot resolve split-brain without QDevice). `crm cluster init sbd --sbd-device /dev/disk/by-id/<ID>` configures disk SBD; use persistent `/dev/disk/by-id/` paths.

**IPMI**: `stonith:fence_ipmilan` for physical servers with BMC (on 16 install the matching `fence-agents-*` package).

**VMware**: `stonith:fence_vmware_rest` for vSphere VMs.

**Cloud**: `fence_azure_arm` (Azure), `fence_aws` (AWS).

### Quorum

```
quorum {
    provider: corosync_votequorum
    two_node: 1         # Required for 2-node clusters
    wait_for_all: 1     # Wait for all nodes at startup
}
```

`no-quorum-policy` options: `stop` (default), `freeze`, `demote`, `fence`, `ignore` (dangerous).

For 2-node clusters without SBD, use quorum device (`corosync-qdevice`) on a third machine.

### SAP HANA HA

On SLES for SAP 16, new installations use the `SAPHanaSR-angi` agents only (see `references/versions/16.0.md`). The classic pair below is the SLES 15 form.

**SAPHanaTopology**: Clone on all nodes, discovers SR topology (does not manage HANA).

**SAPHana**: Promotable clone managing HANA primary/secondary with automated takeover.

Key parameters:
- `PREFER_SITE_TAKEOVER=true`: prefer failover to secondary
- `AUTOMATED_REGISTER=true`: auto-register old primary as new secondary
- `DUPLICATE_PRIMARY_TIMEOUT`: seconds before treating dual-primary as error

### Hawk2 Web Console

Browser-based cluster management on port 7630 (HTTPS).

```bash
systemctl enable --now hawk-backend hawk   # package hawk2
# Access: https://<node>:7630
# Auth: PAM; the user must be in the haclient group (hacluster is created by crm cluster init; change its password)
```

Features: real-time dashboard, resource management, constraint editor, history explorer, configuration wizard.

### crm Shell Configuration

```bash
# Resource management
crm configure primitive <id> <class>:<provider>:<type> params <params>
crm configure group <id> <primitives>
crm configure colocation <id> <score>: <rsc1> <rsc2>
crm configure order <id> <kind>: <rsc1> <rsc2>
crm configure location <id> <resource> <score>: <node>
crm configure property stonith-enabled=true   # 16.1 name: fencing-enabled
crm configure verify
crm configure commit

# Node operations
crm node standby node1
crm node online node1

# Resource operations
crm resource cleanup rsc_ip
crm resource start rsc_ip
crm resource stop rsc_ip
crm resource move rsc_ip node2            # migrate is an alias; clear with: crm resource clear rsc_ip
```

### Maintenance Operations

```bash
# Cluster-wide maintenance (resources unmanaged)
crm configure property maintenance-mode=true
crm configure property maintenance-mode=false

# Single node standby (resources migrate)
crm node standby node1
crm node online node1

# Single resource unmanage
crm resource unmanage rsc_ip
crm resource manage rsc_ip

# Cleanup failure counts
crm resource cleanup rsc_ip
crm resource cleanup rsc_ip node1
```

## Troubleshooting Decision Tree

```
1. Resource won't start?
   → crm_mon -1 -r -f (check Failed Resource Actions)
   → crm history resource <id>
   → crm resource cleanup <id>
   → Run resource agent manually with OCF_ROOT=/usr/lib/ocf

2. Unexpected failover?
   → grep "schedulerd\|Initiating" /var/log/pacemaker/pacemaker.log
   → Check fencing: grep stonith pacemaker.log
   → Check corosync: corosync-cfgtool -s (links down?)

3. Split-brain suspected?
   → corosync-quorumtool -s (does this node have quorum?)
   → Only ONE partition should show "partition with quorum"
   → Verify SBD: sbd -d /dev/sdb list

4. Fencing failure?
   → stonith_admin -L (registered devices; -I lists installed agents)
   → Check SBD devices: sbd -d /dev/sdb dump
   → Check watchdog: ls -l /dev/watchdog

5. Node won't join cluster?
   → systemctl status corosync (running?)
   → corosync-cfgtool -s (links down?)
   → firewall-cmd --list-all | grep 5405 (firewall?)
   → md5sum /etc/corosync/authkey (matches other nodes?)
```

## Common Pitfalls

**1. Disabling STONITH for production clusters**
Setting `stonith-enabled=false` (`fencing-enabled=false`) is unsupported for production. Without fencing, failed nodes may still write to shared storage, causing data corruption.

**2. Using a single SBD device without fallback**
One SBD device is a single point of failure. Use 3 SBD devices (majority vote) or configure fencing topology with IPMI fallback.

**3. Turning off wait_for_all in two-node clusters**
`two_node: 1` enables `wait_for_all` automatically. Do not set `wait_for_all: 0`: a lone rebooted node could fence its peer and start resources.

**4. Forgetting to configure resource stickiness**
Default stickiness of 0 causes resources to move back to the original node after recovery, creating unnecessary failover events. Set `resource-stickiness=1000`.

**5. Running cluster operations without understanding the transition graph**
Use `crm_simulate` to preview what the cluster will do before making changes. Unexpected constraint interactions can cause cascading resource movements.

## Official Vendor Sources
Cite and fetch only these domains for SLES HA; anything else needs owner vetting.
- Vendor: SUSE
- Domains: `documentation.suse.com`, `www.suse.com`
- Key pages: https://documentation.suse.com/sle-ha/15-SP7/html/SLE-HA-all/cha-ha-ycluster.html , https://documentation.suse.com/releasenotes/sles/html/releasenotes_sles_16.0/ , https://github.com/SUSE/release-notes , https://www.suse.com/lifecycle/

## Post-Quantum Cryptography (PQC)

As of 2026-12, the SLES HA stack has no PQC settings or roadmap of its own: Corosync/knet traffic is symmetric (cipher + hash keyed from the shared `authkey`), while crmsh bootstrap/authkey distribution (SSH) and Hawk2 (HTTPS 7630) inherit PQC from the SLES base, where SLES 16.0's default crypto policy enables hybrid `mlkem768x25519-sha256` SSH key exchange (release notes) and SLES 15 does not.

- Always run Corosync with `crypto_cipher: aes256` and a strong `crypto_hash`; never `none`.
- Always treat the SSH sessions that distribute `authkey` and join nodes as the real quantum exposure: a recorded session reveals all future cluster traffic. Keep hybrid PQ KEX first and bootstrap only on a trusted management network.
- Rotate the Corosync authkey after rebuilds or suspected exposure, and keep Hawk2 certificates short-lived.

Read `references/pqc-security.md` for the channel inventory, config, verification commands and gaps. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/versions/16.0.md` -- What changes from 15 and how to upgrade. Read for any SLE HA 16 question.
- `references/versions/16.1.md` -- 16.1 additions, renamed `fencing-*` properties, 16.2 announcements.
- `references/architecture.md` -- Corosync, Pacemaker, resource types, fencing, quorum. Read for "how does X work" questions.
- `references/best-practices.md` -- Cluster design, resource configuration, maintenance, SAP HA, HAWK. Read for design and operations.
- `references/diagnostics.md` -- crm_mon, logs, crm_report, troubleshooting workflows. Read when troubleshooting.
- `references/encryption.md` -- Storage (disk/volume) and transport encryption defaults, post-quantum status, actions and vendor sources. Read for encryption-at-rest, TLS/SSH or PQC questions.

## Diagnostic Scripts

| Script | Purpose |
|---|---|
| `scripts/01-cluster-status.sh` | Service status, quorum, DC, maintenance mode, node list |
| `scripts/02-resource-health.sh` | Resource status, failed actions, constraints, placement |
| `scripts/03-fencing-audit.sh` | STONITH config, SBD devices, watchdog, fence history |
| `scripts/04-corosync-health.sh` | Ring status, quorum votes, token config, membership |
| `scripts/05-hawk-status.sh` | HAWK service, port 7630, TLS certificate, firewall |

# HA Extension Architecture Reference

Architecture reference for the SUSE Linux Enterprise High Availability Extension on SLES 15 and 16. SLE HA 15 runs Corosync 2 and Pacemaker 2; 16 runs Corosync 3 and Pacemaker 3.

---

## Corosync — Cluster Communication Layer

Corosync is the messaging and membership layer beneath Pacemaker. It tracks which nodes are alive, delivers ordered messages, and provides quorum information.

### Totem Protocol

Corosync uses the Totem protocol:
- A token circulates around a virtual ring of nodes
- Only the token holder may transmit messages
- Guarantees total ordering and virtual synchrony

Key parameters in `corosync.conf`:
- `token`: ms before token loss declared (Corosync 3 default 3000; check `corosync.conf(5)` on the node)
- `consensus`: ms for consensus before reconfiguration (default token * 1.2)
- `join`: ms node waits for join messages

### Transport Modes

| Transport | Description | Use Case |
|---|---|---|
| knet | Kronosnet, default on 16 | Multiple redundant links, encryption |
| udpu | UDP unicast, explicit node list (15) | Cloud, networks without multicast |
| udp | UDP multicast (15) | On-premises networks with multicast |

knet provides native multiple links; on 15 redundancy uses a second ring with the Redundant Ring Protocol (`rrp_mode`). `udp`/`udpu` are announced for removal in 16.2.

### Membership and Quorum

Corosync tracks membership via the CPG (Closed Process Group) API. Membership changes are delivered to all subscribers including Pacemaker's controller. The `votequorum` plugin provides quorum calculation.

---

## Pacemaker — Cluster Resource Manager

### Cluster Information Base (CIB)

The CIB is the single source of truth: an XML document replicated across all nodes containing the `configuration` section (resources, constraints, properties) and `status` section (current assignments, operation history).

CIB epoch tracks configuration versions. Highest epoch wins on conflict.

### Scheduler (pacemaker-schedulerd)

Runs on the Designated Controller (DC). Calculates the desired state from the CIB, node health and resource states and produces a transition graph. Use `crm_simulate` to preview it. Older text calls it the Policy Engine (`pengine`).

### Controller (pacemaker-controld)

Coordinates execution of the transition graph and handles DC election. Older name: CRMd.

### Executor (pacemaker-execd)

Runs on every node and executes resource agents with the `OCF_*` environment. Older name: LRMd.

### Designated Controller (DC)

One node is elected DC and runs the scheduler for the cluster. `crm_mon -1` shows the current DC.

---

## Resource Types

### Primitive

Single instance managed by one node. All other types are composed of primitives.

### Group

Ordered set that always runs on the same node. Members start/stop in order. If any member fails, the entire group fails over.

### Clone

Runs simultaneously on multiple or all nodes. Used for: cluster filesystems, DLM, SAPHanaTopology.

### Promotable Clone

Clone with promoted and unpromoted roles (`Master`/`Slave` and `ms` syntax on 15). Used for: DRBD replication, SAP HANA System Replication.

### Resource Agent Classes

| Class | Location | Examples |
|---|---|---|
| ocf:\<provider\>:\<type\> | /usr/lib/ocf/resource.d/ | IPaddr2, Filesystem, SAPHana |
| systemd:\<unit\> | systemd units | systemd:httpd |
| lsb:\<name\> | SysV init scripts (15 only) | lsb:apache2 |
| stonith:\<type\> | /usr/sbin/fence_* (one package per agent on 16) | fence_sbd, fence_ipmilan |

---

## Fencing (STONITH)

### Why Fencing Is Mandatory

If a node loses network but continues running, it may write to shared storage. The surviving partition cannot assume the unresponsive node has stopped. Fencing provides verified confirmation.

### SBD Architecture

- The `sbd` daemon runs on every node and monitors the SBD device and Pacemaker state
- Shared SBD disk contains a header and one slot per node
- To fence: write a POISON PILL to the target node's slot
- The target's `sbd` reads the message and self-fences (reboot or power off)
- A watchdog (hardware preferred) resets the node if `sbd` stops feeding it

SBD device count: 1 (SPOF), 3 (majority vote), diskless (watchdog only; two nodes need QDevice).

### Fencing Topology

Multiple fencing methods in priority sequence. If level 1 fails, level 2 is tried:
```
fencing_topology \
    node1: stonith_sbd stonith_ipmi \
    node2: stonith_sbd stonith_ipmi
```

---

## Quorum

### votequorum

Each node has a configurable vote count (default 1). Quorum: votes present > total_expected_votes / 2.

### Two-Node Mode

`two_node: 1` changes quorum so 1 of 2 nodes is sufficient. Split-brain risk increases -- fencing becomes critical.

### wait_for_all

`wait_for_all: 1` prevents quorum until all expected nodes have joined at least once. Prevents a single node from starting resources during cluster restart.

### Quorum Device (qdevice)

External tiebreaker vote for 2-node clusters without SBD:
```bash
zypper install corosync-qdevice corosync-qnetd
```

### no-quorum-policy

| Policy | Behavior |
|---|---|
| stop (default) | All resources stopped -- safest |
| freeze | Resources stay but no new starts |
| ignore | Operates without quorum -- dangerous |
| demote | Demotes promotable resources, stops the rest |
| fence | Fences all nodes in the partition without quorum (older name `suicide`) |

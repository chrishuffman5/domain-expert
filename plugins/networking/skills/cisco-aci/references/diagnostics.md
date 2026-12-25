# Cisco ACI Diagnostics Reference

## Health Scores

ACI uses a 0-100 health score system (higher is healthier) across all objects:

### Scope

| Object | Where to Check |
|---|---|
| Fabric | Fabric > Inventory > Fabric Health |
| Node (switch/APIC) | Fabric > Inventory > Pod > Node |
| Tenant | Tenants > [tenant] > Operational > Health |
| Application Profile | Tenants > [tenant] > Application Profiles > [app] > Health |
| EPG | Tenants > [tenant] > Application Profiles > [app] > EPGs > [epg] > Health |
| Bridge Domain | Tenants > [tenant] > Networking > Bridge Domains > [bd] > Health |

### Health Score Calculation

Scores drop as faults are raised on the object or its children, with more severe faults weighing more. Read the faults themselves instead of inferring them from the score.

### API Query for Health

```
GET /api/node/class/fabricHealthTotal.json              # Fabric health
GET /api/node/mo/uni/tn-Production.json?rsp-subtree-include=health  # Tenant health
GET /api/node/class/healthInst.json?query-target-filter=lt(healthInst.cur,"80")  # Objects below 80
```

## Faults

### Fault Lifecycle

```
Raised -> Raised-Clearing (condition resolved, waiting for clear interval) -> Cleared -> Retaining (kept for retention period) -> Deleted
```

### Fault Severity

| Severity | Impact | Example |
|---|---|---|
| Critical | Service affecting | Interface down, APIC cluster quorum loss |
| Major | Significant degradation | Contract misconfiguration, endpoint flapping |
| Minor | Non-critical issue | Minor configuration warning, approaching threshold |
| Warning | Informational | Audit log, non-impacting event |

### Fault Query Commands

```bash
# CLI on APIC
moquery -c faultInst                                    # All faults
moquery -c faultInst -f 'fault.Inst.severity=="critical"'  # Critical faults
moquery -c faultInst -f 'fault.Inst.lc=="raised"'      # Active (raised) faults
moquery -c faultDelegate                                # Delegated faults (from child objects)

# REST API
GET /api/node/class/faultInst.json
GET /api/node/class/faultInst.json?query-target-filter=eq(faultInst.severity,"critical")
GET /api/node/class/faultInst.json?query-target-filter=and(eq(faultInst.severity,"critical"),eq(faultInst.lc,"raised"))
```

### Common Fault Codes

Read each fault instance's `code`, `cause` and `descr` attributes and look the code up in the APIC system messages reference for the running release. Do not rely on a remembered code meaning.

```bash
moquery -c faultInst -f 'fault.Inst.code=="F0532"'      # All instances of one code
```

## ELAM (Embedded Logic Analyzer Module)

ELAM is a hardware-level packet capture on Nexus 9000 in ACI mode. It captures the first packet matching a trigger through the ASIC pipeline.

### ELAM Procedure

```bash
# SSH to leaf switch
# Enter ELAM shell
vsh_lc

# Select module and ASIC
module 1
debug platform internal tah elam asic 0

# Configure trigger
trigger reset
trigger init in-select 6 out-select 0

# Set match criteria (outer packet headers)
set outer ipv4 src_ip 10.1.1.100 dst_ip 10.2.2.200
# Or for VXLAN inner headers:
set inner ipv4 src_ip 10.1.1.100 dst_ip 10.2.2.200

# Start capture
start

# Wait for packet to match, then view report
status
report
```

### Reading the Report

The report shows the ingress and egress lookups, the policy (contract) result and any drop reason. Field names and supported `debug platform internal` syntax differ by switch ASIC generation; confirm with `?` on the switch.

### When to Use ELAM

- Packets are being dropped at the leaf and you need to confirm which ASIC lookup is failing
- Contract deny is suspected but not confirmed by contract hit counts
- VXLAN encapsulation issues (wrong VNI, wrong VTEP destination)
- Endpoint learning failures (packet arrives but endpoint not learned)

## Contract Hit Counts

### GUI Path

Tenants > [tenant] > Application Profiles > [app] > EPGs > [epg] > Operational > Contract

### Per-Leaf Zoning Rules

```bash
# SSH to leaf switch
show zoning-rule                           # All zoning rules on this leaf
show zoning-rule scope <vrf-vnid>          # Rules for specific VRF
```

### Interpreting Zoning Rules

Each contract between EPGs translates to one or more zoning rules on each leaf:
- Source pcTag: class ID of the source EPG
- Destination pcTag: class ID of the destination EPG
- Filter ID: references the contract filter (protocol/port match)
- Action: permit, deny, redirect, copy, log

### Verifying Contract Enforcement

```bash
# On leaf switch
show system internal policy-mgr prefix    # EPG to pcTag mappings
show system internal epm endpoint ip <ip> # Endpoint details including pcTag
show zoning-rule scope <vrf-vnid>           # Rules in the VRF; match on source and destination pcTag
```

## Endpoint Reachability

### Endpoint Query

```bash
# APIC CLI
fabric <node-id> show endpoint detail                # All endpoints on a node
fabric <node-id> show endpoint ip <ip>               # Specific endpoint
fabric <node-id> show endpoint mac <mac>             # Specific MAC

# moquery
moquery -c fvCEp -f 'fv.CEp.ip=="10.1.1.5"'         # Find by IP
moquery -c fvCEp -f 'fv.CEp.mac=="00:50:56:XX:XX:XX"'  # Find by MAC

# REST API
GET /api/node/class/fvCEp.json?query-target-filter=eq(fvCEp.ip,"10.1.1.5")
```

### Endpoint Flags

| Flag | Meaning |
|---|---|
| L (Local) | Endpoint learned locally on this leaf |
| R (Remote) | Endpoint learned remotely via COOP |
| P (Peer) | Endpoint on vPC peer leaf |
| S (Static) | Statically configured endpoint |

### Endpoint Troubleshooting

```bash
# Check if endpoint is bouncing
fabric <node-id> show endpoint statistics               # Look for move count

# Check COOP on spine
fabric <spine-id> show coop internal info ip <ip>       # COOP entry for IP

# Check ARP/ND table
fabric <node-id> show ip arp vrf <tenant>:<vrf>

# Endpoint tracker (if enabled)
moquery -c fvTrackEp
```

## Central CLI

APIC provides a centralized CLI for running commands across fabric nodes:

```bash
# Run command on specific node(s)
fabric 101 show bgp summary                 # Single node
fabric 101-105 show bgp summary             # Range of nodes
fabric 101,103,105 show bgp summary         # Comma-separated list

# Run on all leaves
fabric leaf show interface status

# Run on all spines
fabric spine show isis adjacency

# Common diagnostic commands via Central CLI
fabric <node-id> show vlan extended          # VLAN to EPG mapping
fabric <node-id> show lldp neighbors         # Physical connectivity
fabric <node-id> show port-channel summary   # Port-channel status
fabric <node-id> show vpc                    # vPC status
```

## Atomic Counters

Atomic counters are off by default from 6.1(1) and deprecated from 6.1(2); use them only on older releases or where already enabled.

Atomic counters measure packet drops between two EPGs or endpoints at the leaf level:

### Configuration

```
Fabric > Fabric Policies > Policies > Troubleshooting > Atomic Counter Policy
```

### Interpretation

- **TX Count**: Packets sent from source leaf
- **RX Count**: Packets received at destination leaf
- **Drop Count**: TX - RX = fabric drops
- Captures over a configurable time window (default 5 minutes)
- Useful for detecting fabric-level packet loss (bad optics, overloaded spine)

## Troubleshooting Workflow

1. **Check health scores**: Start at fabric level, drill into degraded objects
2. **Query faults**: Filter for critical/major raised faults on affected objects
3. **Verify endpoint**: Confirm endpoint is learned on correct leaf with correct EPG classification
4. **Check contracts**: Verify zoning rules and hit counts between source and destination EPGs
5. **ELAM capture**: If contract/forwarding issue suspected, capture packet at ingress leaf
6. **Check fabric links**: Verify all leaf-spine links are up, no CRC errors or interface drops
7. **Verify access policies**: Confirm VLAN pool, domain, AAEP, interface policy group chain is complete

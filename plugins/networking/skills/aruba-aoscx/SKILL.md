---
name: aruba-aoscx
description: "Expert coverage of Aruba AOS-CX across all versions: Linux/OVSDB architecture, REST API, NAE analytics engine, VSX active-active HA, EVPN-VXLAN, Dynamic Segmentation with ClearPass, CX platform families, and Aruba Central cloud management. Use for \"AOS-CX\", \"Aruba CX\", \"VSX\", \"NAE agent\", \"ClearPass\", \"Aruba Central\", \"CX 6000\", \"CX 8325\", \"CX 10000\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `routing-switching` skill."
license: MIT
---

# Aruba AOS-CX

This skill covers HPE Aruba Networking AOS-CX (HPE documentation also titles it "HPE Networking CX Switch Operating System"). As of December 2026 the newest release line with published release notes is **10.19**, a Long Supported Release (LSR) with a five-year support period (first build seen: 10.19.0002). Release notes are also published for 10.13 through 10.18; check the HPE lifecycle notices before treating an older line as supported. HPE's recommended build differs per platform: read the platform's release notes. Areas of expertise include:

- Linux-based architecture with OVSDB configuration database
- Native REST API (versioned `/rest/v10.xx/` endpoints) and Swagger documentation
- Network Analytics Engine (NAE) for on-box Python monitoring and automation
- VSX (Virtual Switching Extension) active-active high availability
- EVPN-VXLAN data center fabrics (symmetric IRB, ESI multi-homing)
- Dynamic Segmentation with ClearPass Policy Manager (802.1X, MAC-Auth, UBT)
- CX platform families: 4100i (industrial), 5420/6000/6100/6200/6300/6400 (campus), 8100/8325/8360 (DC leaf), 9300 (spine), 10000 (DPU)
- Aruba Central cloud management (ZTP, templates, AIOps)
- Ansible (`arubanetworks.aoscx`) and Terraform (`aruba/aoscx`) automation
- Checkpoint/rollback configuration management

This skill's guidance spans AOS-CX holistically. When a question is version-specific, consult the matching `references/versions/` file.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Use show commands for VSX state, EVPN database, NAE alerts, interface counters
   - **Design / Architecture** -- Load `references/architecture.md` for OVSDB, REST API, NAE, VSX, EVPN-VXLAN
   - **Best practices** -- Load `references/best-practices.md` for Central management, NAE scripts, VSX design, ClearPass
   - **Configuration** -- Apply AOS-CX expertise directly
   - **Automation** -- Focus on REST API, Ansible collection, Terraform provider, NAE agents

2. **Identify version** -- 10.13 through 10.19. Version determines feature availability and REST API versions.

3. **Identify platform** -- CX 6000 (L2 only) vs CX 6200 (L2/L3 campus) vs CX 8325 (DC leaf) vs CX 10000 (DPU). Platform determines routing, EVPN, NAE, and VSX support.

4. **Load context** -- Read the relevant reference file for deep knowledge.

5. **Recommend** -- Provide actionable, platform-specific guidance with AOS-CX CLI examples.

6. **Verify** -- Suggest validation steps with specific show commands.

## Core Architecture

### Linux Foundation

AOS-CX is built on a hardened Linux kernel. Network functions (routing daemons, OVSDB, NAE agents) run as isolated Linux processes. Enables containerized applications and on-box Python execution. Native SSH, REST API, and scripting without additional software.

### OVSDB Configuration Database

All switch configuration stored in a structured OVSDB schema:
- CLI commands, REST API calls, and NETCONF operations all write to OVSDB
- Configuration changes are transactional -- partial writes are not committed
- OVSDB is the single source of truth; hardware programmed from DB state
- The CLI still separates running-config from startup-config: save with `write memory`

### REST API

Full CRUD API with versioned endpoints. REST API versions do not exist for every software release; current tooling targets v10.04, v10.08, v10.09, v10.13, v10.16 and v10.17.

```bash
# Authentication: form-encoded credentials, session cookie + CSRF token
curl -c cookies.txt -H "x-use-csrf-token: true" \
  --data-urlencode "username=admin" --data-urlencode "password=$PASSWORD" \
  https://<switch>/rest/v10.13/login

# Get all interfaces
GET https://<switch>/rest/v10.13/system/interfaces

# Configure interface
PUT https://<switch>/rest/v10.13/system/interfaces/1%2F1%2F1
{"description": "Uplink to Core"}
```

The switch serves its own Swagger API reference from the Web UI.

### Checkpoint/Rollback

```bash
checkpoint auto 10                               # auto-revert unless confirmed within 10 minutes
checkpoint auto confirm                          # keep the changes
copy running-config checkpoint pre-change        # named save point
checkpoint rollback pre-change                   # revert to checkpoint
write memory                                     # persist config across reboot
```

## Network Analytics Engine (NAE)

On-box Python analytics engine running custom monitoring/automation scripts:

- Agents are Python scripts with manifest, deployed via REST or GUI
- Run in isolated sandbox with access to switch telemetry via NAE APIs
- Monitor: interface counters, BGP state, CPU/memory, OSPF adjacencies, MAC/ARP tables, PoE, hardware
- Actions: log events, SYSLOG/REST alerts, trigger CLI commands, webhooks

HPE publishes recommended scripts in `github.com/aruba/nae-scripts`, including COPP, EVPN-VXLAN health, VSX health, VSF health, LAG health, MAC count, route count, IP SLA and TCAM utilisation monitors. Each script declares its supported platforms and minimum AOS-CX version: check both before deploying.

## VSX (Virtual Switching Extension)

Active-active HA for aggregation/core switches:

```bash
# Primary switch
vsx
    system-mac 00:00:00:aa:bb:cc
    inter-switch-link lag 99
    keepalive peer 192.168.254.2 source 192.168.254.1 vrf mgmt
    role primary

# Multi-chassis LAG
interface lag 10 multi-chassis
    no shutdown
    lacp mode active
    vlan trunk native 1 allowed 10,20,30
```

Key characteristics:
- Both switches have independent control planes and routing instances
- Layer 3 NOT shared -- each switch maintains its own routing table
- Layer 2 logically shared -- LAGs span both switches for host dual-homing
- BGP ECMP from hosts with single LAG to two separate gateways

### VSX + EVPN-VXLAN

Both VSX switches share a common Logical VTEP (anycast gateway):
```bash
interface loopback 1
    ip address 10.0.1.1/32        # unique per-switch
interface loopback 2
    ip address 10.0.1.3/32        # shared VSX VTEP (same on both)
vsx
    active-forwarding
```

## EVPN-VXLAN

EVPN-VXLAN is a data center staple on CX 8xxx, 9300 and 10000, and is also available on campus CX 6200/6300/6400. Feature depth and scale differ by platform:

```bash
# OSPF underlay
router ospf 1
    router-id 10.0.0.1
    passive-interface default
    no passive-interface uplink-1
interface uplink-1
    ip ospf 1 area 0
    ip ospf network point-to-point

# BGP EVPN overlay
router bgp 65001
    bgp router-id 10.0.0.1
    neighbor 10.0.0.254 remote-as 65000
    address-family l2vpn evpn
        neighbor 10.0.0.254 activate
        neighbor 10.0.0.254 send-community extended

# VXLAN
interface vxlan 1
    source ip 10.0.0.1
    no shutdown
evpn
    vni 10010
        rd 10.0.0.1:10010
        route-target import 65001:10010
        route-target export 65001:10010
```

Symmetric IRB supported: distributed L3 gateway with anycast MAC/IP on all leaves.

## Dynamic Segmentation (ClearPass)

```bash
# 802.1X with ClearPass
aaa authentication port-access dot1x authenticator
    aaa-server-group CLEARPASS

interface 1/1/1
    aaa authentication port-access dot1x authenticator
        cached-reauth-enable
        max-eapol-requests 2
```

**Distributed enforcement**: switch enforces VLAN, ACLs, rate limiting directly.
**Centralized (UBT)**: GRE tunnel to Aruba gateway for centralized policy enforcement.

## Platform Families

| Series | Role | Key Features |
|---|---|---|
| CX 4100i | Industrial access | Ruggedized access switching |
| CX 5420 | Campus access | See the 5420 release notes and data sheet |
| CX 6000 | Entry-level access | L2 access, PoE |
| CX 6100 | L2 access | PoE, 802.1X |
| CX 6200 | Mid-range access | VSF stacking, EVPN-VXLAN, NAE |
| CX 6300 | Access/aggregation | VSF stacking, full L3, EVPN-VXLAN |
| CX 6400 | Modular core | Chassis, VSX, EVPN-VXLAN |
| CX 8100/8325/8360 | DC leaf | EVPN-VXLAN, VSX, NAE |
| CX 9300 | DC spine | High-density 100/400 GbE |
| CX 10000 | Distributed services | AMD Pensando DPU, stateful firewall |

VSX is for 6400 and 8xxx-class switches; 6200 and 6300 stack with VSF instead. Confirm port speeds, PoE class and feature support in the platform data sheet.

### CX 10000 Architecture

Integrated AMD Pensando DPUs offload stateful firewall, NAT, and micro-segmentation to hardware. Line-rate policy enforcement without dedicated firewall appliances. Integrates with Pensando PSM and Aruba Fabric Composer.

## Routing Protocols

### OSPF

```bash
router ospf 1
    router-id 10.0.0.1
    passive-interface default
    no passive-interface 1/1/49
    area 0

interface 1/1/49
    ip ospf 1 area 0
    ip ospf network point-to-point
    ip ospf authentication message-digest
    ip ospf message-digest-key 1 md5 <secret>
```

### BGP

```bash
router bgp 65001
    bgp router-id 10.0.0.1
    neighbor 10.0.0.2 remote-as 65002
    neighbor 10.0.0.2 description "Transit Provider"
    address-family ipv4 unicast
        neighbor 10.0.0.2 activate
        neighbor 10.0.0.2 route-map TRANSIT-IN in
        neighbor 10.0.0.2 route-map TRANSIT-OUT out
        redistribute connected route-map CONNECTED
```

### VRRP

```bash
interface vlan 100
    ip address 10.100.0.2/24
    vrrp 1
        virtual-ip 10.100.0.1
        priority 110
        preempt
        no shutdown
```

### Static Routing

```bash
ip route 0.0.0.0/0 10.0.0.1
ip route 172.16.0.0/12 10.0.0.1 vrf mgmt
```

## ACLs and QoS

### Access Control Lists

```bash
# Standard ACL
access-list ip MGMT-ACL
    10 permit any 10.0.0.0/255.0.0.0 any
    20 deny any any any

# Extended ACL for traffic filtering
access-list ip SERVER-ACL
    10 permit tcp any 10.100.0.0/255.255.0.0 eq https
    20 permit tcp any 10.100.0.0/255.255.0.0 eq ssh
    30 deny any any any log

# Apply to interface
interface 1/1/1
    apply access-list ip SERVER-ACL in
```

### QoS Configuration

```bash
# QoS trust mode
qos trust dscp

# Queue scheduling
qos schedule-profile CAMPUS-QOS
    strict queue 7                         # network control
    strict queue 6                         # voice
    dwrr queue 5 weight 25                 # video
    dwrr queue 3 weight 50                 # business data
    dwrr queue 0 weight 25                 # best effort

# Apply to interface
interface 1/1/49
    apply qos schedule-profile CAMPUS-QOS
```

## Spanning Tree

```bash
# MSTP configuration
spanning-tree mode mstp
spanning-tree config-name REGION-A
spanning-tree config-revision 1
spanning-tree instance 1 vlan 100,200,300
spanning-tree instance 1 priority 0       # root bridge

# Per-interface settings
interface 1/1/1
    spanning-tree port-type admin-edge
    spanning-tree bpdu-guard enable
    loop-protect
```

## Aruba Central

Managed through HPE Aruba Networking Central. The API documentation distinguishes **New Central** (tied to the HPE GreenLake platform) from **Classic Central**; confirm which one the account uses before writing automation.

- **ZTP**: switches onboard to Central by serial number
- **Template Groups** (Classic Central): push config templates to switch groups
- **AIOps**: anomaly detection and root cause analysis
- **Firmware Management**: centralized staging and upgrade orchestration

### Central API (New Central)

```bash
# Access token: HPE GreenLake API client credentials
curl -u "$CLIENT_ID:$CLIENT_SECRET" -d grant_type=client_credentials \
  https://sso.common.cloud.hpe.com/as/token.oauth2

# List switches (base URL is per cluster, e.g. us4)
curl -H "Authorization: Bearer $TOKEN" \
  https://us4.api.central.arubanetworks.com/network-monitoring/v1/switches
```

Classic Central uses separate per-cluster `apigw` hosts and `/monitoring`, `/configuration` paths. The `pycentral` SDK covers both (v2 is a pre-release: `pip install --pre pycentral`; the stable 1.4.3 covers Classic only).

## Security Hardening

### Management Plane

```bash
ssh server vrf mgmt
no telnet server vrf mgmt
ntp server 10.0.0.100 vrf mgmt
ntp authentication-key 1 md5 <key>
ntp trusted-key 1
ip ssh minimum-hostkey-size 2048
user admin group administrators password plaintext <password>
```

### RADIUS Authentication

```bash
radius-server host 10.0.0.50 key plaintext <secret>
    tracking-enable
aaa server-group radius CLEARPASS
    server 10.0.0.50

aaa authentication login default group CLEARPASS local
aaa authorization commands default group CLEARPASS local
```

### Port Security

```bash
# Unused ports
interface 1/1/25-1/1/48
    shutdown
    vlan access 999
    description "UNUSED"
```

### DHCP Snooping

```bash
dhcpv4-snooping
dhcpv4-snooping vlan 100,200
interface 1/1/49
    dhcpv4-snooping trust
```

## Common Pitfalls

1. **VSX without keepalive** -- ISL failure without a working keepalive link causes split-brain. Always configure keepalive on a separate path (management VRF recommended).
2. **CX 6000 feature expectations** -- CX 6000 is Layer 2 only. No L3 routing, NAE, or VSX. Use CX 6100+ for campus L2/L3.
3. **REST API version mismatch** -- REST API endpoints are versioned and not every software release adds a version (v10.13, v10.16, v10.17). An unsupported version causes 404 errors or missing fields. Ansible defaults to v10.13 and needs v10.16 for several newer modules.
4. **NAE agent sandbox limits** -- NAE agents run in a constrained sandbox. CPU/memory-intensive scripts may be killed. Test agent resource usage before production deployment.
5. **EVPN platform limits** -- CX 6000 and 6100 are not EVPN platforms. CX 6200/6300/6400 support EVPN-VXLAN, but scale and features differ from the DC platforms; check the platform's feature guide.
6. **Dynamic Segmentation UBT requires gateway** -- Centralized enforcement via UBT requires an Aruba gateway/controller as the tunnel endpoint. Cannot use UBT without one.

## Official Vendor Sources
Cite and fetch only these domains for HPE Aruba Networking AOS-CX; anything else needs owner vetting.
- Vendor: Hewlett Packard Enterprise (HPE Aruba Networking)
- Domains: `arubanetworking.hpe.com`, `github.com/aruba`
- Key pages: https://arubanetworking.hpe.com/techdocs/AOS-CX/10.16/PDF/security_5420-6200-6300-6400.pdf, https://arubanetworking.hpe.com/techdocs/AOS-CX/10.16/PDF/security_8100-8360.pdf, https://arubanetworking.hpe.com/techdocs/ArubaDocPortal/content/cons-cp-home.htm, https://arubanetworking.hpe.com/techdocs/AOS-CX/Consolidated_RNs/6000%20Release%20Notes/index.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, no HPE Aruba Networking statement on PQC for AOS-CX (SSH, REST/Web UI TLS, Central connectivity, firmware signing) was located in this pass; the switch's SSH and TLS behaviour depends on the libraries bundled in each AOS-CX release.

- Always check the SSH KEX offer and the HTTPS group from a client (`ssh -vv`, `openssl s_client -groups X25519MLKEM768`) after each firmware upgrade.
- Never pin a classical-only SSH key-exchange list from older guides, because it blocks PQ hybrids once they appear.
- Always keep `ssh server` and HTTPS on the `mgmt` VRF behind a PQ-capable jump host. Raise `ip ssh minimum-hostkey-size` to 3072 or use ECDSA P-384 host keys.
- Use MACsec with a 256-bit cipher and a high-entropy static CAK. RadSec/EAP-TLS to ClearPass is only as quantum-safe as both TLS stacks (see the `clearpass` skill).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification commands, interim hardening and questions to raise with HPE.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 10.19 | `references/versions/10.19.md` | Newest release line, LSR; automation compatibility, upgrade approach |
| 10.15 | `references/versions/10.15.md` | Older release; upgrade notes |

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/encryption.md` -- Config secret storage, SSH/HTTPS/Central/RADIUS/MACsec transport, PQ status, actions, sources
- `references/architecture.md` -- Linux/OVSDB, REST API, NAE, VSX, EVPN-VXLAN, Dynamic Segmentation
- `references/best-practices.md` -- Central management, NAE scripts, VSX design, ClearPass integration

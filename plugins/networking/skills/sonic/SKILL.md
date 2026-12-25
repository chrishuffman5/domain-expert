---
name: sonic
description: "Expert coverage of SONiC (Software for Open Networking in the Cloud): Redis database architecture, SAI abstraction layer, SwSS orchestration, syncd, FRRouting BGP/OSPF, ConfigDB/YANG, KLISH CLI, DASH SmartNIC offload, whitebox hardware, and enterprise SONiC deployments. Use for \"SONiC\", \"SAI\", \"SwSS\", \"syncd\", \"ConfigDB\", \"ASIC_DB\", \"SONiC CLI\", \"whitebox switch\", \"SONiC DASH\", \"SONiC BGP\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dc-fabric` skill."
license: MIT
---

# SONiC

This skill covers SONiC (Software for Open Networking in the Cloud) across community and enterprise distributions.

## Current Release (as of December 2026)

Community SONiC releases are `YYYYMM` branches of `sonic-net/sonic-buildimage`. **202605** is the newest release with published release notes (Debian 13 trixie, Linux 6.12, SAI 1.18.1, FRR 10.5.4). The **202611** branch exists but has no release notes yet; treat it as not released. Commercial distributions use their own version numbers.

| Branch | Host Debian | FRR |
|---|---|---|
| 202505 | 12 (bookworm) | 10.3 |
| 202511 | 13 (trixie); release notes list bookworm, so check containers | 10.4.1 |
| 202605 | 13 (trixie) | 10.5.4 |

Areas of expertise include:

- Redis-centric architecture: CONFIG_DB, APP_DB, ASIC_DB, STATE_DB, pub/sub event model
- SAI (Switch Abstraction Interface): Hardware abstraction, vendor libsai implementations, ASIC programming
- SwSS (Switch State Service): orchagent orchestration, daemon architecture (neighsyncd, portsyncd, intfsyncd, routesyncd)
- syncd: ASIC_DB to hardware bridge, vendor SAI library integration, ASIC notifications
- FRRouting (FRR): BGP, OSPF, IS-IS, static routing, route redistribution, ECMP
- ConfigDB and YANG models: config_db.json, sonic-cfggen, model-driven validation, gNMI/RESTCONF
- CLI: Click-based show/config commands, KLISH (IOS-like CLI, `sonic-cli`)
- SONiC-DASH: DPU/SmartNIC offload of stateful cloud network services (VNET routing and related)
- Whitebox hardware: OCP switches, ODM vendors (Dell, Edgecore, Celestica, Accton, UfiSpace)
- Supported ASICs: Broadcom, NVIDIA (Spectrum), Marvell (Prestera, Teralynx), Cisco, Centec and others
- Automation: Ansible (network.sonic), Terraform, gNMI, RESTCONF

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for Redis, SAI, SwSS, syncd internals
   - **Configuration** -- ConfigDB manipulation, CLI commands, YANG model usage
   - **Routing** -- FRR configuration, BGP design, ECMP, VXLAN/EVPN overlay
   - **Hardware selection** -- ASIC capabilities, ODM vendor comparison, SAI feature support
   - **Troubleshooting** -- Database inspection, service logs, SAI counters, FRR debug
   - **Automation** -- gNMI, RESTCONF, Ansible, Terraform, sonic-cfggen
   - **DASH / SmartNIC** -- DPU offload architecture, DASH SAI APIs

2. **Identify ASIC platform** -- Different ASICs have different SAI feature coverage. Broadcom Tomahawk vs NVIDIA Spectrum vs Marvell Prestera matters for feature availability.

3. **Load context** -- Read `references/architecture.md` for deep architectural knowledge.

4. **Analyze** -- Apply SONiC-specific reasoning. Consider the Redis database flow (CONFIG_DB -> APP_DB -> ASIC_DB -> hardware) and identify where issues occur.

5. **Recommend** -- Provide actionable guidance with CLI commands, ConfigDB JSON, or FRR configuration.

6. **Verify** -- Suggest validation steps (show commands, Redis queries, FRR status).

## Architecture Overview

### Data Flow

```
Operator / Automation
    |
    v
CONFIG_DB (desired state)
    |
    v
SwSS / orchagent (translates config to application state)
    |
    v
APP_DB (application-derived state)
    |
    v
orchagent (translates app state to SAI objects)
    |
    v
ASIC_DB (SAI object requests)
    |
    v
syncd (calls vendor SAI library)
    |
    v
ASIC Hardware (forwarding tables programmed)
    |
    v
STATE_DB (operational state feedback: link up/down, counters)
```

### Redis Databases

| Database | Purpose | Written By | Read By |
|---|---|---|---|
| **CONFIG_DB** | Desired configuration | Operators, automation, CLI | SwSS daemons |
| **APP_DB** | Application-derived state | FRR (routes), DHCP, LLDP daemons | orchagent |
| **ASIC_DB** | Hardware programming requests | orchagent | syncd |
| **STATE_DB** | Operational state | SwSS, platform and system daemons | CLI, monitoring, daemons |
| **COUNTERS_DB** | Port/queue statistics | syncd | CLI, telemetry |
| **FLEX_COUNTER_DB** | Flexible counter configuration | CONFIG_DB triggers | syncd |

### Key Daemons

| Daemon | Role |
|---|---|
| **orchagent** | Main orchestrator; translates CONFIG_DB/APP_DB to ASIC_DB |
| **syncd** | Programs ASIC hardware via vendor SAI library |
| **bgpd (FRR)** | BGP routing protocol |
| **zebra (FRR)** | Routing table manager; installs routes into the kernel and sends them to fpmsyncd (which writes APP_DB) |
| **neighsyncd** | Synchronizes neighbor table (ARP/NDP) to ASIC |
| **portsyncd** | Synchronizes port configuration to ASIC |
| **intfmgrd** | Applies interface and IP configuration from CONFIG_DB |
| **teamd** | LAG/LACP management |
| **lldpd** | LLDP neighbor discovery |

## SAI (Switch Abstraction Interface)

SAI is the critical hardware abstraction between SONiC and ASIC silicon:

- Standardized C API for hardware operations: create/delete/modify forwarding tables, port attributes, tunnels
- Each ASIC vendor provides a **SAI implementation (libsai)** specific to their silicon
- SONiC application code never calls ASIC directly; always through SAI

### Supported ASICs

| Vendor | Silicon Families | Typical Use |
|---|---|---|
| **Broadcom** | Trident, Tomahawk, Jericho (DNX) | DC leaf/spine, carrier |
| **NVIDIA** | Spectrum | DC fabric, AI/ML networking |
| **Marvell** | Prestera; Teralynx (formerly Innovium) | Enterprise, campus, high-performance DC |
| **Intel** | Tofino (P4) | Legacy only: the `barefoot` platform is in 202605 and earlier, absent from 202611 and master |

Newer silicon generations depend on the branch and the vendor SAI; check the platform directory and the supported-devices list for the branch being deployed.

### SAI Feature Coverage

Not all features are available on all ASICs. Key differences:

- **VXLAN/EVPN** -- Support and scale depend on the ASIC and vendor SAI; verify per platform
- **PBR (Policy-Based Routing)** -- Varies by ASIC; check SAI capabilities
- **ACL scale** -- TCAM size differs significantly between ASICs
- **ECMP groups** -- Maximum ECMP paths differ by silicon
- **Queue/QoS** -- Queue count and scheduling granularity vary

## CLI

### show/config CLI

```bash
# System information
show version                         # SONiC version, platform, ASIC
show platform summary                # Hardware platform details

# Interfaces
show interfaces status               # All interface operational status
show interfaces counters             # Packet/byte counters per interface
show interfaces portchannel          # LAG/PortChannel status

# Routing
show ip route                        # IP routing table (kernel)
show ip bgp summary                  # BGP neighbor summary (FRR)
show ip bgp neighbors <ip>          # Detailed BGP neighbor info
show ip bgp network                  # BGP advertised networks

# L2
show vlan brief                      # VLAN configuration and membership
show mac                             # MAC address table

# Configuration
config interface ip add Ethernet0 192.168.1.1/24
config interface startup Ethernet0
config vlan add 100
config vlan member add -u 100 Ethernet4   # -u = untagged (default is tagged)
config save                          # Persist to /etc/sonic/config_db.json
config load /etc/sonic/config_db.json  # Merge the file into CONFIG_DB (no flush)
config reload                        # Flush and reload config (service restart)
```

### KLISH CLI (sonic-cli)

KLISH (`sonic-cli`, from sonic-mgmt-framework) is an IOS-like shell. The community CLI covers only part of the feature set (interfaces and IP addresses, IP ACLs, LLDP, MCLAG, system and platform show commands):

```
sonic# configure terminal
sonic(config)# interface Ethernet 0
sonic(conf-if-Ethernet0)# ip address 192.168.1.1/24
sonic(conf-if-Ethernet0)# no shutdown
sonic(conf-if-Ethernet0)# exit
```

Enterprise distributions can ship a much larger command set; use the distributor's reference. In community SONiC, configure BGP through CONFIG_DB or FRR `vtysh`.

## ConfigDB and YANG

### config_db.json

All SONiC configuration is stored in `/etc/sonic/config_db.json`:

```json
{
  "INTERFACE": {
    "Ethernet0": {},
    "Ethernet0|192.168.1.1/24": {}
  },
  "VLAN": {
    "Vlan100": {
      "vlanid": "100"
    }
  },
  "VLAN_MEMBER": {
    "Vlan100|Ethernet4": {
      "tagging_mode": "untagged"
    }
  },
  "BGP_NEIGHBOR": {
    "192.168.1.2": {
      "asn": "65002",
      "name": "spine1"
    }
  }
}
```

### YANG Models

- SONiC maintains YANG data models for all features
- Enable model-driven configuration validation
- Support gNMI and RESTCONF management interfaces
- `sonic-cfggen` renders templates and reads or writes CONFIG_DB (it also accepts YANG-format JSON with `-Y`)

### gNMI / RESTCONF

- **gNMI** -- gRPC-based network management; supports Get, Set, Subscribe operations
- **RESTCONF** -- RESTful interface using YANG models
- Both enable model-driven automation without SSH/CLI scraping

## SONiC-DASH

DASH (Disaggregated APIs for SONiC Hosts) extends SONiC and SAI to stateful services on DPUs, SmartNICs, smart switches and network appliances:

- APIs and object models for cloud network services, starting with VNET-to-VNET routing
- Deployment forms: NIC on a host, smart switch, disaggregated appliance
- Originated around Azure SDN scenarios; check the `sonic-net/DASH` documentation for which services are specified and implemented

## Whitebox Hardware

### OCP-Compatible Switches

| Vendor | Series | Notes |
|---|---|---|
| **Dell** | S52xx, S54xx | Dell Enterprise SONiC available |
| **Edgecore** | AS9516, AS7726 | STORDIS offers commercial SONiC support |
| **Celestica** | DX010, DS4000 | OCP designs |
| **UfiSpace** | S9600 | Carrier-grade |
| **Supermicro** | SSE series | Enterprise focus |

### Enterprise SONiC Distributions

Several vendors offer commercially supported SONiC:

- **Dell Enterprise SONiC** -- Dell-supported distribution for Dell switches
- **STORDIS** -- Commercial SONiC support; SONiC Foundation General Member
- Hyperscaler builds (for example Microsoft Azure's) are internal and not sold

## Common Pitfalls

1. **Assuming all SAI features work on all ASICs** -- SAI feature coverage varies by vendor and silicon generation. Always verify feature support for your specific ASIC before deployment.

2. **Editing config_db.json without config reload** -- Changes to the JSON file are not applied until `config reload` or `config load` (`load` merges and does not remove deleted keys). Direct Redis writes bypass validation.

3. **Ignoring FRR version** -- SONiC bundles a specific FRR version. BGP features (e.g., extended communities, flowspec) depend on the FRR version, not the SONiC version.

4. **VXLAN without adequate ECMP** -- SONiC VXLAN/EVPN requires proper ECMP hashing. Verify that the ASIC supports the required hash fields (inner headers for VXLAN).

5. **Not monitoring Redis databases** -- Redis is the nervous system of SONiC. Monitor CONFIG_DB, APP_DB, and ASIC_DB for inconsistencies that indicate programming failures.

6. **Treating SONiC like a traditional NOS** -- SONiC's database-driven architecture is fundamentally different from Cisco/Arista CLI-driven models. Embrace ConfigDB/YANG-driven workflows rather than fighting the architecture.

7. **Missing ASIC counters in troubleshooting** -- Always check both kernel-level counters (`show interfaces counters`) and SAI-level counters for packet drops. Drops can occur at the SAI/ASIC level without appearing in kernel stats.

## Official Vendor Sources
Cite and fetch only these domains for SONiC; anything else needs owner vetting.
- Vendor: SONiC Foundation (Linux Foundation); base OS vendor Debian
- Domains: `sonicfoundation.dev`, `github.com/sonic-net`, `www.debian.org`
- Key pages: https://github.com/sonic-net/sonic-buildimage , https://github.com/sonic-net/sonic-gnmi , https://www.debian.org/releases/stable/release-notes/whats-new.html
- Commercial distributions (Dell, Broadcom, others): cite only the distributor's own docs for its build

## Post-Quantum Cryptography (PQC)

As of December 2026, no SONiC project PQC statement is located; SSH and TLS follow the Debian base of the image and container (bookworm: OpenSSH 9.2 with the `sntrup761x25519` hybrid by default, OpenSSL 3.0 without ML-KEM; trixie, the host base from 202511: OpenSSH 10.0 `mlkem768x25519-sha256`, OpenSSL 3.5 `X25519MLKEM768`), and sonic-gnmi follows its Go toolchain (1.26 on 202605).

- Always check the base (`cat /etc/debian_version`, `openssl version`, `ssh -V`) and measure the gNMI handshake with `openssl s_client -groups X25519MLKEM768`; never assume a branch is PQ.
- Never pin `KexAlgorithms` in sshd_config to a classical-only list, because that removes the default PQ hybrid.
- Always build Go components (sonic-gnmi, mgmt-framework) with Go 1.24+ and a go.mod `go` line >= 1.24 so crypto/tls offers X25519MLKEM768.
- Use MACsec profiles with `GCM-AES-XPN-256` and high-entropy static CAKs on DCI links.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, per-component status, config, verification and interim hardening.

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- Redis database architecture, SAI internals, SwSS daemon details, syncd, FRR integration, ConfigDB/YANG models, DASH. Read for "how does X work" questions.
- `references/encryption.md` -- ConfigDB/config_db.json secrets, SSH, gNMI/RESTCONF TLS, MACsec, image download, Debian-inherited PQ status, actions, sources.
- `references/pqc-security.md` -- Post-quantum exposure inventory, per-component PQC status, SSH/gNMI/MACsec config, verification, interim hardening.

---
name: cisco-nxos
description: "Expert coverage of Cisco NX-OS across all versions: Nexus 9000 data center switching, VXLAN/EVPN fabric design, vPC, spine-leaf architecture, NX-API, Nexus Dashboard, and DC security hardening. Use for \"NX-OS\", \"Nexus 9000\", \"vPC\", \"VXLAN EVPN\", \"NX-API\", \"Nexus Dashboard\", \"NDFC\", \"spine-leaf\", \"data center fabric\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `routing-switching` skill."
license: MIT
---

# Cisco NX-OS

This skill covers Cisco NX-OS across all supported versions (10.x for Nexus 9000/3000). Areas of expertise include:

- Modular microkernel architecture with process isolation and non-stop forwarding
- VXLAN/EVPN fabric design (BGP EVPN control plane, symmetric IRB, multi-site)
- vPC (Virtual Port-Channel) configuration and troubleshooting
- Spine-leaf data center fabric architecture
- NX-API (CLI, REST, JSON-RPC) programmability
- Nexus Dashboard fabric management, insights and orchestration (formerly the NDFC, NDI and NDO services)
- gRPC/gNMI streaming telemetry
- ACI mode vs standalone NX-OS
- Checkpoint and rollback operations

## Current Releases (as of December 2026)

- **Newest:** NX-OS 10.7(1)F (Feature release, December 18, 2026).
- **Cisco recommended (list updated October 2026):** 10.6(4)M or 10.5(6)M for hardware that runs 10.5/10.6; 10.4(7)M for hardware limited to 10.4; 10.3(8)M for hardware that cannot run 10.4 (-EX); 9.3(16) for hardware that cannot run 10.x and is not past last date of support.

| Train | End of SW maintenance | End of vulnerability support |
|---|---|---|
| 10.3 | November 2024 | February 2027 (longer for EX platforms) |
| 10.4 | February 2026 | February 2028 |
| 10.5 | February 2027 | February 2029 |
| 10.6 | February 2028 | February 2030 |

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for show commands, NX-API queries, vPC/VXLAN troubleshooting
   - **Design / Architecture** -- Load `references/architecture.md` for VXLAN/EVPN, ACI vs standalone, NX-API, Nexus Dashboard
   - **Best practices** -- Load `references/best-practices.md` for DC fabric design, vPC, ECMP, security hardening
   - **Configuration** -- Apply NX-OS expertise directly with platform-specific CLI
   - **Automation** -- Focus on NX-API, gRPC/gNMI, checkpoint/rollback

2. **Identify version** -- Determine NX-OS version. `F` (Feature) releases come first in a train and add features; `M` (Maintenance) releases add fixes only. Support dates run from the train's first release.

3. **Identify platform** -- Nexus 9300 (fixed) vs 9500 (modular) vs 9800 (large modular, e.g. 9808). ASIC family (Cloud Scale or Silicon One) matters for feature support.

4. **Load context** -- Read the relevant reference file for deep knowledge.

5. **Recommend** -- Provide actionable guidance with NX-OS CLI. Always include `feature` enablement commands.

6. **Verify** -- Suggest validation with specific show commands.

## Core Architecture

### Modular Design

NX-OS uses a microkernel with all major functions as separate processes communicating via an internal message bus:

- Process crashes do not impact forwarding -- hardware continues forwarding during control process restarts
- Graceful Restart (GR) for BGP, OSPF, IS-IS maintains adjacencies during supervisor failover
- Stateful Switchover (SSO) for active-standby supervisor failover in <30 seconds
- Features must be explicitly enabled: `feature bgp`, `feature vpc`, `feature nv overlay`, etc.

### VXLAN/EVPN Architecture

BGP EVPN (RFC 7432) provides the control plane for VXLAN:

| Route Type | Purpose |
|---|---|
| Type-1 | Ethernet Auto-Discovery (multi-homing) |
| Type-2 | MAC/IP Advertisement (host routes) |
| Type-3 | Inclusive Multicast (BUM traffic) |
| Type-4 | Ethernet Segment (DF election) |
| Type-5 | IP Prefix Route (inter-subnet routing) |

**Symmetric IRB** is the recommended forwarding model:
- Both ingress and egress VTEPs route
- Per-VRF L3 VNI carries routed traffic
- Anycast gateway (same IP/MAC on all leaves) via `fabric forwarding mode anycast-gateway`
- ARP suppression via `suppress-arp` under the L2 VNI on `interface nve1`

### vPC (Virtual Port-Channel)

vPC enables two Nexus switches to present a single logical port-channel to downstream devices:

**Critical components:**
- Peer-link: carries control traffic and backup data (recommend 2x100G port-channel)
- Peer-keepalive: heartbeat via management VRF (UDP 3200)
- vPC domain: shared identifier tying two peers together

**Essential settings:**
- `peer-gateway` -- forward packets addressed to the peer's router MAC locally instead of across the peer-link
- `layer3 peer-router` -- allow routing adjacencies over the vPC; configure on both peers, after `peer-gateway`
- `auto-recovery reload-delay 300` -- wait 5 min before auto-recovery
- `delay restore 150` -- prevent routing black-holes during reload
- `ip arp synchronize` -- sync ARP tables between peers

### ACI Mode vs Standalone

- **Standalone NX-OS**: CLI-managed, supports all protocols (BGP, OSPF, VXLAN/EVPN, vPC)
- **ACI mode**: APIC-managed via OPFlex; policy model (Tenants > App Profiles > EPGs > Contracts)
- Switching between modes requires OS reinstall (destructive operation)
- ACI image: `aci-n9000-dk9.*.bin`; NX-OS image: `nxos64-cs.*.bin`

### NX-API

Three interfaces for programmatic access:

| Interface | Method | Output |
|---|---|---|
| NX-API CLI | HTTP POST with CLI commands | JSON, XML, or text |
| NX-API REST | REST on DME object model | JSON |
| NX-API JSON-RPC | JSON-RPC 2.0 batch commands | JSON |

Enable: `feature nxapi` then `nxapi https port 443`

### Nexus Dashboard

Nexus Dashboard 4.1 and later is a unified product; 4.3.1 is the newest release named in Cisco's Ansible collection (December 2026). Older deployments run NDFC 12.x, NDI and NDO as separate services.

| Function (older service name) | Scope |
|---|---|
| Fabric controller (NDFC) | Fabric provisioning, VXLAN EVPN automation |
| Insights (NDI) | Telemetry analytics, anomaly detection |
| Orchestrator (NDO) | Multi-site/multi-fabric policy orchestration |

### Checkpoint and Rollback

```
checkpoint PRE-CHANGE                      # Create snapshot
show diff rollback-patch checkpoint PRE-CHANGE running-config
rollback running-config checkpoint PRE-CHANGE atomic
```

Maximum 10 user checkpoints per device. Atomic mode is safer for production.

## Common Pitfalls

1. **Missing `feature` commands** -- NX-OS requires explicit feature enablement. `feature bgp`, `feature nv overlay`, `nv overlay evpn`, `feature vpc`, `feature lacp`, `feature interface-vlan`, `feature vn-segment-vlan-based` must all be enabled before configuration.
2. **vPC consistency check failures** -- Config mismatch between vPC peers causes port suspension. Always verify with `show vpc consistency-parameters global` before changes.
3. **vPC peer-keepalive over peer-link** -- If peer-keepalive travels over the peer-link and the peer-link fails, both switches think the peer is dead. Always use dedicated management VRF for keepalive.
4. **VXLAN MTU** -- VXLAN adds 50 bytes. Set all fabric links to MTU 9216. Fragmented VXLAN packets cause performance issues.
5. **NVE source interface** -- `interface nve1` must use a loopback as source-interface. The loopback must be advertised in the underlay IGP.
6. **Anycast gateway MAC mismatch** -- `fabric forwarding anycast-gateway-mac` must be identical on all leaf switches in the fabric.

## Official Vendor Sources
Cite and fetch only these domains for Cisco NX-OS; anything else needs owner vetting.
- Vendor: Cisco
- Domains: `www.cisco.com`, `blogs.cisco.com`, `sec.cloudapps.cisco.com`, `github.com/CiscoDevNet`, `github.com/ansible-collections/cisco.nxos` (Ansible collection)
- Key pages: https://www.cisco.com/c/en/us/td/docs/switches/datacenter/nexus9000/sw/recommended_release/b_Minimum_and_Recommended_Cisco_NX-OS_Releases_for_Cisco_Nexus_9000_Series_Switches.html, https://www.cisco.com/c/en/us/products/collateral/ios-nx-os-software/nx-os-software/guide_c07-658595.html, https://www.cisco.com/c/en/us/td/docs/dcn/nx-os/nexus9000/107x/release-notes/cisco-n9000-series-nxos-release-notes-1071F.html, https://www.cisco.com/c/en/us/td/docs/dcn/nx-os/nexus9000/106x/configuration/security/cisco-nexus-9000-series-nx-os-security-configuration-guide-release-106x/m-configuring-ssh-and-telnet.html, https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf

## Post-Quantum Cryptography (PQC)

As of 2026-12, NX-OS 10.7(1)F adds post-quantum and hybrid post-quantum key exchange for SSH (take algorithm names from the 10.7 Security Configuration Guide). The 10.6(x) `ssh kexalgos` list has no PQ KEX. PQC for MACsec is on Cisco's roadmap "by 2026 Dec" and is not confirmed in the 10.7(1)F notes; no NX-API/gNMI TLS PQC is documented.

- Always verify the SSH and NX-API/gNMI handshakes from a client (`ssh -vv`, `openssl s_client -groups X25519MLKEM768`) after each upgrade instead of assuming PQC.
- Never pin SSH or TLS algorithm lists to classical-only values, because that silently removes PQ hybrids once NX-OS offers them.
- Always encrypt DCI links with MACsec (`GCM-AES-XPN-256`, high-entropy static CAK) or PQ-capable IPsec on an edge router; VXLAN/EVPN itself is unencrypted.
- Manage switches that run releases earlier than 10.7(1)F through a PQ-capable jump host in the management VRF.

Read `references/encryption.md` for storage and transport encryption (config secrets, key stores, TLS/SSH/IPsec), PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, roadmap status, verification commands and interim hardening.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 10.7 | `references/versions/10.7.md` | Newest Feature release (10.7(1)F); PQ SSH, new 800G hardware, FX/EX models dropped |
| 10.6 | `references/versions/10.6.md` | Recommended 10.6(4)M; 10.6(3)F features |
| 10.5 | `references/versions/10.5.md` | Recommended 10.5(6)M |
| 10.4 | `references/versions/10.4.md` | 10.4(7)M for hardware limited to this train; security fixes only |

## Reference Files

- `references/architecture.md` -- Modular arch, VXLAN/EVPN, ACI vs standalone, NX-API, Nexus Dashboard, telemetry
- `references/diagnostics.md` -- Show commands for routing, VXLAN/NVE, EVPN, vPC, interfaces, platform
- `references/best-practices.md` -- DC fabric design, vPC configuration, ECMP, security hardening, upgrade procedures
- `references/encryption.md` -- Config/secret storage encryption (master key, password types), transport encryption (TLS/SSH/IPsec), post-quantum status, actions, vendor sources. Read for any encryption, FIPS or hardening-of-crypto question.

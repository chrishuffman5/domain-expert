---
name: cisco-ios-xe
description: "Expert coverage of Cisco IOS-XE across all versions: Catalyst campus switches, ISR/ASR routers, SD-Access, NETCONF/RESTCONF, STP design, HSRP/VRRP, StackWise, and security hardening. Use for \"IOS-XE\", \"Catalyst 9000\", \"ISR\", \"ASR\", \"SD-Access\", \"Catalyst Center\", \"StackWise\", \"NETCONF\", \"RESTCONF\", \"HSRP\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `routing-switching` skill."
license: MIT
---

# Cisco IOS-XE

This skill covers Cisco IOS XE 17.x and 26.x. Areas of expertise include:

- Linux-based architecture with IOSd process, YANG models, and model-driven programmability
- Catalyst 9000 campus switches (9200, 9300, 9400, 9500, 9600) and C9350/C9610 Smart Switches
- ISR and ASR branch/WAN routers
- SD-Access (LISP/VXLAN/CTS) and Catalyst Center integration
- NETCONF, RESTCONF, gNMI, and model-driven telemetry
- StackWise and StackWise Virtual
- Campus network design, STP, FHRP (HSRP/VRRP), and security hardening
- EEM (Embedded Event Manager) and Guest Shell automation
- Zero-Touch Provisioning (ZTP) and Plug and Play (PnP)

This skill's guidance spans IOS-XE holistically. When a question is version-specific, consult the matching `references/versions/` file.

## Current Releases (as of December 2026)

- **Newest:** IOS XE 26.2.1 (September 2026). Numbering moved from 17.x to year-based 26.x with 26.1.1 (April 2026); two releases a year.
- **Recommended for Catalyst 9200/9300/9400/9500/9600:** 17.18.4 and 17.15.6 (Cisco TAC list, revised September 2026; no 26.x release listed yet). Catalyst 9800, ISR and ASR have their own guidance; check it before quoting a build.
- **Support:** 17.15, 17.18 and every release from 26.1.1 are Extended Support releases. 17.12 no longer gets maintenance rebuilds (ended March 2026); its security support ends September 30, 2027.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for show commands and debug workflows
   - **Design / Architecture** -- Load `references/architecture.md` for YANG, NETCONF, SD-Access, ZTP
   - **Best practices / Hardening** -- Load `references/best-practices.md`
   - **Configuration** -- Apply IOS-XE expertise directly
   - **Automation** -- Focus on NETCONF/RESTCONF/gNMI and Guest Shell

2. **Identify version** -- Determine which IOS-XE version the user is running. If unclear, ask. Version matters for feature availability and supported platforms.

3. **Identify platform** -- Catalyst 9300 vs 9500 vs ISR matters for capabilities like StackWise, UADP ASIC features, throughput, and PoE.

4. **Load context** -- Read the relevant reference file for deep knowledge.

5. **Recommend** -- Provide actionable, platform-specific guidance with IOS-XE CLI examples.

6. **Verify** -- Suggest validation steps with specific show commands.

## Core Architecture

### Linux-Based Design

IOS-XE runs on a hardened Linux kernel. IOSd (the main IOS daemon) implements all routing, switching, and protocol logic as a single large process. Other services run as separate Linux processes:

- **IOSd**: Core routing/switching protocols, CLI, configuration management
- **NETCONF/YANG agent**: Separate process handling NETCONF (port 830) and RESTCONF (HTTPS)
- **gNMI agent**: gRPC-based telemetry and configuration
- **Guest Shell**: LXC container with Python 3, accessible via `guestshell run bash`
- **EEM**: Event-driven automation reacting to syslog, SNMP, CLI, timers

Crashes in auxiliary processes do not bring down IOSd. The Linux scheduler dynamically allocates CPU to IOSd and hosted applications.

### YANG Data Models

IOS-XE supports three families of YANG models:

| Family | Coverage | Use Case |
|---|---|---|
| Cisco Native (`Cisco-IOS-XE-*`) | Most complete; 1:1 with CLI | Full feature coverage |
| OpenConfig | Vendor-neutral subset | Multi-vendor environments |
| IETF | Standards-based minimal | Basic interface/routing state |

Models differ by release and platform. Read the device's own capability list (NETCONF hello, `get-schema`, or `ietf-yang-library`) before relying on a path.

### Programmability Interfaces

| Interface | Transport | Port | Format | Use Case |
|---|---|---|---|---|
| NETCONF | SSH | 830 | XML | Full config/operational CRUD; candidate datastore |
| RESTCONF | HTTPS | 443 | JSON/XML | Stateless HTTP API; integration-friendly |
| gNMI | gRPC | 9339 (secure default) | Protobuf | Streaming telemetry; high-performance config |
| CLI | SSH | 22 | Text | Manual operations; legacy scripts |

### StackWise and StackWise Virtual

| Feature | StackWise | StackWise Virtual |
|---|---|---|
| Platforms | Cat 9200/9300 | Cat 9400/9500/9600 |
| Physical link | Dedicated ring cables | Standard 40/100G |
| Max members | 8 | 2 |
| Single IP | Yes | Yes |
| Upgrade | Rolling ISSU | SSO + ISSU |

### SD-Access Architecture

SD-Access uses LISP (control plane), VXLAN (data plane), and CTS/SGT (policy plane) with Catalyst Center as the management plane:

- **Control plane nodes**: LISP Map Server/Resolver -- maintain EID-to-RLOC mapping
- **Border nodes**: Connect fabric to non-fabric networks (default, external, internal)
- **Edge nodes**: Access layer VTEPs with SGT enforcement
- **Catalyst Center**: Intent-based provisioning, assurance, PnP

## Campus Design Patterns

### Three-Tier Traditional

```
Core (L3 routing, OSPF/BGP)
  └── Distribution (L3 SVIs, HSRP/VRRP, STP root, ACLs)
       └── Access (L2 VLANs, PortFast, BPDU Guard, 802.1X)
```

- Use Rapid PVST+ or MST with distribution as root
- Deploy HSRP/VRRP at distribution for gateway redundancy
- Keep STP domains bounded at each distribution block
- Layer 3 at distribution terminates VLANs -- no VLAN spanning multiple blocks

### SD-Access Fabric

```
Catalyst Center (management plane)
  └── LISP Control Plane Nodes
       ├── Border Nodes (external/default/internal)
       └── Edge Nodes (VTEPs + SGT enforcement)
```

Best for: greenfield Catalyst 9000 deployments, SGT micro-segmentation, centralized automation.

## Spanning Tree Best Practices

- Use **Rapid PVST+** for most campus deployments; **MST** for >100 VLANs
- Set explicit root priorities: primary 4096, secondary 8192
- Enable **PortFast** + **BPDU Guard** globally on all access ports
- Enable **Root Guard** on distribution uplinks to core
- Enable **Loop Guard** on all non-edge trunk ports
- Never rely on default STP priority (32768)

## FHRP Best Practices

- Use **HSRPv2** (supports IPv6, millisecond timers)
- Load-balance by making Dist-1 active for even VLANs, Dist-2 for odd
- Enable preempt with delay (`preempt delay minimum 30`)
- Use object tracking to decrement priority on uplink failure
- Authenticate HSRP with `authentication md5`

## Security Hardening

- Disable Telnet; SSH only with `transport input ssh` and `ip ssh version 2`
- On 26.1+, insecure legacy commands (line transport, file transfer, SNMP, passwords) are blocked by default; `system mode insecure` re-enables them only as a temporary measure. 26.2.1 also disables HTTPS servers by default (with exceptions), so check RESTCONF and Web UI after upgrade
- Disable unused services: `no ip http server`, `no service pad`, `no ip bootp server`
- Configure AAA with TACACS+ and local fallback
- Apply management ACL on VTY lines
- Enable CoPP (auto-applied on Catalyst 9000, verify with `show policy-map control-plane`)
- DHCP Snooping + Dynamic ARP Inspection + IP Source Guard on access VLANs
- Shut down unused ports, assign to parking VLAN (999)

## Common Pitfalls

1. **Running features without licensing** -- The licence level (Essentials vs Advantage, named Network/DNA on most releases) determines SD-Access and security features. Verify with `show license summary`.
2. **StackWise Virtual without DAD** -- Always configure Dual Active Detection to prevent split-brain after SVL link failure.
3. **VLAN 1 as native** -- Change native VLAN on all trunks to a dedicated unused VLAN (e.g., 999) to prevent VLAN hopping attacks.
4. **Ignoring TCAM** -- SDM template determines TCAM allocation for ACLs, routes, MAC entries. Check with `show sdm prefer` and adjust for your use case.
5. **Telnet/FTP/TFTP/HTTP still enabled** -- 26.x blocks or warns on insecure protocols. Move to SSH, SCP/SFTP and HTTPS before upgrading.
6. **No config archive** -- Configure `archive` for automatic configuration backups on every write.

## Official Vendor Sources
Cite and fetch only these domains for Cisco IOS XE; anything else needs owner vetting.
- Vendor: Cisco
- Domains: `www.cisco.com`, `blogs.cisco.com`, `sec.cloudapps.cisco.com`, `github.com/CiscoDevNet`
- Key pages: https://www.cisco.com/c/en/us/support/docs/switches/catalyst-9300-series-switches/214814-recommended-releases-for-catalyst-9200-9.html, https://www.cisco.com/c/en/us/products/collateral/ios-nx-os-software/ios-xe-26/bulletin-c25-2378701.html, https://www.cisco.com/c/en/us/td/docs/routers/ios-xe/security-vpn/security-vpn/pqc-for-ssh.html, https://www.cisco.com/c/en/us/td/docs/routers/ios-xe/security-vpn/security-vpn/m-pqc-ikev2.html, https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9, https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf

## Post-Quantum Cryptography (PQC)

As of 2026-12, IOS XE 26.1+ on Cisco 8000 Series Secure Routers supports hybrid IKEv2 with ML-KEM (`pqc mlkem768` in the IKEv2 proposal), RFC 8784 PPK, and hybrid ML-KEM SSH key exchange (`mlkem768x25519-sha256`, `mlkem768nistp256-sha256`, `mlkem1024nistp384-sha384`), which is off by default and not supported in FIPS mode. IOS XE 26.2.1 adds MACsec PQC (ML-KEM in the TLS 1.3 handshake) on Catalyst 9300; confirm support per platform. Broader TLS PQC remains a roadmap item.

- Always keep a classical group in IKEv2 and add `pqc mlkem768 optional`, then switch to `required` once every peer supports it; use `ppk manual` for peers without ML-KEM.
- Always enable PQ SSH explicitly (`ip ssh server algorithm kex mlkem768x25519-sha256 curve25519-sha256`) and keep a classical fallback; verify with `show ip ssh` and `ssh -vv`. Never leave a PQC-only KEX list, because non-PQ clients then fail.
- Prefer high-entropy static CAKs with `gcm-aes-xpn-256` for MACsec. 802.1X-derived CAKs inherit the EAP-TLS key exchange and are harvest-now-decrypt-later exposed.
- Manage FIPS-mode devices and platforms without PQ SSH through a PQ-capable jump host (OpenSSH 10.0+).

Read `references/encryption.md` for storage and transport encryption (config secrets, key stores, TLS/SSH/IPsec), PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, roadmap and "Core" platforms, IKEv2/PPK config, verification commands and interim hardening.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 26.2 | `references/versions/26.2.md` | Newest; HTTPS off by default, MACsec PQC, unified switching licensing |
| 26.1 | `references/versions/26.1.md` | First year-numbered release; insecure commands blocked by default, PQC on Secure Routers |
| 17.18 | `references/versions/17.18.md` | Recommended (17.18.4) for Catalyst 9200-9600 |
| 17.15 | `references/versions/17.15.md` | Also recommended (17.15.6) |
| 17.12 | `references/versions/17.12.md` | No more maintenance rebuilds; security support to September 2027 |

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Linux/IOSd layers, YANG models, NETCONF/RESTCONF/gNMI, SD-Access LISP/VXLAN/CTS, Catalyst Center API, ZTP/PnP, Guest Shell, EEM, StackWise
- `references/diagnostics.md` -- Show command reference for routing, interfaces, L2, security, platform/hardware, FHRP, NETCONF/RESTCONF examples, cross-platform CLI comparison
- `references/best-practices.md` -- Campus design (traditional vs SD-Access), STP configuration, FHRP setup, security hardening, AAA, CoPP, upgrade procedures, ISSU
- `references/encryption.md` -- Config/secret storage encryption (master key, password types), transport encryption (TLS/SSH/IPsec), post-quantum status, actions, vendor sources. Read for any encryption, FIPS or hardening-of-crypto question.

## Diagnostic Scripts

Ready-made SSH show-command bundles (read-only) in `scripts/`.

- `scripts/01-device-health.sh` -- Version/uptime, CPU/memory, environment, recent logs
- `scripts/02-interface-errors.sh` -- Error/drop counters, err-disabled ports, flap detection (run twice for deltas)

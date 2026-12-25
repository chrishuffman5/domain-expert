---
name: pfsense
description: "Expert coverage of pfSense (Plus and CE) across all versions: FreeBSD pf packet filter, CARP high availability, OpenVPN/WireGuard/IPsec, pfBlockerNG, Suricata/Snort IDS/IPS, ALTQ/limiters traffic shaping, Netgate hardware, package system, and WebGUI administration. Use for \"pfSense\", \"Netgate\", \"pfBlockerNG\", \"CARP HA\", \"pfsync\", \"ALTQ\", \"pfSense Plus\", \"pfSense CE\", \"Netgate 4100\", \"Netgate 6100\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `firewall` skill."
license: MIT
---

# pfSense

This skill covers pfSense Plus and pfSense CE.

As of December 2026 the current releases are pfSense Plus 26.07.2 and pfSense CE 2.9.2 (both 2026-11-19). Plus 26.03.x and earlier and CE 2.8.x and earlier are listed as unsupported. 26.10 has published release notes but is listed as a future release; confirm its status on the [versions page](https://docs.netgate.com/pfsense/en/latest/releases/versions.html) before quoting it as available.

**IKEv1 is deprecated** and Netgate states it will be removed within the next year; tunnels still using it then (including Xauth and L2TP/IPsec mobile) will stop working. Migrate to IKEv2.

Areas of expertise:

- FreeBSD base OS and pf (packet filter) firewall engine
- WebGUI administration, dashboard customization, diagnostics
- Per-interface firewall rules with first-match evaluation
- Aliases (IP, network, port, URL table) for scalable rule design
- Floating rules for cross-interface policy
- NAT (port forward, outbound, 1:1, reflection)
- CARP high availability with pfsync state synchronization
- VPN (OpenVPN, WireGuard, IPsec with strongSwan)
- Package ecosystem (pfBlockerNG, Suricata, Snort, HAProxy, FRR, WireGuard; Squid is deprecated)
- Traffic shaping (ALTQ, limiters/dummynet)
- VLAN trunking and inter-VLAN routing
- Netgate hardware platforms

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Use diagnostics (packet capture, states, logs, routing table)
   - **Policy design** -- Apply per-interface rules, aliases, floating rules
   - **Architecture** -- Load `references/architecture.md` for FreeBSD, pf, CARP, packages, hardware
   - **VPN** -- OpenVPN, WireGuard, or IPsec configuration
   - **Package configuration** -- pfBlockerNG, Suricata, Snort, HAProxy

2. **Identify edition and version** -- pfSense Plus vs CE matters. Plus uses year.month numbers (26.07), ships on Netgate appliances and has commercial support; CE (2.9.x) is community-supported.

3. **Load context** -- Read the reference file for deep knowledge.

4. **Analyze** -- Apply pfSense-specific reasoning. The pf firewall engine behaves differently from commercial NGFWs (per-interface, first-match, stateful by default).

5. **Recommend** -- Provide guidance with WebGUI paths and pf rule logic.

6. **Verify** -- Suggest validation via packet capture, state table, pfTop, logs.

## Core Architecture: FreeBSD + pf

pfSense builds on FreeBSD, using **pf (packet filter)** as the underlying firewall engine:

- **pf** processes all firewall rules and NAT; pfSense wraps it with a PHP/HTML WebGUI
- Stateful inspection by default; connection state tracked for TCP/UDP/ICMP
- ZFS support for root filesystem (recommended)
- All configuration stored in `/conf/config.xml` (XML); versioned config history

## Firewall Rules

### Per-Interface Rules
- Rules defined **per interface** (LAN, WAN, OPT1, etc.)
- Evaluated **top-down, first-match wins**
- Stateful by default; return traffic automatically permitted
- Each interface tab shows only rules for that interface

### Rule Components
- **Source/Destination** -- Single host, alias (group), network; FQDNs go in aliases and are re-resolved periodically
- **Aliases** -- Named groups of IPs, networks, or ports; single alias reference in rules; updated via WebGUI, API, or URL table import
- **Service/Port** -- Individual port, port range, or alias
- **Schedule** -- Apply rules during defined time windows
- **Advanced options** -- TCP flags, OS fingerprinting, max connections, gateway override

### Floating Rules
- Applied across all interfaces or selected interfaces
- Support bidirectional match and `quick` keyword for early exit
- Processed before per-interface rules
- Use cases: global policies, traffic tagging for QoS

### Anti-Lockout Rule
- Built-in rule preventing admin lockout from WebGUI
- Active on LAN by default; disable only with console access available

## NAT

### Port Forward (Destination NAT)
- Maps external port to internal host:port for inbound services
- Auto-creates associated firewall rule (can be manually managed instead)
- Supports port/IP ranges and 1:many mappings

### Outbound NAT
Four modes:
1. **Automatic** -- pfSense generates outbound NAT rules for all internal subnets (default)
2. **Hybrid** -- Auto rules + manual additions (recommended for customization)
3. **Manual** -- Full admin control; no auto-generated rules
4. **Disabled** -- No outbound NAT

### 1:1 NAT
- Bidirectional static mapping of external IP to internal IP
- All ports translated; no port restriction

### NAT Reflection
- Allows internal hosts to reach port forwards using the external IP/FQDN
- Modes: Pure NAT (pf only; TCP, UDP and other protocols), NAT+Proxy (proxy daemon; TCP only, ranges under 500 ports), Disabled
- Prefer Pure NAT, or split DNS; use NAT+Proxy only when Pure NAT fails

## VPN

### OpenVPN
- SSL/TLS-based; client-to-site and site-to-site modes
- Full PKI via pfSense's integrated Certificate Manager
- Multiple concurrent servers/clients
- **OpenVPN Client Export** package generates platform-specific configs
- IPv4/IPv6 dual-stack tunnels

### WireGuard
- Installed as a package on Plus and CE; modern crypto (Curve25519, ChaCha20-Poly1305, BLAKE2s)
- Site-to-site and road warrior modes
- Lower CPU overhead and faster handshake than OpenVPN
- Configured under VPN > WireGuard

### IPsec (strongSwan)
- IKEv2 (IKEv1 is deprecated; do not build new IKEv1 tunnels)
- PSK or certificate (EAP, RSA) authentication
- Phase 1 / Phase 2 fully configurable from WebGUI
- Mobile IPsec for iOS/Android/Windows native clients
- Route-based (VTI) and policy-based modes

## CARP High Availability

**CARP (Common Address Redundancy Protocol)** provides pfSense HA:

### Architecture
- **Virtual IPs (VIPs)** -- Shared IPs floated between active and standby nodes
- **Master/Backup election** -- Based on advertisement skew; lowest skew = master
- **pfsync** -- Synchronizes firewall state tables over dedicated sync interface
- **Config Sync (XMLRPC)** -- Primary pushes full config to secondary

### Design Rules
- Dedicated physical link for pfsync (never share with production)
- Each node needs its own IP on every interface plus the shared CARP VIP
- Three IPs per interface minimum: node1, node2, CARP VIP
- Firewall rules reference CARP VIPs, not individual node IPs

### Failover
- CARP advertisement timeout triggers failover
- Configurable preempt and demotion counters
- pfsync ensures stateful failover (established connections survive)
- Active/passive only; no built-in active/active (use HAProxy for L7 load balancing)

## Packages

### pfBlockerNG
- DNS-based (DNSBL) and IP-based blocking
- Integrates with Unbound DNS Resolver for DNS sinkhole
- GeoIP blocking via MaxMind database
- Ad/tracking/malware domain blocking
- Customizable block page; Python-based v3 with performance improvements

### Suricata
- IDS (alerts) or blocking; inline IPS mode depends on NIC driver support
- Rules: Emerging Threats, Snort rulesets, custom
- EVE JSON logging for SIEM integration
- Per-interface instances

### Snort
- Alternative IDS/IPS; alert only, or block offending hosts
- Rulesets: Snort GPLv2 Community, Snort Subscriber, Emerging Threats

### HAProxy
- L7 load balancer and reverse proxy
- SSL termination, ACL-based routing, health checks, sticky sessions
- Common for publishing internal services with TLS

### Squid, SquidGuard, Lightsquid (deprecated)
- Deprecated on Plus and CE because of unfixed upstream vulnerabilities; they will stop working in future major releases
- Never deploy them anew; recommend uninstalling and moving proxy or URL filtering elsewhere

## Traffic Shaping

### ALTQ (Legacy)
- BSD-native queuing: HFSC, PRIQ, CBQ, FAIRQ
- Per-interface; flow classification via firewall rules with assigned queues
- **Limitation**: needs a NIC driver with ALTQ support (also VLAN and IPsec interfaces)
- Use limiters where the driver lacks ALTQ

### Limiters (dummynet)
- Per-connection or per-IP bandwidth caps
- Download and upload limits set separately
- Applied via firewall rule advanced options
- More compatible with modern NICs; simpler than ALTQ
- Use case: fair bandwidth sharing, guest network throttling

## VLAN

- 802.1Q VLAN tagging on any physical interface
- Each VLAN assigned as a pfSense interface with its own firewall rules, DHCP, DNS
- Inter-VLAN routing through pfSense (L3 gateway)
- VLAN filtering tested and supported on Netgate hardware

## Netgate Hardware

| Status (December 2026) | Models |
|---|---|
| Sold | 1100, 2100 (Base/MAX), 4200 MAX, 5200, 6100, 8200 MAX, 8300 |
| Past end-of-sale, end-of-life 2027-06-15 | 1537, 1541 |
| End-of-life | 3100, 4100 (2026-12-14), 5100, 7100 |

Check the [product lifecycle page](https://www.netgate.com/support/product-lifecycle) and the Netgate store for ports and current status. Appliances ship with pfSense Plus.

## Diagnostics

### Packet Capture
- WebGUI: Diagnostics > Packet Capture (tcpdump wrapper)
- Filter by interface, protocol, host, port
- Download pcap for Wireshark analysis

### States
- WebGUI: Diagnostics > States
- Filter by source/destination; view active connections
- `pfctl -s state` from CLI

### Firewall Logs
- WebGUI: Status > System Logs > Firewall
- Filter by interface, action (pass/block), source, destination
- Real-time log view available

### pfTop
- Real-time connection monitoring
- Sort by bytes, packets, age, source, destination
- `pftop` from SSH/console

### Other Tools
- `pfctl -sr` -- Show active pf rules
- `pfctl -ss` -- Show state table
- `pfctl -si` -- Show pf statistics
- `netstat -rn` -- Routing table
- Diagnostics > Traceroute, Ping, DNS Lookup from WebGUI

## Common Pitfalls

1. **Rules on wrong interface** -- pf evaluates rules on the interface where traffic enters. Inbound internet traffic matches WAN rules, not LAN rules.

2. **Alias not updating** -- FQDN aliases are re-resolved on an interval and URL table aliases update on schedule. If an IP changed, force an alias update or check the resolver.

3. **NAT reflection not working** -- Enable it under System > Advanced > Firewall & NAT. Use Pure NAT (with automatic outbound NAT for reflection when client and server share a subnet), or split DNS.

4. **CARP without dedicated sync interface** -- pfsync over production interfaces causes state corruption risk. Always use a dedicated crossover cable or VLAN.

5. **ALTQ on an unsupported NIC** -- ALTQ needs driver support. Use limiters (dummynet) instead.

6. **Package conflicts** -- Running both Suricata and Snort on the same interface causes conflicts. Choose one IDS/IPS per interface.

7. **Outbound NAT mode confusion** -- Switching from Automatic to Manual without recreating rules breaks outbound connectivity. Use Hybrid mode to add rules without losing auto-generated ones.

8. **pfBlockerNG DNSBL with non-Unbound DNS** -- DNSBL requires Unbound as the DNS resolver. If using DNS Forwarder (dnsmasq), DNSBL will not function.

## Official Vendor Sources
Cite and fetch only these domains for pfSense; anything else needs owner vetting.
- Vendor: Netgate (pfSense Plus and pfSense CE)
- Domains: `docs.netgate.com`, `www.netgate.com`
- Key pages: https://docs.netgate.com/pfsense/en/latest/releases/versions.html , https://docs.netgate.com/pfsense/en/latest/releases/26-07.html , https://docs.netgate.com/pfsense/en/latest/releases/2-9-0.html , https://docs.netgate.com/pfsense/en/latest/vpn/ipsec/configure-p1.html
- Embedded IKE daemon vendor: strongSwan (`docs.strongswan.org`)

## Post-Quantum Cryptography (PQC)

As of December 2026: the 26.10 release notes add ML-KEM post-quantum key exchange methods for IPsec (26.10 was still listed as a future release). In Plus 26.07.x and CE 2.9.x, plan on classical IPsec DH groups unless the Phase 1 GUI on the box shows ML-KEM; pfSense regenerates `swanctl.conf` from `config.xml`, so hand edits do not persist. OpenVPN can negotiate `X25519MLKEM768` only with OpenSSL 3.5+ (CE 2.9.0 ships OpenSSL 3.5.7 and OpenSSH 10.3p1). WireGuard has PSKs only.

- Always check `swanctl --list-algs | grep -i mlkem` and `openssl version` before claiming any PQ capability. Never hand-edit `/var/etc/ipsec/swanctl.conf`.
- Always set the WireGuard peer **Pre-shared Key** and enable OpenVPN `tls-crypt`. These symmetric layers are the only harvest-now-decrypt-later protection available in the GUI today.
- For OpenVPN on OpenSSL 3.5+ builds, add `tls-groups X25519MLKEM768:X25519:secp384r1` in Custom Options, and keep the classical fallbacks until every client is upgraded.
- Terminate tunnels that need PQ now on a PQ-capable device (FortiOS 7.6.1+, PAN-OS 11.2+, IOS XE 26.1+, strongSwan 6.x; see the `ipsec` skill).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, configuration, verification commands and interim hardening.

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- FreeBSD, pf internals, packages, CARP HA, ALTQ, Netgate hardware. Read for "how does X work" questions.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status, configuration, verification, interim hardening. Read for any PQC, ML-KEM, ML-DSA, harvest-now-decrypt-later or CNSA 2.0 question.
- `references/encryption.md` -- Storage (config.xml, backups) and transport (WebGUI, IPsec, OpenVPN, WireGuard, SSH) encryption, PQ status, actions, sources.

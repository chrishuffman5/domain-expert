---
name: opnsense
description: "Expert coverage of OPNsense across all versions: FreeBSD base, MVC/API-first architecture, Suricata v8 inline IPS, FRRouting dynamic routing, Unbound DNS with DNSSEC, Zenarmor DPI, plugin ecosystem, WireGuard, CARP HA, and REST API automation. Use for \"OPNsense\", \"HardenedBSD\" (OPNsense's former base), \"OPNsense API\", \"Suricata v8\", \"FRR\", \"Zenarmor\", \"Deciso\", \"OPNsense plugin\", \"os-frr\", \"hostwatch\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `firewall` skill."
license: MIT
---

# OPNsense

As of December 2026 the current Community Edition is 26.7 "Xenial Xenops" (26.7.11 with patch releases) and the current Business Edition is 26.10 (26.10.1, based on community 26.7.10). 27.1 is in pre-release. Only the latest major release of each edition gets security updates; earlier series are end-of-life.

Major releases are every six months: Community in January and July with minor updates about every two weeks, Business in April and October. Check `https://docs.opnsense.org/releases.html` before quoting a version.

Areas of expertise:

- FreeBSD base (15.1 in 26.7)
- MVC/API-first architecture (PHP/Phalcon, REST API, JSON, structured XML config)
- Suricata v8 IDS/IPS (PCAP, Netmap and divert capture modes)
- Unbound DNS resolver with DNSSEC, DNS over TLS, blocklists
- FRRouting (FRR) for BGP, OSPF, BFD dynamic routing
- Zenarmor (Sensei) DPI for L7 application identification
- CARP high availability with pfsync state synchronization
- WireGuard kernel-space VPN
- Plugin ecosystem (os-acme-client, os-haproxy, os-nginx, os-freeradius, etc.)
- REST API automation with API key authentication

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Use diagnostics, logs, Suricata alerts, live capture
   - **Policy design** -- Apply MVC-based firewall rules (top-down, first-match on pf)
   - **Architecture** -- Load `references/architecture.md` for the FreeBSD base, MVC/API, Suricata, FRR, plugins
   - **API automation** -- REST API with key/secret authentication, JSON format
   - **Dynamic routing** -- FRR plugin for BGP, OSPF, BFD

2. **Identify version** -- Determine edition and version. Version matters: Suricata 8 divert mode and MVC/API Destination NAT need 26.1+; the MVC firewall rules page is the default from 26.7 (the old PHP pages are in the `os-firewall-legacy` plugin).

3. **Load context** -- Read the reference file for deep knowledge.

4. **Analyze** -- Apply OPNsense-specific reasoning. OPNsense is API-first and differs significantly from pfSense in architecture despite shared FreeBSD heritage.

5. **Recommend** -- Provide guidance with GUI paths, API endpoints, and CLI commands.

6. **Verify** -- Suggest validation via API queries, Suricata EVE logs, `pfctl` commands, Unbound diagnostics.

## Core Architecture: FreeBSD + MVC/API

### FreeBSD Base
OPNsense is built on FreeBSD (26.7 is on FreeBSD 15.1). Releases before 22.1 were based on HardenedBSD. Do not promise HardenedBSD features (SafeStack, CFI) on current releases.

### MVC/API Architecture
OPNsense's distinguishing characteristic:

- **Frontend** -- PHP MVC framework with Phalcon (PHP 8.5 in 26.7)
- **Backend** -- Python service (configd) applies configuration and controls services
- **Configuration** -- Structured XML (`/conf/config.xml`)
- **REST API** -- `https://<fw>/api/<module>/<controller>/<command>`; GET and POST only
- **Authentication** -- API key + secret as HTTP basic-auth username and password; per-user keys
- **Format** -- JSON request/response

**API coverage**: firewall rules, NAT, aliases, interfaces, routing and gateways, VPN (IPsec, OpenVPN, WireGuard), DHCP (Kea, Dnsmasq), DNS (Unbound), IDS/IPS, certificates, users, High Availability sync.

## Firewall Rules

### MVC-Based Rules
- The rules GUI grew out of the former "automation" rules; it is the default page from 26.7
- API management of firewall rules (`/api/firewall/filter/*`)
- Rules evaluated by pf; `quick` is on by default, so the first matching rule wins
- Stateful by default; return traffic auto-permitted
- **Rule associations removed** (26.1) -- old associated rules remain as independent, editable rules

### Rule Components
- Source/destination: IP, network, alias, FQDN (via aliases)
- Service: port, port range, alias
- Interface assignment
- Direction: in/out
- Protocol matching
- Schedule support
- Gateway override for policy-based routing
- `Divert-to` for Suricata divert-mode inspection

### NAT
- **Destination NAT** -- Renamed from "Port Forwarding" in 26.1 (MVC/API)
- **Source NAT** -- MVC/API replacement for Outbound NAT; 26.7 adds a migration assistant from Outbound NAT
- **One-to-One NAT** and **NPTv6** -- MVC/API

## Suricata v8 IDS/IPS

Suricata 8 is the integrated IDS/IPS engine (8.0.9 in 26.7.11). Capture modes:

| Mode | Behavior |
|---|---|
| PCAP live mode (IDS) | Alerts only |
| Netmap (IPS) | Alerts and drops on selected interfaces; needs netmap-capable interfaces |
| Divert (IPS) | pf rules with `Divert-to` send matching traffic to Suricata (26.1+) |

- A rule only discards traffic when its action is set to `drop`.
- Netmap IPS: disable hardware offloading; with VLANs, enable IPS on the parent interface.
- Divert: put `Divert-to` on stateful rules where Suricata sees the same addresses in both directions (usually LAN/DMZ side, not a WAN rule subject to NAT).
- Since 26.7.10 the pattern matcher library is Vectorscan in place of Hyperscan.

### Rule Sources
- Emerging Threats Open (ET Pro with a subscription or ET Pro Telemetry)
- abuse.ch feeds
- Custom rules

### EVE JSON Logging
- Structured log output for SIEM integration
- Forward via syslog ("Enable eve syslog output")

## Unbound DNS

Default DNS resolver:

- **DNSSEC validation** -- Enable under Services > Unbound DNS > General
- **DNS over TLS (DoT)** to upstream resolvers. Unbound settings offer no DoH upstream
- **Blocklists** -- Integrated DNS blocking with selectable sources and per-network policies
- **Host Overrides** -- Local DNS records for internal hosts
- **Query Forwarding** -- Forward specific domains to internal DNS (supersedes Domain Overrides)
- **DNS64** -- Synthesize AAAA records for IPv4-only services (needs NAT64)
- **Custom options** -- Drop `.conf` files into `/usr/local/etc/unbound.opnsense.d`

## FRRouting (FRR) Plugin

Dynamic routing protocol suite:

- **BGP** -- eBGP and iBGP; route maps, prefix lists, community manipulation
- **OSPF / OSPFv3** -- Internal dynamic routing; area design, redistribution
- **BFD** -- Bidirectional Forwarding Detection for fast failure detection
- **RIP** -- Legacy support
- Installed as `os-frr`; configured in the OPNsense GUI or its API, with `vtysh` for inspection
- CARP integration: stop FRR on the backup node, or demote/adjust OSPF cost by CARP status
- Use cases: multi-site, ISP connectivity, internal dynamic routing

## Zenarmor (Sensei) DPI

Third-party plugin from Sunny Valley for deep packet inspection:

- Install the `os-sunnyvalley` repository plugin, then `os-sensei`
- L7 application control, web filtering, cloud threat intelligence, user-based reporting and filtering
- Uses netmap; disable hardware offloading on inspected interfaces
- Free Edition plus paid subscriptions (SOHO, Business and higher)
- Complements Suricata (signatures) with application-layer visibility

## WireGuard

- In the base system since 24.1 (FreeBSD kernel module); no plugin needed
- GUI and API managed (instances and peers)
- Site-to-site and road warrior configurations
- Multi-peer, IPv4/IPv6 dual-stack
- Full-tunnel and selective routing via gateways and firewall rules

## Host Discovery (hostwatch)

- Builds a database of neighbors from ARP and NDP traffic and logs IP-to-MAC changes
- Enabled by default (26.1+)
- View under Interfaces > Hostwatch; hostnames come from reverse DNS
- Used by captive portal, MAC aliases and Kea when running
- Listens on Ethernet-type interfaces only (not tunnels or loopback)

## CARP High Availability

CARP/pfsync from the FreeBSD base:

- **CARP VIPs** -- Shared IPs between active and standby nodes
- **pfsync** -- State table synchronization over dedicated interface
- **Config Sync** -- XMLRPC-based configuration replication
- **Active/Passive** -- Standard HA model
- Design: dedicated sync interface, 3 IPs per interface (node1, node2, VIP)
- Keep both nodes on the same version; the "Sync compatibility" setting (24.7+) covers pfsync version differences

## Plugin Ecosystem

| Plugin | Function |
|---|---|
| os-acme-client | Let's Encrypt certificate automation |
| os-frr | FRRouting (BGP, OSPF, BFD) |
| os-haproxy | HAProxy load balancer |
| os-nginx | Nginx reverse proxy / WAF |
| os-freeradius | FreeRADIUS 802.1X / RADIUS |
| os-wazuh-agent | Wazuh SIEM agent |
| os-zerotier | ZeroTier overlay network |
| os-telegraf | Metrics to InfluxDB |
| os-netdata | Real-time system monitoring |
| os-git-backup | Config backup to Git |
| os-mdns-repeater | mDNS across VLANs |
| os-tayga | IPv6 NAT64 |
| os-tinc | Overlay VPN mesh |
| os-clamav | ClamAV antivirus |
| os-c-icap | ICAP server |

## REST API

### Authentication
Generate a key and secret per user under System > Access > Users. Send them as basic-auth username and password.

### Example Calls
```bash
# List firewall aliases
curl -u "$KEY:$SECRET" https://fw.example.com/api/firewall/alias/search_item

# Add a firewall rule
curl -X POST -u "$KEY:$SECRET" \
  -H "Content-Type: application/json" \
  -d '{"rule":{"action":"pass","interface":"lan","protocol":"TCP","source_net":"10.0.0.0/8","destination_net":"any","destination_port":"443"}}' \
  https://fw.example.com/api/firewall/filter/add_rule

# Apply pending changes
curl -X POST -u "$KEY:$SECRET" \
  https://fw.example.com/api/firewall/filter/apply

# Suricata status
curl -u "$KEY:$SECRET" https://fw.example.com/api/ids/service/status
```

### API Design
- GET retrieves data; POST creates, updates, deletes and runs actions
- To find parameters, watch the `/api/` calls the GUI makes in the browser inspector
- Changes are written to the configuration first; call the matching apply/reconfigure endpoint

## Diagnostics

```bash
# pf rules
pfctl -sr                   # Show active rules
pfctl -ss                   # Show state table
pfctl -si                   # Show pf statistics

# Suricata
suricatasc -c "iface-stat"  # Suricata interface stats
cat /var/log/suricata/eve.json | jq  # EVE JSON log

# Unbound
unbound-control stats_noreset  # DNS resolver statistics
unbound-control dump_cache     # DNS cache dump

# System
top -SH                     # Process CPU/memory
netstat -rn                 # Routing table
ifconfig -a                 # Interface status
```

## Common Pitfalls

1. **API key permissions** -- API keys inherit the user's group permissions. Ensure the user has appropriate privilege set for the API operations needed.

2. **Suricata IPS vs IDS mode** -- Netmap and divert modes block traffic matching drop rules. If Suricata causes connectivity issues, switch to IDS mode for tuning, then re-enable inline.

3. **FRR and firewall interaction** -- FRR-learned routes are added to the kernel routing table but firewall rules still evaluate on pf. Ensure rules permit traffic for dynamically learned routes.

4. **Plugin version compatibility** -- Plugins are version-tied. After major OPNsense upgrade, verify all plugins are compatible and updated.

5. **Unbound DNSSEC failures** -- DNSSEC validation can break resolution for misconfigured domains. Add problem domains to Insecure Domains (Unbound advanced settings) rather than disabling DNSSEC globally.

6. **CARP without dedicated sync** -- Same as pfSense: pfsync over production interfaces risks state corruption. Use dedicated link.

7. **Zenarmor licensing** -- The Free Edition has limited features. A paid subscription is required for the advanced ones.

8. **Config.xml direct editing** -- OPNsense stores all config in XML. Direct editing is possible but risky; use the API instead. Always back up before manual XML changes.

## Official Vendor Sources
Cite and fetch only these domains for OPNsense; anything else needs owner vetting.
- Vendor: Deciso B.V. (OPNsense project); embedded IPsec runtime: strongSwan
- Domains: `docs.opnsense.org`, `opnsense.org`, `github.com/opnsense`, `docs.strongswan.org`
- Key pages: https://docs.opnsense.org/releases/CE_26.7.html, https://docs.opnsense.org/development/, https://docs.strongswan.org/docs/latest/config/proposals.html

## Post-Quantum Cryptography (PQC)

As of December 2026, PQ capability is inherited from three places. IPsec: OPNsense 26.7.11 ships strongSwan 6.2.0, and from 26.7.4 (2026-09) the GUI offers a small recommended set of hybrid post-quantum additional key exchanges (RFC 9370 `ke1_` style, `ml` plugin). OpenVPN and the GUI: 26.7 moved to OpenSSL 3.5, which can negotiate `X25519MLKEM768`; 26.1 and older ship OpenSSL 3.0 (no ML-KEM). WireGuard has no ML-KEM, only per-peer pre-shared keys.

- Always check `swanctl --list-algs | grep -i mlkem` and `openssl version` on the box before promising PQ IPsec or OpenVPN. The firmware version alone does not tell you.
- Always keep a classical group in IPsec proposals and add ML-KEM as `ke1_` (hybrid), for example `ecp384-ke1_mlkem768`. Never hand-edit the generated `swanctl.conf`, because OPNsense overwrites it on apply.
- Always set a unique pre-shared key on every WireGuard peer, and use `tls-crypt`/`tls-crypt-v2` on OpenVPN. Without them a recorded handshake is decryptable later (harvest-now-decrypt-later).
- Where this box cannot do ML-KEM, terminate the sensitive tunnels on a PQ-capable peer (see the `ipsec` skill) instead of relying on classical IKE.

Read `references/pqc-security.md` for the exposure inventory, strongSwan/OpenVPN configuration, verification commands and interim hardening.
Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- FreeBSD base, MVC/API internals, Suricata v8, FRR, plugins, Zenarmor. Read for "how does X work" questions.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status, configuration, verification, interim hardening. Read for any PQC, ML-KEM, ML-DSA, harvest-now-decrypt-later or CNSA 2.0 question.
- `references/encryption.md` -- Storage and transport encryption, PQ status summary, actions and vendor sources. Read for any encryption-at-rest, TLS/IPsec transport or key-management question.

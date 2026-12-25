# OPNsense Architecture Reference

## FreeBSD Base

OPNsense is built on FreeBSD and can be bootstrapped onto a standard FreeBSD install. 26.7 uses FreeBSD 15.1. Releases before 22.1 were HardenedBSD-based.

### Release and Patch Model
- Community Edition: majors in January and July, minor updates about every two weeks
- Business Edition: majors in April and October, built on matured community releases
- A new major release ends security updates for the previous series of that edition

## MVC/API Architecture

### Framework
- **Frontend**: PHP with Phalcon; Volt templates for views
- **Backend**: Python service (configd) for applying configuration and controlling services
- **Configuration Store**: XML file (`/conf/config.xml`)
- **Web Server**: lighttpd

### API Design
- **URL form**: `/api/<module>/<controller>/<command>/[params]`
- **Verbs**: GET (read), POST (create, update, delete, actions); JSON bodies
- **Authentication**: API key and secret via HTTP basic auth
- **Per-user keys**: System > Access > Users; effective privileges of the user apply

### API Coverage
| Domain | Endpoints |
|---|---|
| Firewall rules | `/api/firewall/filter/*` |
| Firewall aliases | `/api/firewall/alias/*` |
| NAT | `/api/firewall/source_nat/*`, `/api/firewall/d_nat/*`, `/api/firewall/one_to_one/*`, `/api/firewall/npt/*` |
| Interfaces | `/api/interfaces/*` |
| Gateways, static routes | `/api/routing/*`, `/api/routes/*` |
| VPN | `/api/ipsec/*`, `/api/openvpn/*`, `/api/wireguard/*` |
| DHCP | `/api/kea/*`, `/api/dnsmasq/*` (ISC DHCP is a plugin) |
| DNS (Unbound) | `/api/unbound/*` |
| IDS/IPS (Suricata) | `/api/ids/*` |
| Certificates | `/api/trust/*` |
| Users and groups | `/api/auth/*` |
| HA sync | `/api/core/hasync/*`, `/api/core/hasync_status/*` |
| Host discovery | `/api/hostdiscovery/*` |
| Diagnostics | `/api/diagnostics/*` |

### Configuration Lifecycle
1. API call validates against the model and writes `/conf/config.xml`
2. **Apply** / **reconfigure** endpoint reloads the affected service
3. Service reads the updated configuration

```
POST /api/firewall/filter/add_rule -> modifies config
POST /api/firewall/filter/apply    -> reloads pf rules
```

## Suricata v8 Integration

### Capture Modes
- **PCAP live mode (IDS)**: alerts only
- **Netmap (IPS)**: inline on selected interfaces through netmap; needs driver support, or set tunable `dev.netmap.admode=2` for emulated mode
- **Divert (IPS)** (26.1+): pf rules with `Divert-to` pass traffic to Suricata listeners through divert sockets (maximum 16 listeners since 26.7.11; usually one per CPU)

### Detection and Prevention
- **Rule matching**: multi-pattern engine (Aho-Corasick, or Vectorscan since 26.7.10)
- **Protocol parsers**: HTTP, TLS, DNS, SMTP, FTP, SSH, SMB and others
- **Flow tracking**: per-flow state

### Rule Management
- **Rule sources**: ET Open, ET Pro, abuse.ch, custom
- Enable, disable or change the action of individual rules; policies apply actions in bulk
- Scheduled rule updates

### Logging
- **EVE JSON**: structured log, one JSON object per event
- **SIEM integration**: forward via syslog

## Unbound DNS Resolver

### Architecture
- Validating, recursive, caching resolver; default DNS service on new installs
- **DNSSEC**: enabled with the DNSSEC option in General settings
- Can forward queries to upstream resolvers, in clear text or with DNS over TLS

### DNS Privacy
- **DNS over TLS (DoT)**: encrypts queries to upstream resolvers (port 853)
- Unbound settings offer no DNS-over-HTTPS upstream

### Blocklists
- Predefined sources or custom plain-text URLs, allowlist, explicit and wildcard domains
- Multiple policies by source network; built-in tester
- Complementary to (not replacement for) Suricata IDS/IPS

### Advanced Features
- **Host Overrides**: custom records for internal hosts
- **Query Forwarding**: send specific domains to designated servers (supersedes Domain Overrides)
- **DNS64**: synthesize AAAA records; needs NAT64
- **Access Lists**: define which clients can use the resolver
- **Custom options**: files in `/usr/local/etc/unbound.opnsense.d`

## FRRouting (FRR) Plugin

### Architecture
FRR is a suite of routing protocol daemons:
- **zebra**: Routing table manager; interfaces with kernel routing table
- **bgpd**: BGP (Border Gateway Protocol) daemon
- **ospfd / ospf6d**: OSPF v2 (IPv4) and v3 (IPv6) daemons
- **ripd / ripngd**: RIP v2 and RIPng daemons
- **bfdd**: BFD (Bidirectional Forwarding Detection) daemon
- **staticd**: Static route manager

### Plugin Scope
- RIPv1/v2, OSPFv2/v3, BGPv4 and BFD through the `os-frr` plugin
- Optional automatic firewall rules for the enabled protocols
- Route maps and prefix lists for filtering and policy

### Management
- **GUI**: Routing menu
- **vtysh**: FRR CLI for inspection
- **API**: plugin endpoints

### Use Cases
- Multi-site dynamic routing with OSPF/BGP
- ISP peering with eBGP (Unicast CARP allows CARP on peering links that cross router boundaries)

## Zenarmor (Sensei) DPI

### Architecture
- Third-party plugin from Sunny Valley: `os-sunnyvalley` (repository), then `os-sensei`
- Uses netmap to read Ethernet frames; hardware offloading must be disabled
- Cloud-backed categorization and threat intelligence; local or remote Elasticsearch for reporting

### Capabilities
- Application and cloud application control
- Web filtering and security categories
- User-based filtering and reporting, Active Directory integration
- Application and category traffic shaping

### Licensing
- Free Edition, plus paid subscriptions (SOHO, Business and higher); current limits and prices are on zenarmor.com

## Host Discovery (hostwatch)

### Mechanism
- Listens for ARP and NDP messages on the selected Ethernet interfaces
- Keeps a persistent neighbor database and logs IP-to-MAC changes
- Promiscuous mode is optional and rarely needed

### Data Shown
- MAC and IP addresses (IPv4 and IPv6), last seen, interface
- Hostname from reverse DNS
- Firewall state and traffic statistics per address (runtime only)

### Use Cases
- Asset inventory, spotting unknown hosts (ship the discovery log via syslog for alerting)
- Source for captive portal, MAC aliases and Kea delegated-prefix routes

## Plugin Ecosystem

### Plugin Architecture
- Plugins distributed as FreeBSD packages
- Install/remove via GUI (System > Firmware > Plugins) or CLI (`pkg install`)
- Plugin configuration integrates into OPNsense GUI and config.xml
- API endpoints provided by plugins follow same MVC/API pattern

### Common Plugins
| Plugin | Purpose | API |
|---|---|---|
| os-frr | Dynamic routing (BGP, OSPF, BFD) | Yes |
| os-haproxy | L7 load balancer / reverse proxy | Yes |
| os-nginx | Nginx reverse proxy / WAF | Yes |
| os-acme-client | Let's Encrypt automation | Yes |
| os-freeradius | 802.1X / RADIUS server | Yes |
| os-zerotier | ZeroTier overlay networking | Yes |
| os-telegraf | Metrics export to InfluxDB | Yes |
| os-netdata | Real-time monitoring dashboard | No (web only) |
| os-wazuh-agent | Wazuh SIEM integration | No |
| os-git-backup | Config versioning in Git | Yes |

### Plugin Development
- MVC pattern: Model (XML schema), View (Volt templates), Controller (PHP)
- API auto-generated from model schema
- Documentation: https://docs.opnsense.org/development/

## CARP / pfsync HA

### Same as pfSense (Shared Heritage)
OPNsense uses identical CARP/pfsync mechanism from FreeBSD:
- CARP protocol for VIP failover
- pfsync protocol for state table synchronization
- XMLRPC for configuration synchronization

### OPNsense-Specific Considerations
- HA settings and remote service control exposed via API (`/api/core/hasync*`)
- Plugin configurations must be manually verified for sync (not all plugins support config sync)
- FRR plugin: routing sessions are not carried by pfsync; BGP/OSPF reconverge on failover
- Keep both nodes on the same release; see "Sync compatibility" in HA settings (24.7+)

## WireGuard

### Kernel Module
- FreeBSD kernel WireGuard, part of the base system since 24.1
- Cryptographic primitives: Curve25519, ChaCha20-Poly1305, BLAKE2s, SipHash

### Configuration
- GUI: VPN > WireGuard
- API: `/api/wireguard/*`
- Per instance: listen port, keys, tunnel address, MTU
- Per peer: public key, pre-shared key, allowed IPs, endpoint, keepalive
- Peer generator creates client configurations (QR code); new generated peers get a PSK (26.7.11)

### Features
- Site-to-site and road warrior modes
- Multiple peers per instance, IPv4/IPv6 dual-stack
- Assign the instance as an interface for gateways and selective routing

## IPv6

### Capabilities
- pf IPv6 filtering
- DHCPv6 and router advertisements (Dnsmasq, Kea, radvd); Router Advertisements managed by MVC/API since 26.1
- SLAAC, DNS64 (Unbound), NAT64 (Tayga plugin)
- 6in4 tunnel brokers, 6to4, 6rd
- NPTv6

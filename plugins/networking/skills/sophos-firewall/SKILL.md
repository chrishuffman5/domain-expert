---
name: sophos-firewall
description: "Expert coverage of Sophos Firewall (XGS/XGV) across all versions: Xstream architecture, three-lane processing, Synchronized Security heartbeat, TLS inspection, Sophos Central management, ZTNA gateway, SD-WAN, CIS health checks, and v22 containerized services. Use for \"Sophos Firewall\", \"XGS\", \"Xstream\", \"Synchronized Security\", \"Security Heartbeat\", \"Sophos Central\", \"Sophos ZTNA\", \"Sophos WAF\", \"Sophos SD-WAN\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `firewall` skill."
license: MIT
---

# Sophos Firewall

This skill covers Sophos Firewall across supported versions (mainly v22 and v23).

**Current version (as of December 2026):** SFOS 23.0 GA (build 371, released November 4, 2026). The latest v22 release is 22.0 MR3.

| SFOS | Lifecycle state (retirement calendar, December 4, 2026) |
|---|---|
| 23.0 GA, 22.0 MR3 | Maintained |
| 22.0 MR2, 19.0 MR2 | Supported, no end-of-life date declared |
| 22.0 MR1 | End of life March 31, 2027 |
| 21.5 MR1/MR2 | End of life May 31, 2027 |
| 22.0 GA, 21.5 GA, 21.0, 20.0 and earlier releases other than the above | End of life |

**Hardware:** 23.0 does not support XG or SG Series appliances (XG is end of life). It runs on XGS appliances, virtual and software appliances, and cloud platforms.

Areas of expertise include:

- Xstream architecture and three-lane processing (TLS Inspection, FastPath, DPI Engine)
- XGS hardware with dedicated Xstream Flow Processors
- Synchronized Security and Security Heartbeat integration with Sophos Endpoint
- Firewall rule design (network rules, WAF rules, linked NAT)
- SSL/TLS inspection (outbound forward proxy, inbound reverse proxy, TLS 1.3)
- Sophos Central cloud management (called Sophos Fusion in v23 material) and zero-touch deployment
- ZTNA gateway deployment and micro-segmentation
- SD-WAN with performance-based routing
- v22 containerized control plane and firewall health check
- API automation: XML API, v23 REST API, Sophos Central APIs

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Use diagnostic commands and log analysis
   - **Policy design** -- Apply network firewall rules (top-down, implicit deny) and WAF rules
   - **Architecture** -- Load `references/architecture.md` for Xstream lanes, XGS hardware, Synchronized Security
   - **Integration** -- Synchronized Security, Central management, ZTNA, XDR
   - **Automation** -- Local API or Sophos Central REST API

2. **Identify version** -- Determine firmware version (v20 through v23). Version matters: containerized services and the health check require v22, the on-box REST API requires v23, Xstream Flow Processor requires XGS hardware.

3. **Load context** -- Read the reference file for deep knowledge.

4. **Analyze** -- Apply Sophos-specific reasoning, not generic firewall advice. Consider the Xstream lane model for performance questions.

5. **Recommend** -- Provide actionable guidance with WebAdmin GUI paths or CLI commands.

6. **Verify** -- Suggest validation steps using diagnostic commands, log analysis, or Central dashboards.

## Core Architecture: Xstream

Xstream is the data plane architecture with three processing lanes:

### 1. TLS Inspection Lane
- Hardware-accelerated TLS 1.3 decrypt/re-encrypt using the dedicated Xstream Flow Processor (XGS hardware)
- Full DPI applied to HTTPS without CPU bottleneck
- Certificate pinning bypass lists, category exclusions, per-rule inspection policies
- On non-XGS hardware, TLS inspection runs on general-purpose CPU

### 2. FastPath Lane
- Trusted, already-inspected traffic offloaded to hardware FastPath
- No further processing; line-rate forwarding
- Dramatically reduces CPU load for established sessions
- Flows graduate to FastPath after passing full DPI on first packets

### 3. DPI Engine Lane
- Deep Packet Inspection for new/untrusted flows
- Runs IPS signatures (containerized from v22), application identification, malware scanning, web filtering
- CPU-bound processing for complex inspection
- From v22, the control plane supports running services such as IPS as containers

### Adaptive Traffic Routing
Xstream routes each flow to the appropriate lane based on trust level, rule policy, and content type. Previously inspected flows graduate to FastPath automatically. Suspicious or unclassified traffic routed through full DPI.

## Firewall Rules

### Network Firewall Rules
- Standard zone-based 5-tuple matching (source zone, destination zone, source/destination IP, service/port)
- Application-aware matching independent of port
- **Security Profiles** attached per rule: IPS, web filter, application control, SSL inspection, QoS
- **User identity** matching via AD/LDAP SSO, RADIUS, Captive Portal
- Rules evaluated top-down; implicit deny at bottom
- **Linked NAT** -- NAT applied directly within a firewall rule or as separate rule

### WAF Rules (Web Application Firewall)
- L7 protection for published web applications (reverse proxy mode)
- OWASP Top 10 protection, form hardening, cookie signing
- URL/verb-based access control, geographic restrictions
- Client authentication (form-based, NTLM, client certificate)
- Load balancing with health checks

## SSL/TLS Inspection

- TLS 1.0 through TLS 1.3 decryption
- **Outbound (forward proxy)** -- Inspect user HTTPS; re-signs with Sophos CA
- **Inbound (reverse proxy / WAF)** -- Terminate TLS for published apps
- **Inspection profiles** -- Configure which categories, networks, users are inspected/excluded
- Certificate-pinned site bypass list
- Hardware acceleration via Xstream Flow Processor (XGS only)

## Synchronized Security

The integration layer between Sophos Firewall and Sophos Endpoint (Intercept X):

### Security Heartbeat
- Endpoint agent sends continuous encrypted heartbeat to the firewall
- Health status: **Green** (healthy), **Yellow** (PUA detected), **Red** (active threat)
- Firewall makes real-time policy decisions based on endpoint health:
  - Red: isolate endpoint (block all except Sophos Central remediation)
  - Yellow: restrict access (configurable)
  - Missing heartbeat: optionally restrict

### Lateral Movement Protection
- Compromised endpoints (Red heartbeat) automatically isolated from the network
- Other endpoints on the same VLAN cannot communicate with the isolated host
- Isolation occurs in seconds, faster than manual SOC response
- Prevents ransomware lateral movement without manual intervention

### Active Threat Response
- SOC analysts using Sophos MDR or XDR can manually trigger Synchronized Security responses
- Extends automated endpoint isolation to human-in-the-loop SOC actions

## Sophos Central Cloud Management

- **Single pane of glass** -- Manage Firewall, Endpoint, Email, Mobile, Wireless, ZTNA
- **Group policies** -- Deploy configuration templates across multiple firewalls
- **Cloud reporting** -- Log analysis, traffic dashboards, compliance reports without on-prem log server
- **Firmware management** -- Schedule updates, rollback
- **Zero-touch deployment** -- Pre-register serial, pre-build config in Central, ship to site, auto-provisions on power-up

## ZTNA Gateway

- ZTNA Gateway replaces traditional VPN with identity and device-aware access
- Combined ZTNA + Intercept X agent (no separate VPN client)
- Access decisions based on: user identity (SAML/OIDC), device health (heartbeat), application policy
- Micro-segmentation: users access only authorized applications, not network segments
- Red heartbeat automatically revokes ZTNA access mid-session
- Managed entirely from Sophos Central

## SD-WAN

- **Performance-based routing** -- Dynamic WAN link switching based on measured latency, jitter, packet loss
- **Policy-based routing** -- Route specific apps/user groups over preferred WAN links
- **WAN link load balancing** -- Active/active across multiple ISPs
- **Traffic shaping and QoS** -- Per-application, per-user bandwidth allocation
- **SD-WAN orchestration** -- Configure from Sophos Central

## Version Highlights

### v23.0
- Firewall AI Assistant (natural-language rule management in Sophos Fusion) and Sophos AI Defense with Generative AI app and web categories
- On-box REST API with API-key authentication and OpenAPI 3.0
- Redesigned firewall rule management; zone limit raised from 100 to 248
- HA: SSD health monitoring, failover detection reduced from 4 s to 300 ms, 24 monitored ports
- OpenID Connect SSO with Microsoft Entra ID and Google Workspace; Entra ID for Synchronized Security
- Upgraded routing engine and unified routing console; BFD for BGP and static routes (experimental)
- DNS over HTTPS and DNSSEC support, mDNS reflector, IPv6 IPoE, WAF per-path actions
- Upgrade note: Chromebook users must uninstall the old User ID extension and install the new one; existing Entra ID configurations move to the OpenID Connect server type

### v22
- Firewall health check against CIS benchmarks and other best practices
- New control plane with containerization, hardened kernel (6.6+), new anti-malware engine
- Sophos XDR Sensor for Linux for remote integrity monitoring
- MR1: NDR Essentials on all platforms; legacy remote access IPsec retired (migrate before upgrading)
- MR2: PQC detection and control
- MR3: command to turn off strict policy checks for site-to-site IPsec with shared SAs

## XGS Hardware

| Line | Models | Sales status |
|---|---|---|
| Current desktop | XGS 88(w), 108(w), 118(w), 128(w), 138 | Available |
| First-generation desktop | XGS 87(w), 107(w), 116(w), 126(w), 136(w) | End of sale; end of life September 30, 2030 |
| 1U | XGS 2100, 2300, 2380, 3100, 3300, 3380, 4300, 4500, 4580 | Available |
| High end | XGS 5500, 5580, 6500, 7500, 8500 | Available |

Size from the current Sophos datasheet; do not quote throughput or port counts from memory.

## API

### XML API
- Base URL: `https://<firewall-ip>:4444/webconsole/APIController`
- XML requests that carry the administrator login; restrict API access to allowed source IPs
- Covers configuration objects (get, set, remove)

### REST API (v23+)
- On-box REST API with API-key authentication, described with OpenAPI 3.0

### Sophos Central API
- REST API (JSON) for central management, reporting and SIEM integration

## Diagnostic Commands

Device console commands (documented in the v20.0 command-line help; confirm on your release):

```bash
# Packet capture and drop analysis (BPF filter)
tcpdump 'host 10.1.1.10 and port 443'
drop-packet-capture 'host 10.1.1.10 and port 443'

# Status
show interfaces
show static-route
show ips-settings
show license_status

# Path tests
ping 8.8.8.8
traceroute 8.8.8.8
```

Never enter incomplete commands on a production firewall: the documentation warns it can leave the access_server daemon unresponsive. For rule matching use Log viewer and the policy test tool in the web console.

## Common Pitfalls

1. **Not enabling TLS inspection** -- Sophos Firewall without TLS inspection cannot inspect encrypted traffic. IPS, AV, web filtering are blind to HTTPS content.

2. **Ignoring Synchronized Security** -- The heartbeat integration is Sophos's key differentiator. Deploy Sophos Endpoint alongside Sophos Firewall for full value.

3. **WAF vs network rules confusion** -- WAF rules protect published web applications (reverse proxy). Network rules handle general traffic. Different rule types for different use cases.

4. **FastPath not engaging** -- If Xstream shows high DPI load but low FastPath, check that inspection profiles are configured to allow flow graduation.

5. **Zero-touch deployment without pre-staging** -- The appliance must be pre-registered in Sophos Central before shipping. Serial number registration is required.

6. **Upgrading XG/SG hardware to v23** -- Not supported. Migrate the configuration to XGS, virtual or software platforms first.

7. **Health check findings ignored** -- Critical findings represent real risk. Prioritize remediation starting with Critical/High severity.

## Official Vendor Sources
Cite and fetch only these domains for Sophos Firewall; anything else needs owner vetting.
- Vendor: Sophos
- Domains: `www.sophos.com`, `docs.sophos.com`
- Key pages: https://docs.sophos.com/releasenotes/output/en-us/nsg/latest/index.html, https://docs.sophos.com/nsg/product-retirement-calendar/index.html, https://www.sophos.com/en-us/trust/post-quantum-cryptography-at-sophos, https://docs.sophos.com/nsg/sophos-firewall/20.0/Help/en-us/webhelp/onlinehelp/AdministratorHelp/Certifications/FIPS/index.html, https://www.sophos.com/en-us/blog/sophos-firewall-v22-mr2

## Post-Quantum Cryptography (PQC)

As of 2026-12, Sophos Firewall v22 MR2+ can detect and block pure and hybrid ML-KEM key exchanges (IPS; the new PQC patterns ship disabled) and Web Protection can stop sessions negotiating PQC algorithms it cannot inspect; no PQC key exchange ships yet for IPsec, SSL VPN, TLS inspection re-encryption or the admin console; Sophos lists hybrid PQ TLS (OpenSSL 3.5+) and ML-KEM for IPsec VPN as "In progress" toward "quantum ready by 2029".

- Always decide per web category whether to decrypt (client held to classical key exchange) or not decrypt (browser keeps hybrid ML-KEM end to end); record it as an accepted risk.
- Always run IPsec as IKEv2 with AES-256-GCM, DH/PFS group 20+ and short lifetimes; there is no PPK or ML-KEM option yet.
- For tunnels or published apps that need PQ protection now, terminate them on a PQC-capable gateway or reverse proxy behind the firewall.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, verification and interim hardening.

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- XGS hardware, Xstream architecture, Synchronized Security, Sophos Central, ZTNA, SD-WAN. Read for "how does X work" questions.
- `references/encryption.md` -- Storage (config backup) and transport (admin, VPN, inspection) encryption, PQ status, actions, sources.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status by version, configuration, verification, interim hardening. Read for any PQC, ML-KEM, PPK or CNSA 2.0 question.

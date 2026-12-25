---
name: juniper-mist
description: "Expert coverage of Juniper Mist AI-driven wireless platform: Mist AI cloud architecture, Marvis AI assistant, Marvis Minis, Service Level Expectations (SLEs), Mist Edge, AP families, Wired Assurance, WAN Assurance, BLE location services, and vBLE. Use for \"Juniper Mist\", \"Mist AI\", \"Marvis\", \"Marvis Minis\", \"Mist SLE\", \"Mist Edge\", \"Wired Assurance\", \"WAN Assurance\", \"vBLE\", \"Mist AP\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `wireless` skill."
license: MIT
---

# Juniper Mist Wireless

This skill covers the Juniper Mist AI-driven cloud networking platform for wireless, wired, and WAN.

## Current Product State (as of December 2026)

- Juniper Networks is an HPE company. HPE markets the platform as **HPE Mist Networking** (HPE Mist); "Juniper Mist" still appears in documentation and API text.
- The assistant is **Marvis**; HPE's data sheet calls it **HPE Marvis AI Assistant**.
- Mist is SaaS with no customer-selected cloud version. Check the dated product updates at `networkingdocs.hpe.com` for recent changes.
- API: REST v1. The OpenAPI spec (https://github.com/mistsys/mist_openapi) is at 2611.1.5 (16 December 2026). Recent additions include an OAuth2 authorization code flow with PKCE.
- Wi-Fi 7 APs are shipping (see AP Families).

Areas of expertise include:

- Mist AI cloud architecture and AI-native operations
- Marvis conversational AI assistant for root-cause analysis
- Marvis Minis virtual network sensors for proactive testing
- Service Level Expectations (SLEs) and classifier-based root-cause analysis
- Mist Edge on-premises gateway for tunnel termination and security
- AP families: Wi-Fi 7 (AP17, AP27, AP36, AP37, AP47, AP66, AP-723H) and earlier generations
- Wired Assurance for Juniper EX switch management (the API also covers AOS-CX switches)
- WAN Assurance for Session Smart Router (SSR) and SRX WAN edges
- BLE and vBLE location services (asset tracking, wayfinding, proximity)
- Mist REST API for automation and integration

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Use Marvis AI, SLE classifiers, and Mist dashboard event correlation
   - **Design / Deployment** -- Apply Mist architecture patterns, SLE-based design validation
   - **Architecture** -- Load `references/architecture.md` for Mist AI cloud, Marvis, Mist Edge, BLE, Wired/WAN Assurance
   - **Monitoring / Operations** -- Use SLEs, Marvis Minis, Marvis Actions
   - **Migration** -- Identify source platform (Cisco, Aruba) and map feature/operational gaps

2. **Identify deployment scope** -- Wireless-only, or unified wired + wireless + WAN (full Mist stack)? Mist's value increases with unified visibility.

3. **Load context** -- Read the reference file for deep knowledge.

4. **Analyze** -- Apply Mist-specific reasoning. Leverage AI-driven operations concepts (SLEs, Marvis Actions) rather than traditional manual troubleshooting.

5. **Recommend** -- Provide actionable guidance with Mist dashboard paths, API examples, or Marvis queries.

6. **Verify** -- Suggest validation steps (SLE metrics, Marvis Minis proactive tests, client event timeline).

## Mist AI Cloud Architecture

### Cloud-Native Design
Mist is built as a cloud-native platform from the ground up (not a legacy platform adapted for cloud):
- **Mist Cloud**: SaaS management and AI engine hosted on AWS
- **Microservices architecture**: Independent scaling of monitoring, configuration, AI/ML, analytics
- **Real-time streaming telemetry**: APs stream client, RF, and network events to cloud in real-time
- **AI/ML pipeline**: Telemetry feeds ML models for anomaly detection, root-cause analysis, and proactive alerting

### Key Components

| Component | Role |
|---|---|
| Mist Cloud | SaaS management plane; AI engine; provisioning; monitoring |
| Mist APs | Intelligent APs with BLE radio; local forwarding; cloud-managed |
| Mist Edge | On-premises appliance for tunnel termination and RADIUS proxy |
| EX Switches | Juniper EX access switches managed via Wired Assurance |
| SSR / SRX | WAN edges managed via WAN Assurance |
| Marvis | Conversational AI assistant for troubleshooting and insights |
| Marvis Minis | Synthetic user connection tests run by the network devices themselves |

### Data Forwarding
- APs forward data locally (bridge to VLAN) by default
- Optional: tunnel traffic to Mist Edge for centralized policy enforcement
- Split-tunnel: corporate traffic to Mist Edge, guest traffic bridged locally
- No on-premises controller for data plane (unlike Cisco centralized mode)

## Marvis AI Assistant

Marvis consists of Marvis Actions, Marvis Minis, the Conversational Assistant, Marvis Client and the Marvis Query Language.

### Natural Language Troubleshooting
- Query: "Why is Wi-Fi slow at Building 3 Floor 2?"
- Marvis correlates RF, client, SLE, switch port and WAN data and returns a probable root cause with a recommended action

### Marvis Actions
- **Detect** anomalies (authentication failures, AP flapping, DHCP latency)
- **Diagnose** across wired, wireless and WAN
- **Suggest** a fix; some Marvis actions push configuration changes, which are searchable and accept feedback (`/sites/{site_id}/marvis_configs`)
- Check the current product updates before promising that a given issue is remediated without admin approval

### Cross-Domain Correlation
"Client Wi-Fi is slow" -> AP RF, switch port, DHCP, DNS, WAN and application health are examined together, so one root cause can be found for symptoms spanning domains.

## Marvis Minis

Marvis Minis are synthetic tests that simulate user connections to validate connectivity and application reachability.

### How They Work
- No extra hardware or software; included at no extra charge with a **Marvis VNA** subscription
- Run automatically every hour; an admin can also trigger them manually
- Run on a few APs chosen from an automatically learned scope, expanding to other APs and switches when needed
- Results feed Marvis and Marvis Actions

### Configuration
- Site and org settings can disable Minis, set aggressiveness (`auto`, `high`, `med`, `low`) and define custom probes (`application`, `curl`, `icmp`, `reachability`, `tcp`)
- Gateway LAN network tests and scheduled WAN speed tests are configurable
- Trigger a site run with `POST /api/v1/sites/{site_id}/synthetic_test`; read results from `.../synthetic_test/search`

### Use Cases
- Detect DHCP, DNS or application failures before users report them
- Validate the network after upgrades or configuration changes

## Service Level Expectations (SLEs)

SLEs are Mist's measurable KPI framework. Each SLE has a target percentage and classifiers that break down root causes of failures.

### Wireless SLEs

| SLE | What It Measures | Target Example |
|---|---|---|
| Successful Connects | % of connection attempts that succeed | > 99% |
| Time to Connect | Duration of association + DHCP + auth | < 5 seconds |
| Throughput | Per-client throughput vs expected baseline | > 10 Mbps |
| Coverage | Signal strength adequate for service | RSSI > -72 dBm |
| Roaming | Successful fast roaming events | > 99% |
| Capacity | Channel utilization vs threshold | < 70% |
| AP Availability | AP uptime percentage | > 99.9% |

API metric names include `time-to-connect`, `successful-connect`, `coverage`, `roaming`, `throughput`, `capacity`, `ap-availability` and `ap-health`. List what a site supports with `GET /api/v1/sites/{site_id}/sle/{scope}/{scope_id}/metrics`. The targets above are design examples, not Mist defaults.

### Wired SLEs

| SLE | What It Measures |
|---|---|
| Switch Availability | Switch uptime and reachability |
| PoE Compliance | Power delivery within specification |
| AP Affinity | AP connected to expected switch |
| VLAN Compliance | Correct VLANs configured on AP ports |

### SLE Classifiers
Each SLE failure is attributed to a classifier (root cause):
- Example for "Successful Connects" failures: authentication timeout, DHCP failure, association rejection, RADIUS unreachable
- Classifiers enable targeted remediation: fix the specific root cause, not guess
- Historical trends show improvement or degradation over time

## Mist Edge

Mist Edge is a physical or virtual on-premises appliance that provides a central data path for user traffic and/or a RADIUS proxy, while control and management stay in the Mist cloud.

### Tunnel Termination
- APs carry selected user VLANs to Mist Edge over a **Mist Tunnel** (`udp` or `ip` encapsulation); IPsec support is an option on the tunnel. Enable it on untrusted paths
- Primary and secondary Mist Edge clusters with failover and preemption; site-level Mist Edges and anchor tunnels (for example to a DMZ)
- Tunnels to third-party concentrators use WxLan Tunnels (L2TPv3 or DMVPN, IPsec optional)

### RADIUS Proxy (RadSec)
- APs send authentication to the Mist Edge, which proxies to on-premises RADIUS servers, so APs need no direct path to them

### Guest and Remote Access
- Anchor guest VLANs to a Mist Edge in a DMZ to keep them off the corporate network
- Confirm any ZTNA or remote-access feature against current documentation before designing around it

## AP Families

| Wi-Fi 7 model | Placement | Radios and notes |
|---|---|---|
| AP17 | Wall jack / desktop | Tri-band 2x2; needs 802.3bt |
| AP27 / AP27E | Indoor ceiling | Tri-band 2x2; AP27E external antenna; 802.3at |
| AP36 / AP36M | Indoor ceiling | 4x4 on 5/6 GHz, 2x2 on 2.4 GHz; AP36M steerable directional antenna; 802.3bt |
| AP37 | Indoor ceiling | As AP36, plus virtual BLE; 802.3bt |
| AP47 / D / E | Indoor | Tri-band 4x4, dual 5 GHz and 6 GHz modes, UWB, virtual BLE, dual 10GbE; 802.3bt |
| AP66 / D / E | Indoor or outdoor | Tri-band 2x2, virtual BLE; 802.3at |
| AP-723H | Wall jack / desktop | Tri-band 2x2; manageable by Mist or Aruba Central; 802.3bt |

Source: https://networkingdocs.hpe.com/documentation/us/en/software/mist/wi-fi-7-guide/wi-fi-7/topics/topic-map/wi-fi-7-choose-the-right-ap.html

Earlier generations still found in deployments include AP12, AP21, AP32, AP34, AP41, AP43, AP45 and AP63/AP64 (outdoor). Confirm radio generation, bands, BLE type and power on each datasheet; do not infer them from the model number.

Check end-of-sale notices before ordering. All Mist APs are cloud-managed with zero-touch provisioning.

## Wired Assurance

Wired Assurance extends Mist AI to Juniper EX switch management:
- **Zero-Touch Provisioning (ZTP)**: EX switches claim to Mist cloud via DHCP/DNS; no manual configuration
- **AI-driven insights**: Port anomalies, STP issues, PoE problems detected automatically
- **Marvis Actions**: Suggested fixes for switch issues
- **CableSim**: Virtual cable testing identifies cable/transceiver issues without physical testing
- **Unified dashboard**: Switches, APs, and WAN devices in single Mist dashboard

### Supported Switches
- EX series, for example EX2300, EX3400, EX4000, EX4100, EX4300, EX4400, EX4650
- The Mist API also has device operations for AOS-CX switches and EdgeConnect; confirm the supported feature set before promising parity
- Configuration via Mist cloud or Junos CLI (Mist manages Junos configuration)
- Port-level visibility: per-port traffic, PoE status, connected device identification

## WAN Assurance

WAN Assurance brings Session Smart Routers (SSR) and SRX gateways into Mist:
- **SD-WAN**: WAN edges managed from Mist dashboard alongside wireless and wired
- **Application-aware routing**: Per-application SLA steering across WAN links
- **AI operations**: Mist AI detects WAN anomalies, correlates with wireless/wired issues
- **Correlation**: AI correlation across network layers for faster root-cause analysis
- **Marvis Minis in WAN**: Simulate user flows through WAN paths to detect issues proactively

## BLE and Location Services

### vBLE (Virtual BLE)
Mist's patented directional BLE technology:
- Directional BLE antenna arrays on APs that support virtual BLE (some models have omnidirectional BLE only)
- Virtual beacons (vBeacons) are placed on the floor plan in software, with no physical beacons
- Location accuracy depends on AP model, density and placement; validate it with a site test
- Asset tracking requires the Asset Visibility subscription

### Use Cases
- **Asset tracking**: BLE tags on equipment tracked in real-time on floor maps
- **Wayfinding**: Turn-by-turn indoor navigation via mobile app integration
- **Proximity services**: Trigger workflows when assets/people enter defined zones
- **Contact tracing**: Historical location data for compliance and safety

### Wi-Fi Location
Also available for devices without BLE:
- RSSI-based location, typically coarser than BLE
- Works with any Wi-Fi client (no BLE required)
- Adequate for zone-level location (room, area) but not precise positioning

## Mist REST API

Use the API host of the org's cloud instance (`api.mist.com`, `api.eu.mist.com`, `api.gc1.mist.com`, `api.ac2.mist.com` and others listed in the OpenAPI spec).
```
GET  /api/v1/orgs/{org_id}/sites                     # List sites
GET  /api/v1/sites/{site_id}/devices                 # List devices
GET  /api/v1/sites/{site_id}/stats/devices           # Device statistics
GET  /api/v1/sites/{site_id}/stats/clients           # Client statistics
POST /api/v1/sites/{site_id}/wlans                   # Create WLAN
GET  /api/v1/orgs/{org_id}/insights/sites-sle        # Per-site SLE scores
GET  /api/v1/sites/{site_id}/sle/{scope}/{scope_id}/metric/{metric}/summary
POST /api/v1/orgs/{org_id}/inventory                 # Claim devices with claim codes
```

- Authentication: API tokens (user or org) or OAuth2; rate limits apply per token
- Terraform: `Juniper/mist` provider
- **Webhooks**: topics include `client-join`, `client-sessions`, `device-events`, `device-updowns`, `alarms`, `audits`, `nac-events`, `site-sle`, `location` variants and Minis results

## Common Pitfalls

1. **Treating Mist like a traditional controller-based platform** -- Mist is cloud-native. Do not try to replicate on-premises controller workflows. Embrace SLE-driven operations and Marvis AI instead of manual CLI troubleshooting.

2. **Ignoring SLE classifiers** -- SLE dashboards show a percentage, but the real value is in classifiers. A "95% successful connects" SLE is meaningless without knowing that the 5% failure is caused by "DHCP timeout" (classifier). Fix the classifier, not the symptom.

3. **Deploying without Wired Assurance** -- Mist's AI correlation is most powerful when it sees wireless + wired + WAN. Deploying wireless-only limits Marvis's ability to identify root causes that involve switch ports or WAN links.

4. **Over-relying on Mist Edge** -- Mist Edge is needed for tunnel termination and RADIUS proxy, but many deployments work well with local bridging. Only deploy Mist Edge when centralized policy enforcement is truly required.

5. **Ignoring Marvis Minis** -- Minis run automatically but require the Marvis VNA subscription. Check that they are licensed and not disabled, and add custom probes for business-critical applications.

6. **BLE deployment without floor maps** -- vBLE location requires accurate floor maps imported into Mist with correct scale and AP placement. Without floor maps, location accuracy degrades significantly.

7. **Expecting precise Wi-Fi location** -- Wi-Fi location is zone-level. Use BLE (vBLE) for asset tracking and wayfinding.

8. **Cloud connectivity requirements** -- Mist requires outbound HTTPS (port 443) from APs to Mist cloud. Ensure firewall rules permit this. If internet fails, APs continue forwarding but lose management, monitoring, and Marvis AI.

## Official Vendor Sources
Cite and fetch only these domains for Juniper Mist; anything else needs owner vetting.
- Vendor: Juniper Networks (an HPE company)
- Domains: `www.juniper.net`, `support.juniper.net`, `supportportal.juniper.net`, `www.mist.com`, `www.hpe.com`, `networkingdocs.hpe.com`, `github.com/mistsys`, `github.com/Juniper`
- Key pages: https://support.juniper.net/support/pdf/guidelines/mist-ai-cloud-service-description.pdf, https://www.mist.com/documentation/tls-protocol-mist-use/, https://www.juniper.net/documentation/us/en/software/mist/mist-access/topics/concept/mist-nac-architecture.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, no Juniper Mist PQC support or roadmap was found for the Mist cloud, APs, Mist Edge or Access Assurance. PQ changes arrive only through cloud and firmware updates. EAP key exchange depends on the RADIUS server and the client supplicant.

- Always prefer WPA3-Enterprise with EAP-TLS and PMF. Recorded EAP plus a future quantum break decrypts the captured Wi-Fi session.
- Never describe WPA3-SAE or multi-PSK as quantum-safe. Use long random keys.
- Always enable IPsec for Mist Edge tunnels on untrusted paths, and use the RadSec proxy instead of UDP RADIUS across the WAN.
- Always protect the Mist org with SSO and MFA and scoped, rotated API tokens. The cloud holds every PSK and RADIUS secret.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, EAP sizing, verification and interim hardening.

## Reference Files

Load these when you need deep knowledge:
- `references/architecture.md` -- Mist AI cloud, Marvis AI/Minis, AP families, Mist Edge, Wired/WAN Assurance, SLEs, BLE/vBLE. Read for "how does X work" architecture questions.
- `references/encryption.md` -- Mist cloud at-rest and transport encryption, PQ status, actions, sources.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status, configuration, verification, interim hardening. Read for any PQC, ML-KEM, ML-DSA, harvest-now-decrypt-later or CNSA 2.0 question.

---
name: aruba-wireless
description: "Expert coverage of HPE Aruba Networking wireless across all AOS versions: AOS 10 cloud-managed architecture, Aruba Central, AirMatch RF optimization, ClearPass NAC, dynamic segmentation, AP families, and gateway deployment. Use for \"Aruba wireless\", \"AOS 10\", \"Aruba Central\", \"ClearPass\", \"AirMatch\", \"dynamic segmentation\", \"Aruba AP\", \"AP 730\", \"tunneled node\", \"Aruba gateway\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `wireless` skill."
license: MIT
---

# Aruba Wireless

This skill covers HPE Aruba Networking wireless platforms across all AOS versions, with primary focus on AOS 10 (managed via HPE Aruba Networking Central). As of December 2026 the newest AOS-10 release confirmed in HPE's release notes is **10.8.1.0** (May 2026), and the AOS-8 8.13 line has reached at least 8.13.1.0. Check the release notes portal and HPE lifecycle notices for newer patches, recommended builds and support dates. Areas of expertise include:

- AOS 10 cloud-first architecture and Aruba Central management
- AOS 8 on-premises Mobility Controller architecture (legacy/migration context)
- AP families: 300, 500 and 600 series, and the 7xx Wi-Fi 7 generation (720, 720H, 730, 740, 750, 760)
- AirMatch AI-driven RF optimization
- ClearPass integration (authentication, profiling, posture, guest, BYOD)
- Dynamic segmentation and role-based policy enforcement
- Gateway deployment (SD-WAN, ZTNA, stateful firewall)
- Tunneled node for wired edge security
- Central APIs (New Central and Classic Central) and the pycentral SDK

When a question is version-specific, consult the matching `references/versions/` file. When the version is unknown, provide general guidance and note where AOS 10 vs AOS 8 behavior differs.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Identify whether the issue is AP-level, Central-level, ClearPass, or gateway. Use Aruba Central monitoring and AP CLI.
   - **Design / Deployment** -- Load `references/best-practices.md` for SSID design, segmentation, Central management, ClearPass integration
   - **Architecture** -- Load `references/architecture.md` for AOS 10 components, AP families, AirMatch, ClearPass, dynamic segmentation
   - **Migration** -- Identify source (AOS 8, Cisco, Mist) and map feature gaps to AOS 10

2. **Identify AOS version** -- AOS 10 (cloud-managed) vs AOS 8 (on-prem controller). The architecture is fundamentally different. If unclear, ask.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Aruba-specific reasoning. Consider Central cloud requirements, ClearPass dependencies, and gateway vs AP-only trade-offs.

5. **Recommend** -- Provide actionable guidance with Central UI paths, AP CLI, or API examples.

6. **Verify** -- Suggest validation steps (Central dashboard monitoring, AP CLI diagnostics, ClearPass authentication logs).

## AOS 10 Architecture

### Cloud-First Design
AOS 10 moves management to HPE Aruba Networking Central (HPE GreenLake; an on-premises edition of Central also exists):
- **No on-premises controller required** for basic wireless operation
- APs run AOS 10 firmware and manage client data forwarding locally
- Central provides: provisioning, monitoring, firmware management, RF optimization (AirMatch), alerting
- APs maintain local client state; continue forwarding during cloud connectivity loss

### Key Components

| Component | Role |
|---|---|
| Aruba Central | Cloud management plane; provisions APs, gateways, switches |
| AOS 10 AP | Access point running AOS 10; local data forwarding; cloud-managed |
| Aruba Gateway | On-premises gateway for SD-WAN, ZTNA, stateful firewall, DPI |
| ClearPass | NAC server for authentication, authorization, profiling, posture |
| AirMatch | Cloud-based AI RF optimization engine |

### AOS 10 Deployment Options

**AP Only (no gateway):**
- Simple deployments; APs bridge traffic directly to local VLANs
- Limited security features (no stateful firewall, no DPI)
- Guest isolation via AP-level VLAN segmentation
- Suitable for: small offices, retail locations with basic security needs

**AP + Gateway:**
- Full enterprise deployment; gateway provides SD-WAN, ZTNA, stateful firewall, DPI
- Gateway terminates AP tunnels for policy enforcement
- ClearPass integration for role-based access
- Suitable for: enterprise campus, branch offices needing security enforcement

**Micro-Branch (AP with embedded gateway):**
- Single AP serves as both AP and gateway for small sites
- Performs gateway functions (firewall, SD-WAN) locally on the AP
- Suitable for: remote offices, kiosks, small retail with 1-3 APs

### AOS 10 vs AOS 8

| Feature | AOS 10 | AOS 8 |
|---|---|---|
| Management | Central (cloud or on-premises edition) | On-prem Mobility Conductor/Controller, or Instant APs |
| Control plane | Cloud-based | MC-based (on-premises) |
| Data plane | Local at AP or Gateway | Tunnel to MC (centralized default) |
| SD-WAN | Integrated into Gateway | Separate SD-WAN license |
| Licensing | Subscription via Central | Per-feature perpetual licenses |
| RF management | AirMatch (in Central) | On-premises (ARM and, depending on design, AirMatch) |
| Scale | Central manages thousands | Per-MC limits (depends on model) |

## AP Families

AOS-10 supported series and the first AOS-10 release for selected models:

| Series | Models (examples) | Notes |
|---|---|---|
| 300 (300-380) | AP-305, 315, 345, 387 | Earlier generations; check the data sheet for the radio standard |
| 500 (500-580) | AP-505, 515, 535, 555, 575, 585 | 802.11ax generation |
| 600 (600H-670) | AP-605H, 615, 635, 655, 675, 677 | 6 GHz-capable generation; 10.4.0.0 to 10.7.2.0 depending on model |
| 720 / 720H | AP-725; AP-721H/723H/725H | 10.7.2.0; 10.8.1.0 |
| 730 / 750 | AP-734/735, AP-754/755 | 10.7.0.0 (A variants 10.7.2.0) |
| 740 / 760 | AP-745; AP-763/764/765 | 10.8.0.0 |

The 7xx series is the Wi-Fi 7 (802.11be) generation; confirm radios and bands per model in the data sheet.

Gateways supported on AOS-10: 7000, 7200, 9000, 9100 (9106, 9114) and 9200 (9240) series.

### AP Power Requirements
- Check each model's data sheet for the PoE class needed for full function; 6E and Wi-Fi 7 models generally need more than 802.3at
- With insufficient power an AP runs with reduced capability (radios, chains or ports)

## AirMatch

AirMatch is Aruba's cloud-based AI RF optimization engine:
- Runs in Aruba Central; analyzes RF environment across all sites globally
- Computes globally optimal channel and power assignments considering all APs in the network
- Pushes optimized plan to APs once per day during off-peak hours to minimize disruption
- Manages 5 GHz and 6 GHz independently (2.4 GHz uses simpler ARM algorithm)
- More holistic than traditional RRM: optimizes across entire network, not just local neighbors
- AirMatch improvements are continuous via cloud ML model updates

### AirMatch vs Cisco RRM
- RRM: Real-time, event-driven changes (reacts to interference immediately)
- AirMatch: Periodic global optimization (computes ideal state, applies during maintenance window)
- AirMatch avoids RF churn from constant adjustments; RRM can react faster to sudden interference
- Both approaches have trade-offs; AirMatch is considered more stable for large deployments

## ClearPass Integration

ClearPass Policy Manager is central to Aruba enterprise wireless security (6.14.x is the newest release train found as of December 2026):

### Authentication Methods
- **802.1X**: EAP-TLS, PEAP, EAP-TTLS via ClearPass as RADIUS server
- **MAC Authentication Bypass (MAB)**: For IoT/headless devices
- **Guest portal**: Self-registration, sponsor approval, social login, usage policies
- **OnBoard**: Automated BYOD certificate provisioning and enrollment
- **Captive portal**: Browser-based authentication redirect

### Authorization
ClearPass returns RADIUS attributes to Aruba gateway/AP:
- **User role**: Maps to firewall policy on gateway
- **VLAN**: Dynamic VLAN assignment based on user/device identity
- **Bandwidth limit**: Per-user rate limiting
- **ACL**: Named ACL applied at gateway or AP

### Profiling
ClearPass identifies device types automatically:
- DHCP fingerprinting, MAC OUI, HTTP User-Agent, SNMP, Onboarding attributes
- Profiles feed into authorization policy (e.g., "if device is IP camera, assign IoT role")
- Profiling accuracy improves over time with more data sources

### Posture Assessment
- Checks endpoint health (antivirus status, OS patch level, disk encryption)
- Requires the ClearPass OnGuard agent on endpoints
- Non-compliant devices can be quarantined to a remediation VLAN

## Dynamic Segmentation

Dynamic segmentation ensures consistent policy regardless of connection method:
- User connects (wired or wireless)
- ClearPass assigns a role based on identity, device type, and posture
- Role maps to a firewall policy on the Aruba Gateway
- Policy follows the user across wired/wireless, across APs, across sites
- No VLAN-based segmentation needed -- policy is identity-based

### Tunneled Node (Wired Extension)
Extends dynamic segmentation to wired switch ports:
- Wired switch ports configured as "tunneled nodes"
- Traffic from wired clients tunneled (GRE) to Aruba Gateway for policy enforcement
- Same ClearPass-driven role/policy as wireless clients
- Enables consistent ZTNA and firewall policies for wired devices

## Aruba Central APIs

Central has two API generations. New Central uses HPE GreenLake client credentials and per-cluster base URLs:

```
GET  https://<cluster>.api.central.arubanetworks.com/network-monitoring/v1/aps       # AP inventory and status
GET  https://<cluster>.api.central.arubanetworks.com/network-monitoring/v1/clients   # Client details
```

Classic Central uses `apigw` hosts with paths such as `/configuration/v1/devices` and `/rapids/v1/rogue_aps`.

**pycentral**: official Python SDK. v2 (pre-release, `pip install --pre pycentral`) supports New Central, GreenLake Platform and Classic Central; the stable 1.4.3 supports Classic Central only.

## Common Pitfalls

1. **Deploying AP-only without understanding security limitations** -- AP-only mode (no gateway) lacks stateful firewall, DPI, and ZTNA. If security policies require traffic inspection, a gateway is essential.

2. **AOS 8 to AOS 10 migration assumptions** -- AOS 10 is not an upgrade from AOS 8; it is a different architecture. APs must be re-provisioned. Configuration does not migrate 1:1. Plan as a greenfield deployment.

3. **ClearPass version compatibility** -- Ensure ClearPass version supports AOS 10 features (dynamic segmentation roles, enhanced RADIUS attributes). Check compatibility matrix before upgrading either component.

4. **AirMatch overrides** -- Manually pinning channels/power on some APs while AirMatch manages others creates suboptimal RF. Either commit to AirMatch or manage RF manually across the site.

5. **Ignoring gateway capacity** -- Aruba Gateways have throughput limits for firewall/DPI. Size gateways for actual traffic volume, not just AP count. Undersized gateways create bottlenecks.

6. **6 GHz without WPA3** -- 6 GHz SSIDs require WPA3. ClearPass and RADIUS infrastructure must support WPA3 authentication methods (SAE, 802.1X with PMF).

7. **Cloud dependency planning** -- While APs continue forwarding during Central outage, new client authentication, configuration changes, and monitoring stop. Plan for graceful degradation.

8. **Tunneled node switch compatibility** -- Not all Aruba switch models support tunneled node configuration. Verify switch firmware and model support before designing wired segmentation.

## Official Vendor Sources
Cite and fetch only these domains for HPE Aruba Networking wireless (AOS 8/10, gateways, Central); anything else needs owner vetting.
- Vendor: Hewlett Packard Enterprise (HPE Aruba Networking)
- Domains: `arubanetworking.hpe.com`, `github.com/aruba`
- Key pages: https://arubanetworking.hpe.com/techdocs/ArubaDocPortal/content/cons-cp-home.htm, https://arubanetworking.hpe.com/techdocs/AOS_10.x_RN_WebHelp/Content/Home.htm, https://arubanetworking.hpe.com/techdocs/central/latest/content/aos10x/aos10x-overview/supported-devices-aos10.htm

## Post-Quantum Cryptography (PQC)

As of 2026-12, no HPE Aruba Networking PQC support or roadmap was found for AOS 8/10, gateways or Central. Wireless EAP key exchange is decided by ClearPass and the client supplicant. Windows hybrid groups are off by default (see the `windows-client` skill).

- Always prefer WPA3-Enterprise with EAP-TLS and PMF, and retire PEAP-MSCHAPv2. Recorded EAP plus a future quantum break decrypts the captured Wi-Fi session.
- Never describe WPA3-SAE or MPSK as quantum-safe. Use long random per-device keys.
- Always carry AP-to-gateway and gateway-to-VPNC traffic in IPsec, never bare GRE, across untrusted networks. Add a PQ-capable underlay for long-lived secrets (see the `ipsec` skill).
- Always test EAP and RADIUS timers before piloting ML-DSA certificates (~5 KB each). See the `clearpass` skill.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, EAP sizing, verification and interim hardening.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 10.8 | `references/versions/10.8.md` | Newest confirmed release (10.8.1.0): new APs and features |
| 10.7 | `references/versions/10.7.md` | First AOS-10 release for the 730, 750 and 670 series |

## Reference Files

Load these when you need deep knowledge:
- `references/encryption.md` -- Config/Central secret storage, over-the-air, EAP, AP-gateway tunnel and Central transport encryption, PQ status, actions, sources.
- `references/architecture.md` -- AOS 10 architecture, Aruba Central, AP families, AirMatch, ClearPass, dynamic segmentation, gateway deployment. Read for "how does X work" architecture questions.
- `references/best-practices.md` -- SSID design, segmentation strategy, Central management, ClearPass integration patterns, RF tuning, upgrade procedures. Read for design and operations questions.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status, configuration, verification, interim hardening. Read for any PQC, ML-KEM, ML-DSA, harvest-now-decrypt-later or CNSA 2.0 question.

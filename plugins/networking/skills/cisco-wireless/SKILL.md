---
name: cisco-wireless
description: "Expert coverage of Cisco Catalyst 9800 wireless controllers and Catalyst APs across all IOS-XE versions: deployment modes (centralized/FlexConnect/fabric/embedded), RRM, radioactive tracing, WLAN profiles, AP management, and Catalyst Center integration. Use for \"Cisco wireless\", \"C9800\", \"Catalyst 9800\", \"FlexConnect\", \"Catalyst AP\", \"Catalyst 9100\", \"CW917x\", \"CW9800\", \"Cisco Spaces\", \"DNA Spaces\", \"IOS-XE wireless\", \"CAPWAP\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `wireless` skill."
license: MIT
---

# Cisco Wireless

This skill covers Cisco Catalyst 9800 wireless LAN controllers and Catalyst AP families for IOS XE 17.x and 26.x. Areas of expertise include:

- Catalyst 9800 WLC architecture (IOS-XE based, YANG/NETCONF/RESTCONF)
- Deployment modes: centralized (Local Mode), FlexConnect, SD-Access Fabric, Embedded WLC (EWC)
- AP families: Catalyst 9100 (Wi-Fi 6), Catalyst 9160 series (Wi-Fi 6E), Cisco Wireless CW917x (Wi-Fi 7)
- RRM (DCA, TPC, CHD, CleanAir, FRA)
- WLAN profiles, policy profiles, AP join profiles, tags
- Client troubleshooting with radioactive tracing
- Rolling AP upgrades and Nonstop Wireless (NSF)
- Catalyst Center (formerly DNA Center) integration and Cisco Spaces (formerly DNA Spaces)
- ISE integration for 802.1X, guest, BYOD

When a question is version-specific, consult the matching `references/versions/` file. When the version is unknown, provide general guidance and note where behavior differs by release.

## Current Releases (as of December 2026)

- **Newest:** IOS XE 26.2.1. It is generally available but not yet Cisco's recommended release; neither is 26.1.1.
- **Recommended by Cisco** (document revised October 15, 2026):

| Deployment | Recommended release |
|---|---|
| C9800-L/40/80/CL, CW9800L/M/H1/H2 | 17.18.4a with APSP2 |
| Any controller serving CW917x (Wi-Fi 7) APs | 17.18.4a with APSP2 |
| Embedded Wireless Controller on Catalyst switches | 17.18.4 |
| Embedded Wireless Controller on APs | 17.15.5 with APSP5 |

- 17.18.5 is under evaluation. Do not run 17.18.1; use 17.18.3 or later.
- **Lifecycle:** 17.3, 17.6 and 17.9 are past end of software maintenance (move 17.9 to 17.15 or 17.18). 17.14, 17.16 and 17.17 are short-lived with no maintenance releases.
- **AP support dropped:** 26.1 drops C9117; 26.2 drops the 802.11ac Wave 2 APs (1800/2800/3800/4800). Inventory APs before any 26.x upgrade.
- **Security:** Cisco's August 2026 IOS XE hardening builds are 17.9.10, 17.12.8, 17.15.6, 17.18.4a and 26.1.2; read the accompanying remediation document before adopting them, and move 26.1 deployments to 26.1.2 or later. 17.15.5 fixed the CAPWAP DoS CVE-2026-20086.
- **AireOS is at end of life** (3504, 5520, 8540, virtual controller): 8.10 maintenance releases ended May 1, 2023 and security-only fixes ran to January 2025. Treat any AireOS controller as unsupported software and migrate to C9800/CW9800.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for radioactive tracing, show commands, WLC debug workflows
   - **Design / Deployment** -- Load `references/best-practices.md` for RF design, WLAN config, FlexConnect vs centralized, RRM tuning
   - **Architecture** -- Load `references/architecture.md` for 9800 WLC platforms, deployment modes, AP models, Cisco Spaces
   - **Configuration** -- Apply tag/profile model guidance below
   - **Migration** -- Identify source platform (AireOS, Aruba, Mist) and map feature gaps

2. **Identify version** -- Determine which IOS-XE version. If unclear, ask. Version matters for feature availability (Wi-Fi 7 and MLO require 17.15 or later; newer CW917x models need later releases).

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Cisco wireless-specific reasoning, not generic wireless advice.

5. **Recommend** -- Provide actionable guidance with CLI examples, GUI paths, or Catalyst Center workflows.

6. **Verify** -- Suggest validation steps (show commands, radioactive tracing, client connectivity tests).

## C9800 WLC Architecture

The Catalyst 9800 runs IOS-XE, providing full network operating system capabilities alongside wireless controller functions:

### Hardware Models

| Model | Scale | Form Factor | Use Case |
|---|---|---|---|
| C9800-L | 500 APs / 5,000 clients | 1RU small | Branch / small campus |
| C9800-40 | 2,000 APs / 32,000 clients | 1RU | Mid-size campus |
| C9800-80 | 6,000 APs / 64,000 clients | 2RU | Large campus / data center |
| C9800-CL | 6,000 APs | Virtual (ESXi/KVM/AWS/Azure) | Cloud or virtualized environments |
| CW9800L / CW9800M / CW9800H1 / CW9800H2 | See data sheet | Appliance | Current Cisco Wireless controller appliances |
| C9800 Embedded | Varies | Catalyst 9000 switch-embedded | SD-Access fabric only |
| C9800 AP Embedded | ~100 APs (cluster) | Catalyst 9100 AP-embedded | Ultra-small sites |

### IOS-XE Wireless Advantages

Unlike legacy AireOS WLCs, C9800 provides:
- **YANG/NETCONF/RESTCONF**: Model-driven programmability for automation
- **gRPC/gNMI telemetry**: Real-time streaming of wireless metrics
- **Rolling AP upgrades**: Upgrade AP firmware without WLC downtime (staged per AP group)
- **Nonstop Wireless (NSF)**: Clients maintain connectivity during WLC HA failover
- **Full IOS-XE routing**: VRF, OSPF, BGP, QoS, ACLs available on the WLC itself
- **Commit/rollback model**: Configuration commit with automatic rollback timer

## Deployment Modes

### Centralized (Local Mode)
- APs tunnel both management and data traffic to WLC via CAPWAP
- WLC handles all authentication, policy enforcement, RF management
- All client data frames traverse the WLC -- requires adequate WLC capacity and LAN bandwidth
- Best for: campus deployments with low-latency LAN connectivity to WLC

### FlexConnect
- APs maintain CAPWAP control tunnel to WLC but can switch data locally
- Per-WLAN sub-modes:
  - **Local Switching**: Data frames switched at AP into local VLAN -- WLC sees only control traffic
  - **Central Switching**: Data frames tunneled to WLC (legacy behavior)
- **WAN survivability**: AP caches authentication state in standalone mode during WAN outage
- **VLAN mapping**: SSID mapped to local VLAN per AP or per AP group (FlexConnect VLAN override)
- C9800-CL in public cloud: FlexConnect with local switching is the only supported mode
- Best for: branch offices, remote sites, WAN-constrained locations

### SD-Access Fabric
- WLC embedded on Catalyst 9000 switch or standalone C9800 as fabric wireless controller
- APs operate in fabric mode; traffic encapsulated in VXLAN
- Group-based policy (SGT) consistent across wired and wireless
- Requires Catalyst Center (DNA Center) for fabric provisioning and policy management
- Best for: large enterprises requiring micro-segmentation and consistent wired/wireless policy

### Embedded WLC (EWC)
- WLC software embedded directly on a Catalyst 9100 AP
- One AP acts as "primary" WLC; supports up to ~100 APs in a cluster
- Seamless failover to standby EWC
- Best for: ultra-small sites without dedicated WLC hardware

## Tag and Profile Model

C9800 uses a hierarchical tag/profile model (unlike AireOS's flat configuration):

```
Site Tag ────────── Flex Profile (FlexConnect settings)
                  └─ AP Join Profile (AP-level settings)

Policy Tag ─────── WLAN Profile (SSID name, security, QoS)
                  └─ Policy Profile (VLAN, ACL, AAA, idle timeout)

RF Tag ──────────── 2.4 GHz RF Profile
                  └─ 5 GHz RF Profile
                  └─ 6 GHz RF Profile
```

- **WLAN Profile**: Defines SSID name, security mode (WPA2/WPA3), authentication type, QoS policy
- **Policy Profile**: Maps WLAN to VLAN, defines client ACLs, AAA overrides, session timeout, idle timeout
- **AP Join Profile**: Controls AP management (SSH, CDP, NTP), LED state, country code, AP mode
- **Flex Profile**: FlexConnect-specific settings (native VLAN, VLAN mapping, local auth fallback)
- **RF Profile**: Per-band radio settings (channel width, DCA channel list, TPC thresholds, data rates)
- **Tags bind profiles to APs**: Each AP is assigned one Site Tag, one Policy Tag, and one RF Tag

## RRM (Radio Resource Management)

| Function | Description |
|---|---|
| DCA (Dynamic Channel Assignment) | Assigns non-overlapping channels across APs to minimize co-channel interference |
| TPC (Transmit Power Control) | Adjusts AP transmit power for optimal cell overlap (~-65 to -67 dBm at cell edge) |
| CHD (Coverage Hole Detection) | Increases power or alerts when coverage gaps detected via client RSSI reports |
| CleanAir | Classifies non-Wi-Fi interference sources (microwave, Bluetooth, ZigBee) using dedicated silicon |
| FRA (Flexible Radio Assignment) | Dual-radio APs can dedicate both radios to 5 GHz when 2.4 GHz load is low |
| Load-Based CAC | Limits new associations when channel utilization exceeds configured threshold |

### RRM Groups
APs belong to RRM groups; within a group, WLC coordinates RF decisions globally. Custom RRM triggers and thresholds are configurable per group. In multi-WLC deployments, RRM groups can span WLCs for global RF coordination.

## AP Families

| Family | Wi-Fi Standard | Bands | Notes |
|---|---|---|---|
| Catalyst 9100 (C9105 to C9130) | Wi-Fi 6 (802.11ax) | 2.4/5 GHz (some models add 6 GHz) | C9117 is not supported from 26.1 |
| Catalyst 9136, 9162, 9163E, 9164, 9166 | Wi-Fi 6E | 2.4/5/6 GHz | 9163E is outdoor |
| Cisco Wireless CW9172, CW9174, CW9176, CW9178, CW9179F | Wi-Fi 7 (802.11be) | 2.4/5/6 GHz | MLO; check the compatibility matrix for each model's minimum release |
| Cisco Wireless CW9177I/D/E | Wi-Fi 7 | 2.4/5/6 GHz | New in 26.2.1 |

## ISE Integration

Cisco ISE provides the authentication and authorization backend for C9800:
- **802.1X**: EAP-TLS, PEAP, EAP-TTLS with ISE as RADIUS server
- **MAB**: MAC Authentication Bypass for IoT/headless devices
- **Guest**: CWA (Central Web Authentication) with ISE guest portal
- **BYOD**: My Devices portal with certificate provisioning
- **Posture**: Endpoint compliance checking via the Cisco Secure Client agent
- **AAA Override**: ISE returns VLAN, ACL, SGT via RADIUS attributes that override policy profile defaults

## Catalyst Center (DNA Center) Integration

Catalyst Center provides:
- **Provisioning**: Template-based WLC and AP provisioning
- **Assurance**: AI-driven network health monitoring, client 360 view
- **SD-Access**: Fabric wireless controller provisioning and SGT policy
- **Software Image Management (SWIM)**: Centralized AP/WLC image management and compliance
- **AI Network Analytics**: Anomaly detection, guided remediation, baseline comparison

## Cisco Spaces (formerly DNA Spaces)

Cloud-based platform for wireless location analytics:
- Location tracking with floor map visualization and client/asset heatmaps
- Presence analytics (dwell time, repeat visits, footfall)
- IoT device profiling and management
- API for third-party location-based integrations

## Common Pitfalls

1. **Mixing deployment modes in a site tag** -- Keep local-mode and FlexConnect APs in separate site tags; the site tag decides which mode applies.

2. **FlexConnect VLAN mismatch** -- Ensure the local VLAN on the FlexConnect AP matches the switch trunk configuration. Misconfigured VLANs cause silent client failures.

3. **Forgetting RF Tag assignment** -- Default RF tag uses default RF profiles. Custom RF profiles have no effect until bound via a custom RF Tag and assigned to APs.

4. **AireOS migration confusion** -- C9800's tag/profile model is fundamentally different from AireOS's flat model. Do not try to replicate AireOS config 1:1; redesign using tags.

5. **Rolling upgrade without stagger** -- Configure AP upgrade groups to stagger updates (N+1 pattern). Upgrading all APs simultaneously causes a complete wireless outage during AP reboot.

6. **CleanAir without action** -- Enabling CleanAir detection without configuring interference mitigation actions wastes the data. Configure CleanAir persistent device avoidance.

7. **Over-tuning RRM** -- RRM defaults are optimized for most environments. Excessive manual overrides (static channels, fixed power) often create worse RF than letting RRM adapt dynamically.

8. **Ignoring 6 GHz AFC** -- For standard power 6 GHz operation, AFC (Automated Frequency Coordination) must be configured. Without AFC, APs operate in low-power indoor mode with reduced coverage.

## Official Vendor Sources
Cite and fetch only these domains for Cisco Catalyst 9800 wireless; anything else needs owner vetting.
- Vendor: Cisco
- Domains: `cisco.com`, `blogs.cisco.com`
- Key pages: https://www.cisco.com/c/en/us/support/docs/wireless/catalyst-9800-series-wireless-controllers/214749-tac-recommended-ios-xe-builds-for-wirele.html, https://www.cisco.com/c/en/us/td/docs/wireless/controller/9800/26-2/release-notes/rn-26-2-x-9800.html, https://www.cisco.com/c/en/us/td/docs/wireless/compatibility/matrix/compatibility-matrix.html, https://www.cisco.com/c/en/us/td/docs/wireless/controller/9800/17-18/config-guide/b_wl_17_18_cg/m_wi-fi-7_operations.html, https://www.cisco.com/c/en/us/products/collateral/wireless/8500-series-wireless-controllers/wireless-software-8-10-pb.html, https://www.cisco.com/c/en/us/td/docs/wireless/controller/9800/17-18/config-guide/b_wl_17_18_cg/m-fips.html, https://www.cisco.com/c/en/us/products/collateral/wireless/catalyst-9800-series-wireless-controllers/guide-c07-743627.html, https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf

## Post-Quantum Cryptography (PQC)

As of 2026-12, 17.x releases have no PQC features. IOS XE 26.2.1 moves the controller web server to TLS 1.3, which enables PQC algorithms such as ML-KEM. Cisco's Quantum-Safe roadmap lists further wireless IOS XE transport items by June 2027 and over-the-air PQC via "security profiles 16 and 18" in early January 2027; release and command details for those are unverified.

- Always prefer WPA3-Enterprise with EAP-TLS. The (EC)DHE inside EAP decides whether recorded Wi-Fi traffic can be decrypted later, and that is negotiated between the RADIUS server and the supplicant, not the WLC (see the `cisco-ise` skill).
- Never describe WPA3-SAE as quantum-safe. Its elliptic-curve PAKE lets a future quantum attacker run offline guessing against recordings, so use long random passphrases.
- Always protect CAPWAP over untrusted transport (data DTLS or a PQ-capable IPsec underlay), and use RadSec/DTLS RADIUS with Message-Authenticator.
- Plan for ML-DSA EAP certificates (~5 KB each) by testing EAP and RADIUS timers before you pilot them.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, roadmap detail, EAP sizing, verification and interim hardening.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 26.2 (and 26.1) | `references/versions/26.2.md` | Newest release, CW9177, PQC web server, dropped APs |
| 17.18 | `references/versions/17.18.md` | Recommended train for most controllers and Wi-Fi 7 |
| 17.15 | `references/versions/17.15.md` | First Wi-Fi 7 / MLO release; recommended for EWC on APs |

## Reference Files

Load these when you need deep knowledge:
- `references/architecture.md` -- 9800 WLC platform details, deployment modes, AP models, Cisco Spaces, CAPWAP internals. Read for "how does X work" architecture questions.
- `references/diagnostics.md` -- Radioactive tracing, show wireless commands, client troubleshooting, AP join debugging, WLC health monitoring. Read when troubleshooting.
- `references/best-practices.md` -- RF design, WLAN configuration, FlexConnect vs centralized selection, security, RRM tuning, upgrade procedures. Read for design and operations questions.
- `references/encryption.md` -- Config-secret encryption, CAPWAP DTLS, WebUI/RadSec TLS, FIPS/CC notes, PQ status, actions, sources. Read for any encryption or TLS question.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status, configuration, verification, interim hardening. Read for any PQC, ML-KEM, ML-DSA, harvest-now-decrypt-later or CNSA 2.0 question.

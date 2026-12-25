---
name: wireless
description: "Cross-platform comparison and architecture guidance for all enterprise wireless technologies: Wi-Fi standards (6/6E/7), RF design, deployment architecture, site surveys, roaming, and platform selection. Use for \"wireless comparison\", \"Wi-Fi architecture\", \"Wi-Fi 6\", \"Wi-Fi 6E\", \"Wi-Fi 7\", \"WLAN design\", \"wireless migration\", \"site survey\", \"RF design\", \"wireless platform selection\". Do NOT use for cisco-wireless-, aruba-wireless-, or juniper-mist-specific configuration -- use that technology's own skill."
license: MIT
---

# Wireless / WLAN

This skill covers all enterprise wireless LAN technologies, providing cross-platform expertise in Wi-Fi standards (802.11ax/be), RF design, deployment architecture, site survey methodology, roaming, security, and platform selection. Sibling technology skills provide deep implementation details.

## When to Use This Skill vs. a Technology Skill

**Use this skill when the question is cross-platform or architectural:**
- "Which wireless platform should I deploy for our campus?"
- "Compare Cisco 9800 vs Aruba Central vs Juniper Mist"
- "How do I design a wireless deployment for a 5-floor office?"
- "What Wi-Fi 7 features matter for my upgrade plan?"
- "Explain BSS coloring and OFDMA"
- "Plan a wireless migration from controller-based to cloud-managed"

**Route to a technology skill when the question is platform-specific:**
- "Configure FlexConnect on C9800" --> the `cisco-wireless` skill
- "Aruba AirMatch tuning for 6 GHz" --> the `aruba-wireless` skill
- "Mist SLE threshold adjustment" --> the `juniper-mist` skill
- "IOS-XE 17.18 Wi-Fi 7 MLO config" --> the `cisco-wireless` skill's `references/versions/17.18.md`

## How to Approach Tasks

1. **Classify** the request:
   - **Platform selection** -- Load `references/concepts.md` for Wi-Fi fundamentals, then compare platforms below
   - **RF design / site survey** -- Apply RF planning principles and band/channel guidance
   - **Migration** -- Identify source and target platforms, map feature gaps, assess AP reuse
   - **Troubleshooting** -- Identify the platform, consult the technology skill
   - **Standards / theory** -- Use `references/concepts.md` for 802.11ax/be, OFDMA, BSS coloring, roaming

2. **Gather context** -- Environment type (campus, branch, warehouse, outdoor), density expectations, device mix (IoT, laptops, phones), existing infrastructure, management model preference (on-prem vs cloud), security requirements (WPA3, 802.1X, NAC)

3. **Analyze** -- Apply wireless-specific reasoning. Consider RF environment, channel planning, client compatibility, roaming requirements, and deployment scale.

4. **Recommend** -- Provide platform-specific guidance with trade-offs. Wireless decisions are highly environment-dependent.

5. **Qualify** -- State assumptions about density, building materials, client capabilities, and regulatory domain.

## Wi-Fi Standards Overview

| Standard | Marketing Name | Bands | Max PHY Rate | Key Features |
|---|---|---|---|---|
| 802.11ac Wave 2 | Wi-Fi 5 | 5 GHz | 3.5 Gbps | MU-MIMO (DL only), 160 MHz channels |
| 802.11ax | Wi-Fi 6 | 2.4/5 GHz | 9.6 Gbps | OFDMA, UL MU-MIMO, BSS Coloring, TWT, 1024-QAM |
| 802.11ax | Wi-Fi 6E | 2.4/5/6 GHz | 9.6 Gbps | Same as Wi-Fi 6, extended to 6 GHz (1.2 GHz new spectrum) |
| 802.11be-2024 (published July 2025) | Wi-Fi 7 | 2.4/5/6 GHz | 46 Gbps (theoretical) | MLO, 320 MHz channels, 4096-QAM, preamble puncturing |
| 802.11bn (draft) | Wi-Fi 8 | -- | -- | Ultra High Reliability; still in draft, approval projected for 2028 |

**Key insight:** Wi-Fi 6E and Wi-Fi 7 require 6 GHz capable clients. As of 2026, client adoption of 6 GHz is growing but not universal. Design for dual-band (5 + 6 GHz) operation; do not abandon 5 GHz yet.

**Security escalation:** 6 GHz requires WPA3 or OWE with PMF -- no WPA2. Wi-Fi 7 operation has the same requirement. Plan WPA3 migration before deploying 6E/7 SSIDs.

## Platform Comparison

### Current Releases (as of December 2026)

| Platform | Newest | Recommended and notes |
|---|---|---|
| Cisco Catalyst 9800 | IOS XE 26.2.1 | 17.18.4a with APSP2 for most controllers and CW917x APs |
| HPE Aruba AOS 10 | 10.8.1.0 (May 2026) | Check HPE release notes and lifecycle notices |
| HPE Mist Networking | SaaS | No customer-selected cloud version |

### Cisco Catalyst 9800 + Catalyst APs

**Strengths:**
- IOS-XE based WLC with full YANG/NETCONF/RESTCONF programmability
- Multiple deployment modes: centralized, FlexConnect, SD-Access fabric, embedded WLC
- Mature RRM with DCA, TPC, CHD, CleanAir, and Flexible Radio Assignment
- Radioactive tracing for deep per-client troubleshooting without broad debug impact
- Deep Cisco ecosystem integration (Catalyst Center, Cisco Spaces, ISE, SD-Access)
- Rolling AP upgrades (upgrade APs without WLC downtime)
- Wi-Fi 7 with the CW9172 to CW9179F APs (IOS XE 17.15+; minimum release differs by model)

**Considerations:**
- Requires WLC hardware or VM (not fully cloud-native management plane)
- Catalyst Center (DNA Center) needed for fabric/SD-Access, adds complexity and cost
- Licensing model: DNA Essentials vs Advantage subscription per AP
- FlexConnect vs centralized mode decisions add architectural complexity

**Best for:** Organizations in the Cisco ecosystem needing on-premises control, SD-Access fabric integration, or large campus deployments with advanced RF management.

### HPE Aruba Networking (AOS 10 + Central)

**Strengths:**
- Cloud-first architecture: Aruba Central manages APs with no on-premises controller required (an on-premises edition of Central also exists)
- AirMatch provides AI-driven global RF optimization computed in the cloud
- ClearPass NAC integration for authentication, profiling, posture, BYOD onboarding
- Dynamic segmentation enforces consistent policy across wired and wireless
- Gateway model integrates SD-WAN, ZTNA, and stateful firewall on-premises
- Wi-Fi 7 with the 7xx AP series (720/720H, 730, 740, 750, 760)
- Micro-branch deployment: AP with embedded gateway functions for small sites

**Considerations:**
- Dependency on Central for the management plane (APs continue forwarding during an outage)
- AOS 10 is a departure from AOS 8 on-prem controller model; migration requires planning
- ClearPass is a separate product with its own licensing and operational overhead
- Gateway required for full security feature set (firewall, SD-WAN, ZTNA)

**Best for:** Organizations wanting cloud-managed wireless with strong NAC (ClearPass), dynamic segmentation, and converged SD-WAN/security at the edge.

### HPE Mist Networking (formerly branded Juniper Mist)

**Strengths:**
- AI-native architecture: Mist AI provides proactive anomaly detection and root-cause analysis
- Marvis AI assistant for natural-language troubleshooting
- Marvis Minis synthetic tests check connectivity before users are affected (Marvis VNA subscription)
- Service Level Expectations (SLEs) provide measurable wireless KPIs with root-cause classifiers
- Unified wired (EX switch) + wireless + WAN (SSR, SRX) management in a single cloud dashboard
- Wi-Fi 7 APs: AP17, AP27, AP36, AP37, AP47, AP66, AP-723H
- BLE-integrated APs for asset tracking, wayfinding, and proximity services (vBLE patented)
- Zero-touch provisioning for APs and switches

**Considerations:**
- Cloud-dependent management (Mist Edge provides on-premises data path and RADIUS proxy only)
- Mist Edge needed for tunnel termination and anchored guest isolation

**Best for:** Organizations prioritizing AI-driven operations (AIOps), proactive monitoring, unified wired/wireless/WAN management, and indoor location services.

## Deployment Architecture Patterns

### Controller-Based (Centralized)
- APs tunnel all traffic to WLC via CAPWAP/GRE
- WLC handles authentication, policy enforcement, RF management centrally
- Best for: campus deployments with reliable, low-latency LAN
- Example: Cisco 9800 Local Mode, Aruba AOS 8 with Mobility Controller (legacy)

### Cloud-Managed
- Management plane in cloud; APs forward data locally
- Cloud handles provisioning, monitoring, firmware, RF optimization
- Best for: distributed sites, MSPs, organizations wanting OpEx model
- Example: Aruba Central AOS 10, HPE Mist, Cisco Meraki

### Hybrid (FlexConnect / Local Switching)
- Control tunnel to controller; data switched locally at AP
- AP caches auth state for WAN outage survivability
- Best for: branch offices with WAN constraints
- Example: Cisco FlexConnect, Aruba AP-only mode

### Fabric / SD-Access
- Wireless integrated into network fabric (VXLAN encapsulation)
- Consistent group-based policy (SGT) across wired and wireless
- Best for: large enterprises needing micro-segmentation and policy consistency
- Example: Cisco SD-Access with C9800 Embedded WLC

## Site Survey Methodology

### Pre-Deployment Survey Types

| Type | Purpose | Tools |
|---|---|---|
| Predictive | Model RF coverage using floor plans and material attenuation | Ekahau, Hamina, iBwave |
| Passive | Walk the facility measuring existing RF environment (noise, interference, neighboring APs) | Ekahau Sidekick, Wi-Fi scanner |
| Active | Connect to the network and measure throughput, roaming, DHCP, latency | Ekahau, iPerf |

### Survey Best Practices
1. Define coverage requirements first: target RSSI (typically -67 dBm for voice/video, -72 dBm for data), SNR > 25 dB
2. Measure during realistic conditions (occupancy, interference sources active)
3. Account for building materials: drywall ~3 dB loss, concrete ~12-15 dB, glass ~2-4 dB, metal ~20+ dB
4. Plan AP density for capacity, not just coverage -- high-density environments need more APs at lower power
5. Validate roaming paths between APs -- handoff zones should have -67 dB overlap
6. Document DFS channel availability (radar events may remove channels in certain locations)
7. For 6 GHz: standard power (SP) APs with AFC provide higher transmit power than low power indoor (LPI) APs

## Channel Planning Quick Reference

| Band | Usable Channels | Width | Notes |
|---|---|---|---|
| 2.4 GHz | 1, 6, 11 (Americas) | 20 MHz only | Only 3 non-overlapping; avoid 40 MHz in enterprise |
| 5 GHz (UNII-1) | 36, 40, 44, 48 | 20/40/80 MHz | No DFS; preferred for reliability |
| 5 GHz (UNII-2/2e) | 52-64, 100-144 | 20/40/80 MHz | DFS required; radar events cause channel changes |
| 5 GHz (UNII-3) | 149-165 | 20/40/80 MHz | No DFS; good outdoor channels |
| 6 GHz | 1-233 (up to 59 channels at 20 MHz) | 20/40/80/160/320 MHz | No DFS; AFC for standard power; WPA3 or OWE required |

## Common Pitfalls

1. **Designing for coverage instead of capacity** -- Modern wireless design is density-driven. More low-power APs outperform fewer high-power APs in dense environments.

2. **Using 40 MHz channels on 2.4 GHz** -- Only 3 non-overlapping 20 MHz channels exist. 40 MHz channels cause massive co-channel interference. Never use 40 MHz on 2.4 GHz in enterprise.

3. **Ignoring client capabilities** -- The AP advertises Wi-Fi 6E/7, but if clients only support Wi-Fi 5/6, those features provide no benefit. Survey your client device fleet before designing.

4. **Deploying 6 GHz without WPA3 readiness** -- 6 GHz requires WPA3 (or OWE for open access). If your RADIUS/NAC infrastructure does not support WPA3 (SAE for Personal; 802.1X with PMF, optionally 192-bit mode, for Enterprise), 6 GHz SSIDs will not function.

5. **Over-relying on RRM/AirMatch without baseline** -- Automated RF management works best with a proper initial design. Poor AP placement cannot be fixed by software alone.

6. **Forgetting DFS impact on 5 GHz** -- In locations near airports, weather radar, or military installations, DFS channels may be frequently vacated. Design with sufficient non-DFS channels as fallback.

7. **Single-band SSID design** -- Create band-specific SSIDs or use band steering carefully. Do not force all clients to a single band unless you understand the client population.

8. **Skipping roaming validation** -- Fast roaming (802.11r/k/v) must be tested with actual client devices. Some legacy clients do not support 802.11r and will disconnect.

## Technology Routing

| Request Pattern | Route To |
|---|---|
| Cisco 9800, C9800, FlexConnect, Catalyst AP, Cisco Spaces, IOS-XE wireless | the `cisco-wireless` skill (`references/versions/`: `26.2.md`, `17.18.md`, `17.15.md`) |
| Aruba, AOS 10, Aruba Central, ClearPass, AirMatch, dynamic segmentation | the `aruba-wireless` skill (`references/versions/`: `10.8.md`, `10.7.md`) |
| HPE Mist / Juniper Mist, Marvis, Mist AI, SLE, Mist Edge, vBLE, Wired Assurance | the `juniper-mist` skill |
| Meraki MR access points | the `meraki` skill |

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, no IEEE 802.11 post-quantum AKM is standardised [UNVERIFIED]. Cisco's roadmap promises over-the-air PQC options from early 2027 (`cisco-wireless`). No Aruba or Mist PQC roadmap was found (`aruba-wireless`, `juniper-mist`).

- Prioritise 802.1X/EAP-TLS. A recorded EAP exchange plus 4-way handshake lets a future quantum attacker derive the PMK and decrypt the captured session. The EAP key exchange is negotiated between the RADIUS server and the supplicant (Windows hybrid groups are off by default), not the AP.
- Never call WPA3-SAE quantum-safe. It is an elliptic-curve PAKE, and recordings become offline-guessable once discrete logs fall. WPA2/WPA3 data ciphers (CCMP/GCMP-256) are symmetric and only need 256-bit keys for margin.
- Plan for ML-DSA EAP certificates of about 5 KB each, which bring many more EAP fragments and RADIUS round trips. Use RadSec, and carry AP tunnels in IPsec rather than GRE across untrusted links.

See the `cisco-ise`/`clearpass` skills for RADIUS-side PQC and the security plugin's `pki` skill for standards.

## Reference Files

- `references/concepts.md` -- Wireless fundamentals: 802.11 standards (ax/be), channel planning, MIMO/MU-MIMO/OFDMA, BSS coloring, roaming protocols (802.11r/k/v, OKC), WPA3 security (SAE, OWE, 192-bit), site survey methodology. Read for "how does X work" or cross-platform theory questions.

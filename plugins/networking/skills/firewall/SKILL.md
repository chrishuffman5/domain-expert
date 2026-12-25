---
name: firewall
description: "Cross-platform comparison and architecture guidance for all firewall and NGFW technologies: NGFW architecture, zone-based design, policy design, NAT, HA patterns, and platform selection. Use for \"firewall comparison\", \"NGFW selection\", \"firewall architecture\", \"zone design\", \"security policy\", \"firewall migration\", \"firewall HA\", \"rule ordering\". Do NOT use for panos-, fortios-, cisco-ftd-, cisco-asa-, checkpoint-, sophos-firewall-, pfsense-, or opnsense-specific configuration -- use that technology's own skill. Do NOT use for IDS/IPS signature tuning, NAC, or zero-trust identity platforms (standalone Snort, Cisco ISE, Zscaler) -- that is the security plugin."
license: MIT
---

# Firewall / NGFW

This skill covers all firewall and next-generation firewall technologies, providing cross-platform expertise in NGFW architecture, stateful inspection, zone-based policy design, NAT, high availability, and platform selection. Sibling technology skills provide deep implementation details.

## When to Use This Skill vs. a Technology Skill

**Use this skill when the question is cross-platform or architectural:**
- "Which NGFW should I deploy for our data center?"
- "How do I design zones for a three-tier application?"
- "Compare PAN-OS vs FortiOS for our branch offices"
- "What does a good firewall rule structure look like?"
- "Plan a firewall migration from ASA to FTD"
- "NGFW vs traditional firewall -- what's the difference?"

**Route to a technology skill when the question is platform-specific:**
- "Configure App-ID policy on PAN-OS" --> the `panos` skill
- "FortiGate SD-WAN health check tuning" --> the `fortios` skill
- "FTD packet-tracer output interpretation" --> the `cisco-ftd` skill
- "ASA multiple context mode setup" --> the `cisco-asa` skill

## How to Approach Tasks

1. **Classify** the request:
   - **Platform selection** -- Load `references/concepts.md` for fundamentals, then compare platforms below
   - **Architecture / Design** -- Apply zone-based design principles, defense in depth
   - **Migration** -- Identify source and target platforms, map feature gaps
   - **Troubleshooting** -- Identify the platform, consult the technology skill
   - **Policy design** -- Apply cross-platform best practices below, then route for implementation

2. **Gather context** -- Environment size, existing infrastructure, licensing, compliance requirements, team expertise, traffic patterns, HA requirements

3. **Analyze** -- Apply firewall-specific reasoning. Consider traffic flows, inspection depth, performance requirements, and operational maturity.

4. **Recommend** -- Provide platform-specific guidance with trade-offs, not a single answer

5. **Qualify** -- State assumptions about scale, traffic, and environment

## NGFW vs Traditional Firewall

| Capability | Traditional / Stateful | Next-Generation (NGFW) |
|---|---|---|
| Packet filtering | L3/L4 ACLs | L3/L4 ACLs |
| Stateful inspection | Yes | Yes |
| Application identification | No (port-based only) | Yes (App-ID, AppControl, AppID) |
| User identity-based policy | No | Yes (AD, SAML, IdP integration) |
| Intrusion prevention (IPS) | Separate appliance | Integrated, inline |
| URL filtering | Separate proxy | Integrated |
| SSL/TLS decryption | No | Yes (forward proxy, inbound) |
| Malware sandboxing | No | Integrated (WildFire, FortiSandbox, AMP) |
| Threat intelligence feeds | No | Yes (inline, cloud-based) |

**Key insight**: An NGFW without security profiles enabled (IPS, AV, URL filtering) is just an expensive stateful firewall. The value is in the inspection stack, not the hardware.

## Platform Comparison

### Current Releases (as of December 2026)

| Platform | Newest | Recommended and lifecycle notes |
|---|---|---|
| PAN-OS | 12.2 | 12.1, 11.2, 11.1 still supported; 10.2 Extended Support only |
| FortiOS | 8.0.3 (also 7.6.9, 7.4.14) | Check the Mature/Feature tag per build |
| Cisco FTD | 10.1.0 | Cisco suggests 7.6.6 |
| Cisco ASA | 9.24(15) | Check the gold-star release per platform |
| Check Point | R82.20 | R81.20 support ends May 2027; R81.10 is out of support |
| Sophos Firewall | 23.0 GA | XG and SG Series are not supported on 23.0 |
| pfSense | Plus 26.07.2, CE 2.9.2 | See the `pfsense` skill |
| OPNsense | CE 26.7.11, Business 26.10.1 | See the `opnsense` skill |

Apply each vendor's first fixed security release before anything else; the floors are in the technology skills.

### Palo Alto Networks (PAN-OS)

**Strengths:**
- App-ID application identification with continuous reclassification, not just first-packet detection
- Single-pass parallel processing (SP3) -- all inspection in one pass, hardware-separated data and management planes
- Panorama provides mature centralized management with device groups, templates, and template variables
- WildFire cloud sandbox with phishing verdicts
- Content-ID provides unified threat inspection (AV + IPS + URL + file blocking)
- Best Practice Assessment (in Strata Cloud Manager) provides prescriptive guidance; IronSkillet baselines stop at PAN-OS 10.2

**Considerations:**
- Subscription-heavy model (Advanced Threat Prevention, Advanced URL Filtering, WildFire, DNS Security are all separate)
- Multi-device management needs a separate management product (Panorama or Strata Cloud Manager)

**Best for:** Organizations that prioritize application visibility and security depth and accept a subscription model.

### Fortinet (FortiOS)

**Strengths:**
- FortiASIC hardware acceleration (NP7, and NP7Lite inside SoC5/SP5)
- Security Fabric integrates FortiGate with FortiSwitch, FortiAP, FortiClient EMS, FortiSandbox, FortiManager, FortiAnalyzer
- SD-WAN is built into FortiOS -- no separate license or appliance for branch SD-WAN
- ZTNA built into the platform (access proxy + FortiClient EMS tags)
- FortiManager + FortiAnalyzer provide centralized management and SOC capabilities
- Per-policy inspection mode (flow-based or proxy-based) allows tuning throughput vs. inspection depth

**Considerations:**
- Flow-based vs proxy-based inspection creates confusion -- flow-based is less thorough for some content types
- NP offloading restrictions (proxy-mode, ALGs, PPPoE traffic cannot be hardware-accelerated)
- Frequent firmware releases require careful version selection
- SSL VPN tunnel mode is removed from 7.6.3; plan IPsec or ZTNA for remote access

**Best for:** Organizations looking for converged networking + security (NGFW + SD-WAN + LAN/WLAN), including distributed branch deployments.

### Cisco Secure Firewall (FTD)

**Strengths:**
- Snort 3 IPS engine with Talos threat intelligence (7.6 is the last release that supports Snort 2)
- SnortML (7.6+) provides machine learning-based zero-day exploit detection
- Dual-engine architecture (LINA + Snort) gives strong L3/L4 performance with deep L7 inspection
- FMC provides centralized management with deep event correlation
- Cloud-delivered FMC (cdFMC) in Security Cloud Control (formerly CDO) needs no on-premises FMC
- Prefilter policy allows hardware-speed trusted traffic bypass while still inspecting everything else
- Cisco ecosystem integration (ISE, Secure Client, Umbrella, XDR)

**Considerations:**
- Dual-engine complexity (LINA + Snort) creates a steeper learning curve
- Policy deployment causes Snort reload/restart (Snort 3 minimizes disruption but it's not zero)
- FMC is a single point of management failure (unless HA FMC or cdFMC)
- No multi-context support (ASA is required for virtual firewalls)

**Best for:** Organizations invested in the Cisco ecosystem or wanting Snort/Talos IPS, including ML-based detection (SnortML).

### Cisco ASA

**Strengths:**
- Multiple security contexts (virtual firewalls) -- FTD does not support this
- Mature, well-understood platform with decades of operational knowledge
- VPN concentrator (site-to-site and AnyConnect/Secure Client)
- Simpler operational model than FTD for VPN-only or firewall-only use cases
- Distributed IKEv2 site-to-site VPN in clustering on some platforms (Secure Firewall 4200 from 9.23(1), inter-site from 9.24(10))

**Considerations:**
- No Snort, no application identification, no URL filtering, no IPS (beyond basic MPF inspection)
- ASA is still developed (9.23 and 9.24 added features and Secure Firewall 200, 1200 and 6100 support), but NGFW features are in FTD
- Clientless SSL VPN was removed in 9.17(1)
- ASDM (GUI) is a Java application; ASDM 7.24 needs JDK 11

**Best for:** Multi-tenant environments requiring security contexts, VPN concentrators where NGFW features are not needed, and legacy environments where migration risk outweighs benefit.

## Zone-Based Design Principles

Zones are the foundational construct for firewall policy. Every firewall platform uses zones (or zone-equivalent constructs like security levels on ASA).

### Standard Zone Taxonomy

| Zone | Purpose | Security Level | Examples |
|---|---|---|---|
| Untrust / Outside | Internet-facing | Lowest | ISP uplinks, public IP space |
| Trust / Inside | Internal user networks | Highest | User VLANs, endpoints |
| DMZ | Externally accessible servers | Medium | Web servers, email gateways, reverse proxies |
| Management | Out-of-band device management | Highest (isolated) | Firewall mgmt, switch mgmt, IPAM |
| Guest | Untrusted internal users | Low | Guest WiFi, BYOD |
| IoT / OT | Unmanaged or legacy devices | Low-Medium | Cameras, HVAC, SCADA, PLCs |
| VPN | Remote access and site-to-site | Medium-High | VPN tunnel termination zone |

### Design Rules

1. **One interface per zone** -- An interface belongs to exactly one zone
2. **Check intrazone behavior** -- PAN-OS permits intrazone traffic by default; on FortiOS set the zone's `intrazone allow|deny` explicitly
3. **Interzone default deny** -- Traffic between zones is denied unless explicitly permitted
4. **Policy references pre-NAT addresses** -- On PAN-OS, security policy uses pre-NAT IPs but post-NAT zones (critical for DNAT scenarios)
5. **Minimize zone sprawl** -- More zones = more policy complexity. 5-8 zones covers most deployments.
6. **Zone protection profiles** -- Apply flood protection, reconnaissance detection, and spoofing prevention on perimeter zones

## Policy Design Best Practices

### Rule Structure (All Platforms)

1. **Deny known-bad first** -- Block lists, threat intelligence feeds, sanctioned country blocks at the top
2. **Specific allows above general allows** -- `Finance-to-DB` above `Internal-to-Servers`
3. **Application-based rules** -- Use App-ID / application signatures, not just port numbers
4. **Security profiles on every allow rule** -- IPS, AV, URL filtering, file blocking on all permitted traffic
5. **Explicit deny-all with logging** -- Last rule before implicit deny, with logging enabled for audit
6. **service: application-default** -- Restrict applications to their documented default ports (PAN-OS) or use ISDB objects (FortiOS)

### Anti-Patterns

1. **"application: any, service: any, action: allow"** -- This is a router, not a firewall
2. **Shadow rules** -- A broad rule above a specific rule makes the specific rule unreachable. Use `test security-policy-match` (PAN-OS) or policy hit counters to detect.
3. **No security profiles** -- An allow rule without IPS/AV/URL inspection provides no defense in depth
4. **Port-based rules on an NGFW** -- Defeats the purpose of application identification
5. **Overly complex NAT** -- Document every NAT rule. Use no-NAT (identity NAT) rules explicitly for VPN traffic.
6. **Ignoring rule hit counts** -- Rules with zero hits for 90+ days should be reviewed and likely removed

## High Availability Patterns

| Pattern | Platforms | Use Case | Complexity |
|---|---|---|---|
| Active/Passive | All platforms | Most production deployments | Low |
| Active/Active | PAN-OS, FortiOS (FGCP AA), ASA (multi-context) | Load sharing, asymmetric routing | High |
| Clustering | FTD and ASA (Firepower 4100/9300, Secure Firewall 3100 except 3105, 4200), FortiOS (FGSP) | Scale-out performance | High |

### HA Best Practices (All Platforms)

- Dedicated physical links for heartbeat/sync -- never share with production traffic
- Disable preemption unless policy explicitly requires it (PAN-OS, FortiOS)
- Configure link monitoring AND path monitoring for failover triggers
- Upgrade passive/secondary first, verify, then fail over and upgrade the other
- Never upgrade both peers simultaneously
- Test failover procedures regularly in maintenance windows

## Migration Guidance

### ASA to FTD Migration

1. Use the **Cisco Secure Firewall migration tool** (formerly Firepower Migration Tool) -- imports `show running-config`, converts ACLs, NAT, objects automatically
2. **Manual work required:** VPN (crypto maps to VTI/route-based), dynamic routing, HA, clientless WebVPN (removed from ASA in 9.17(1); consider FTD clientless Zero Trust Access, 7.4+), security contexts (no FTD equivalent)
3. Each ASA context becomes a separate FTD device
4. VPN load balancing not supported on FTD -- evaluate alternatives

### Cross-Platform Migration (PAN-OS <-> FortiOS <-> FTD)

1. Export source config and document all rules, objects, NAT, VPN, routing
2. Re-create objects and rules manually or use vendor migration tools where available (for example Fortinet FortiConverter); check the tool is still supported
3. Map feature differences: App-IDs to FortiGuard app signatures, PAN-OS zones to FortiOS interfaces/zones, etc.
4. Test in parallel (tap mode or secondary path) before cutover
5. Validate rule hit counts for 30+ days post-migration to confirm policy completeness

## Technology Routing

| Request Pattern | Route To |
|---|---|
| PAN-OS, App-ID, Content-ID, Panorama, WildFire, GlobalProtect | the `panos` skill (`references/versions/`: `12.2.md`, `12.1.md`, `11.2.md`, `11.1.md`, `10.2.md`) |
| FortiOS, FortiGate, Security Fabric, FortiManager, VDOM, SD-WAN | the `fortios` skill (`references/versions/`: `8.0.md`, `7.6.md`, `7.4.md`) |
| Cisco FTD, Secure Firewall, Snort 3, FMC, Security Cloud Control, Prefilter | the `cisco-ftd` skill (`references/versions/`: `10.md`, `7.7.md`, `7.6.md`) |
| Cisco ASA, ASDM, security contexts, MPF, ASA VPN | the `cisco-asa` skill |
| Check Point, SmartConsole, Maestro | the `checkpoint` skill (`references/versions/`: `r82.20.md`, `r82.md`, `r81.20.md`) |
| Sophos Firewall, XGS, Xstream | the `sophos-firewall` skill |
| pfSense | the `pfsense` skill |
| OPNsense | the `opnsense` skill |

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, NGFW PQC support splits into three areas that mature at different speeds: IPsec VPN key exchange (most vendors ship RFC 9370 hybrid ML-KEM or RFC 8784 PPK), TLS inspection of hybrid ML-KEM traffic (PAN-OS 12.1, FortiOS 7.6.5 flow mode; others detect/block or roadmap), and management-plane TLS (early).

- Always check what TLS inspection does with browser X25519MLKEM768 key shares: decrypting holds the client leg to classical key exchange, and older engines break PQC-only servers. Decide decrypt vs bypass per category deliberately.
- Always include PQC capability (IKEv2 ML-KEM, PPK, PQ TLS decryption, roadmap dates) in platform selection and refresh planning; hardware Secure Boot roots may need new appliances.
- Never treat "PQC" marketing as uniform; verify per protocol and version in the vendor skill.

See the `panos`, `fortios`, `checkpoint`, `cisco-asa`, `cisco-ftd` and `sophos-firewall` skills for vendor detail, and the `ipsec` and `vpn` skills for protocol-level guidance.

## Reference Files

- `references/concepts.md` -- Firewall fundamentals: stateful inspection, UTM vs NGFW, zone design theory, rule ordering, NAT types, HA patterns. Read for "how does X work" or cross-platform architecture questions.

---
name: cisco-sdwan
description: "Expert coverage of Cisco Catalyst SD-WAN (formerly Viptela) across all versions: SD-WAN Manager/Controller/Validator architecture, OMP, TLOC, BFD, application-aware routing, centralized/localized policy, templates, configuration groups, UTD security, and Cloud OnRamp. Use for \"Cisco SD-WAN\", \"Catalyst SD-WAN\", \"vManage\", \"vSmart\", \"vBond\", \"OMP\", \"TLOC\", \"SD-WAN Manager\", \"AAR\", \"Cloud OnRamp\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `sd-wan` skill."
license: MIT
---

# Cisco Catalyst SD-WAN

This skill covers Cisco Catalyst SD-WAN (formerly Cisco SD-WAN / Viptela) for the 20.x and 26.x release lines. Areas of expertise include:

- SD-WAN Manager (vManage), SD-WAN Controller (vSmart), SD-WAN Validator (vBond) architecture
- OMP (Overlay Management Protocol) -- route types, TLOC, best-path selection, graceful restart
- IPsec tunnel formation, BFD path quality measurement
- Application-Aware Routing (AAR) and Enhanced AAR (EAAR)
- Centralized policy (control policy + data policy) and localized policy
- Feature templates, device templates, CLI add-on templates, configuration groups
- UTD (Unified Threat Defense) -- ZBFW, IPS/IDS, URL filtering, AMP, DNS security
- Cloud OnRamp for SaaS, IaaS (AWS/Azure/GCP), and colocation
- Catalyst Center integration for campus-to-WAN consistency
- SD-WAN Manager REST API for automation

When a question is version-specific, consult the matching `references/versions/` file. When the version is unknown, provide general guidance and note where behavior differs across releases.

## Current Releases (as of December 2026)

- **Newest:** 26.2.1 (SD-WAN Manager and IOS XE edges). 26.x replaces 20.x / 17.x numbering: after 20.18 / 17.18 come 26.1 and 26.2.
- **Trains that receive security fixes:** 20.9, 20.12, 20.15, 20.18, 26.1, 26.2.
- **Minimum safe SD-WAN Manager builds** (fix CVE-2026-76504, a Manager API authentication bypass, CVSS 9.8, actively exploited since September 2026, no workaround):

| Train | First fixed release |
|---|---|
| 20.9 | 20.9.10.1 |
| 20.12 | 20.12.8.2 |
| 20.15 | 20.15.6.1 |
| 20.18 | 20.18.4.1 |
| 26.1 | 26.1.2.1 |
| 26.2 | 26.2.1 |

- **Also actively exploited in 2026:** authentication bypasses CVE-2026-20127 (February) and CVE-2026-20182 (May), both CVSS 10.0. Any build at or above the table meets the fixed releases for both; re-check the advisories before quoting a minimum.
- Cisco's recommended-versions document can trail these security fixes. Never recommend a build below the first fixed release, even if that page still lists it.
- Upgrade suspected-exposed systems only after collecting `request admin-tech` from every control component, so evidence is preserved.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for CLI commands, NWPI, BFD analysis, tunnel debugging
   - **Policy design** -- Load `references/best-practices.md` for template strategy, policy hierarchy, security integration
   - **Architecture** -- Load `references/architecture.md` for controller roles, OMP, TLOC, BFD, data plane
   - **Administration** -- Follow template/policy workflow guidance below
   - **Automation** -- Apply SD-WAN Manager REST API guidance

2. **Identify version** -- Determine the Control Components release (20.x or 26.x) and the WAN Edge IOS XE release. If unclear, ask. Version alignment matters: 20.18 pairs with 17.18, 26.2 with 26.2.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Cisco SD-WAN-specific reasoning, not generic SD-WAN advice.

5. **Recommend** -- Provide actionable guidance with CLI examples, template configurations, or API calls.

6. **Verify** -- Suggest validation steps (`show sdwan` commands, SD-WAN Manager monitoring, NWPI traces).

## Core Architecture

Cisco Catalyst SD-WAN separates management, control, and data planes into dedicated components:

### SD-WAN Manager (vManage)
- Single-pane NMS: GUI, REST API, dashboard analytics
- Manages device onboarding, templates, policy distribution, software upgrades, certificate provisioning
- Cluster mode: minimum 3 nodes for HA; internal Elasticsearch + Cassandra data layer
- Manages controllers and edge routers with NETCONF carried over the DTLS/TLS control connections

### SD-WAN Controller (vSmart)
- Runs OMP as route reflector for the overlay
- Distributes routes (vRoutes), TLOCs, service routes, and encryption keys
- Applies centralized control policy before advertising routes
- Failure does NOT break existing data-plane tunnels (BFD sessions stay up; OMP graceful restart caches routes for 12 hours default)
- Size instance count from Cisco's Recommended Computing Resources page for the running release

### SD-WAN Validator (vBond)
- First contact for new WAN Edge devices during ZTP
- Authenticates via serial number whitelist; facilitates NAT traversal (STUN-like)
- Advertises vSmart and vManage addresses to authenticating devices
- Must have a public IP (or 1:1 NAT); deployed in DMZ; port 12346/UDP (DTLS)

### WAN Edge Routers
- Catalyst 8000 series (C8200, C8300, C8500), ISR 1000/4000, ASR 1000, Catalyst 8000V (virtual)
- IOS-XE with SD-WAN persona; data-plane forwarding, IPsec tunnels, BFD probes, policy enforcement
- Connect to SD-WAN Manager (NETCONF), SD-WAN Controller (OMP/DTLS), SD-WAN Validator (initial auth)

## OMP (Overlay Management Protocol)

OMP is a TCP-based protocol (BGP-like in design) running inside DTLS/TLS sessions between WAN Edge devices and vSmart.

### Route Types
- **vRoutes**: Overlay prefixes (IPv4/IPv6) learned from connected/static/OSPF/BGP
- **TLOC routes**: Transport Locators describing how to reach a WAN Edge tunnel endpoint
- **Service routes**: Advertise network services (firewall, IDS) for service chaining

### TLOC (Transport Locator)
A TLOC uniquely identifies a tunnel endpoint as a 3-tuple:
```
TLOC = (System-IP, Color, Encapsulation)
```
- **System-IP**: Router identifier (loopback-like), never changes
- **Color**: Logical transport label (mpls, biz-internet, public-internet, private1-6, lte)
- **Encapsulation**: ipsec or gre

TLOCs advertised via OMP to vSmart, which distributes them to all peers. WAN Edge builds IPsec tunnels to remote TLOCs based on received TLOC routes.

### OMP Best Path Selection
vSmart selects best path considering (in order):
1. Originator preference (locally originated preferred)
2. Admin distance
3. OMP preference attribute
4. TLOC preference
5. System-IP (tie-break)

### OMP Graceful Restart
WAN Edge devices cache OMP routes locally. During vSmart unavailability, existing data-plane state preserved for the graceful-restart timer (default 12 hours). No new route/policy changes until vSmart recovers.

## Data Plane

### IPsec Tunnels
- Full-mesh IPsec tunnels between all TLOCs (per color pairing) by default
- IPsec ESP in tunnel mode; AES-256-GCM default cipher
- No IKE between edges: per-TLOC keys are generated by each WAN Edge and distributed via OMP through the SD-WAN Controller; zero-touch key rotation
- Each tunnel identified by (local-TLOC, remote-TLOC) pair

### BFD (Bidirectional Forwarding Detection)
BFD probes run inside every IPsec tunnel for two purposes:
1. **Tunnel liveness**: Detect failures (sub-second with tuned timers)
2. **Path quality**: Measure latency, jitter, packet loss per tunnel

```
Default BFD Timers:
  hello-interval: 1000 ms
  multiplier: 7 (7s before declaring down)
  app-route polling-interval: 600 seconds
  app-route multiplier: 6 (use last 6 polling intervals for SLA calc)
```

BFD statistics feed directly into the AAR decision engine.

## Application-Aware Routing (AAR)

### SLA Classes
Define acceptable performance thresholds:
```
sla-class VOICE
  loss    1      ! percent
  latency 150    ! milliseconds
  jitter  30     ! milliseconds
```

### App-Route Policies
Centralized policies matching traffic to SLA classes with transport preference:
```
app-route-policy ENTERPRISE-AAR
  sequence 10
    match
      app-list VOICE-APPS
    action
      sla-class VOICE
        preferred-color mpls
  sequence 20
    match
      app-list CRITICAL-DATA
    action
      sla-class DATA-SLA
        preferred-color mpls biz-internet
```

### AAR Decision Logic
1. Match application (DPI via NBAR2 on IOS-XE)
2. Look up assigned SLA class thresholds
3. Evaluate all tunnels' BFD metrics against thresholds
4. Select tunnel(s) satisfying SLA; prefer specified color
5. If no tunnel satisfies SLA: fallback (best available or drop, configurable)

### Enhanced AAR (EAAR) -- 17.12+
- Per-flow rerouting (not just per-session)
- SLA violation detection at 1-second granularity
- Sub-second path switching on MPLS/private transports
- Application-aware load balancing across multiple SLA-compliant paths

## Policy Framework

### Centralized Policy (vSmart)

**Control Policy** -- manipulates OMP route advertisements:
- Route filtering (accept/reject prefixes by site, TLOC, tag)
- Traffic engineering (preferred TLOC, TLOC lists)
- Hub-and-spoke topologies (restrict full-mesh to hub-spoke)
- Service insertion (route traffic through firewall/IDS service nodes)

**Data Policy** -- applied at WAN Edge ingress/egress:
- QoS marking, shaping, queuing
- NAT (DIA -- Direct Internet Access)
- ACL / packet filtering
- Mirror / sFlow

### Localized Policy (WAN Edge)
Applied locally on the WAN Edge:
- QoS scheduling queues
- ACLs (in/out on interfaces)
- Route policy (manipulate routing table)
- VPN membership

### Policy Hierarchy
```
Centralized Control Policy (vSmart distributes)
      |
Centralized Data Policy (pushed to WAN Edge)
      |
Localized Policy (per-device)
      |
App-Route Policy (per-device, driven by centralized AAR config)
```

## Templates and Configuration Groups

### Feature Templates
Modular building blocks for individual configuration features:
- System (system-ip, site-id, hostname, NTP, DNS)
- VPN (VPN 0 = transport, VPN 512 = management, VPN 1+ = service)
- Interface (WAN/LAN, IP addressing, tunnel params)
- Routing (BGP, OSPF, EIGRP), BFD, OMP
- Security (UTM chain), SNMP, Syslog, AAA

### Device Templates
Assemble multiple feature templates into a full device configuration. Assigned to one or more physical devices:
```
Device Template: BRANCH-C8300
  +-- Feature Template: SYSTEM-BASE
  +-- Feature Template: VPN0-MPLS
  +-- Feature Template: VPN0-INET
  +-- Feature Template: VPN1-LAN
  +-- Feature Template: BGP-PE
  +-- Feature Template: SECURITY-UTM
```

### CLI Add-On Templates
Inject raw IOS-XE CLI into the device config without overriding the template framework. Useful for edge cases and platform-specific commands not covered by feature templates.

### Configuration Groups (20.12+)
Profile-based approach replacing device templates in newer deployments. Feature profiles group related settings; configuration groups bundle profiles and apply to device tags or specific devices. Aligned with Catalyst Center concepts.

## Security -- UTD (Unified Threat Defense)

UTD runs as a containerized security stack on IOS-XE WAN Edge routers (C8000 series):

| Feature | Description |
|---|---|
| Enterprise Firewall (ZBFW) | Zone-based stateful firewall, application-aware |
| IPS/IDS | Snort-based intrusion prevention/detection; Talos signature updates |
| URL Filtering | Category/reputation-based web filtering (Talos cloud lookup) |
| AMP | File reputation via SHA-256 hash lookup; retrospective detection |
| DNS Security | DNS sinkholing, malicious domain blocking (Umbrella integration) |
| TLS/SSL Decryption | Inline TLS inspection for UTD modules |

UTD policies configured via SD-WAN Manager security templates and pushed to WAN Edge devices. Centralized security dashboard shows IPS alerts, URL filtering hits, AMP verdicts.

## Cloud OnRamp

### Cloud OnRamp for SaaS
- Monitors SaaS app performance (O365, Salesforce, Webex) from each branch transport
- Automatically steers to best-performing gateway (DIA, regional hub, cloud gateway)
- Active probing to SaaS endpoints; per-transport SLA scoring

### Cloud OnRamp for IaaS (AWS / Azure / GCP)
- Automates Catalyst 8000V virtual router deployment in cloud VPCs/VNets
- Orchestrates tunnel establishment from branch WAN Edge to cloud instances
- AWS Transit Gateway integration; Azure Virtual WAN hub support

### Cloud OnRamp for Colocation
- Automates network services deployment in colo facilities (Equinix, CyrusOne)
- Integrates with SD-WAN Gateway (C8000V) deployments in colo

## SD-WAN Manager REST API

Base URL: `https://<vmanage>/dataservice/`

Key endpoints:
- `/device` -- Device inventory and status
- `/template/device` -- Device templates
- `/template/feature` -- Feature templates
- `/device/action/install` -- Software install
- `/statistics/approute` -- App-route statistics
- `/certificate` -- Certificate management

Authentication: session-based (POST `j_username`/`j_password` to `/j_security_check`), then send the session cookie and the `X-XSRF-TOKEN` header. API-key login also exists. For automation, Cisco maintains the Sastre CLI and the `CiscoDevNet/sdwan` Terraform provider in github.com/CiscoDevNet.

## Common Pitfalls

1. **Version mismatch between controller and edge** -- Pair Control Components and IOS XE releases (20.18 with 17.18, 26.2 with 26.2). Upgrade controllers first and confirm the combination in Cisco's compatibility matrix.

2. **BFD timer tuning without understanding impact** -- Aggressive BFD timers (100ms hello) increase CPU and bandwidth on devices with many tunnels. Calculate: (number of tunnels) x (probe size) x (1/hello-interval).

3. **Full-mesh tunnel explosion** -- Default full-mesh creates n*(n-1)/2 tunnels. At 100 sites = ~5,000 tunnels. Use centralized control policy to enforce hub-spoke for large deployments.

4. **Forgetting site-list in centralized policy** -- Centralized policy requires a site-list specifying which sites the policy applies to. Without it, the policy has no effect.

5. **Template variable mismanagement** -- Variables in feature templates that are not populated in the device template attachment cause push failures. Use CSV import for bulk variable population.

6. **Upgrading vManage cluster without proper procedure** -- Must upgrade one node at a time; verify cluster health between nodes. Never upgrade all nodes simultaneously.

7. **OMP graceful restart expiration** -- If vSmart is down longer than the graceful-restart timer (default 12h), WAN Edge devices purge cached routes and lose overlay connectivity. 26.2.1 adds a resilient data plane option that keeps IPsec tunnels and per-VRF BGP running through control-component outages.

8. **Not enabling DIA for SaaS traffic** -- Backhauling SaaS traffic to the data center negates one of SD-WAN's key benefits. Use centralized data policy for DIA with appropriate security (UTD or Umbrella).

## Official Vendor Sources
Cite and fetch only these domains for Cisco Catalyst SD-WAN; anything else needs owner vetting.
- Vendor: Cisco
- Domains: `www.cisco.com`, `blogs.cisco.com`, `sec.cloudapps.cisco.com`, `github.com/CiscoDevNet`
- Key pages: https://www.cisco.com/c/en/us/td/docs/routers/sdwan/release/notes/26-x/sdwan-release-26-2-x.html, https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-sdwan-webauth-xr8beuuU, https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-sdwan-rpa2-v69WY2SW, https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-sdwan-rpa-EHchtZk, https://www.cisco.com/c/en/us/support/docs/routers/sd-wan/215676-cisco-tac-and-bu-recommended-sd-wan-soft.html, https://www.cisco.com/c/en/us/td/docs/routers/sdwan/release/notes/compatibility-and-server-recommendations.html, https://www.cisco.com/c/en/us/td/docs/routers/sdwan/26x-later/security/security-configuration-guide/sd-wan-ikev2-and-post-quantum-encryption.html, https://sec.cloudapps.cisco.com/security/center/resources/Cisco-Catalyst-SD-WAN-HardeningGuide, https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf

## Post-Quantum Cryptography (PQC)

As of 2026-12, Catalyst SD-WAN 26.2.1 (Manager and IOS XE edges) documents PQ encryption: optional IKEv2 data-plane keying with hybrid ML-KEM-768 (default) or ML-KEM-1024, or RFC 8784 PPK (manual, or dynamic from a SKIP/QKD source), plus hybrid ML-KEM on control connections once they are switched from DTLS to TLS 1.3. ML-KEM is supported only on Cisco 8000 Series Secure Routers and is opt-in. The 20.12 to 20.18 / 17.12 to 17.18 releases in this skill have no PQC: edge-to-edge keys travel in OMP over classical DTLS/TLS control connections, so the control plane is the harvest-now-decrypt-later target.

- Always treat the DTLS/TLS control connections as the crown jewel. Keep controllers on filtered addresses with short-lived enterprise certificates, because breaking a recorded control session yields the data-plane keys.
- Always keep the data-plane rekey timer at or below the default and enable IPsec pairwise keys, which limits how much traffic one recovered key exposes.
- Use IKEv2 with AES-256-GCM and DH 20/21 for SIG and third-party tunnels. On 26.2.1+ Cisco 8000 Secure Routers, add ML-KEM (`pqc mlkem768 optional`, then `required`) and switch the Control Connection Protocol to TLS.

Read `references/encryption.md` for storage and transport encryption (config secrets, key stores, TLS/SSH/IPsec), PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, roadmap details, verification commands and interim hardening.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 26.2 | `references/versions/26.2.md` | Newest release: IKEv2 PQC data plane, resilient data plane, removed features |
| 20.18 | `references/versions/20.18.md` | Last 20.x train, paired with IOS XE 17.18 |
| 20.15 | `references/versions/20.15.md` | Extended Maintenance train, paired with IOS XE 17.15 |

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- Controller roles, OMP internals, TLOC mechanics, BFD, IPsec tunnel formation, data plane architecture. Read for "how does X work" questions.
- `references/diagnostics.md` -- CLI troubleshooting commands (show sdwan), NWPI, BFD session debugging, tunnel statistics, platform tracing. Read when troubleshooting.
- `references/best-practices.md` -- Template design strategy, policy design patterns, security integration, multi-cloud architecture, upgrade procedures. Read for design and operations questions.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status, configuration, verification, interim hardening. Read for any PQC, ML-KEM, ML-DSA, harvest-now-decrypt-later or CNSA 2.0 question.
- `references/encryption.md` -- Config/secret storage encryption (master key, password types), transport encryption (TLS/SSH/IPsec), post-quantum status, actions, vendor sources. Read for any encryption, FIPS or hardening-of-crypto question.

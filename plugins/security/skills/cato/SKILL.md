---
name: cato
description: "Expert agent for Cato Networks SASE. Covers single-vendor SASE cloud, SD-WAN, SWG, CASB, FWaaS, ZTNA, XDR, and Cato's global single-pass cloud engine. WHEN: \"Cato Networks\", \"Cato SASE\", \"Cato SD-WAN\", \"Cato ZTNA\", \"Cato XDR\", \"Cato FWaaS\", \"Cato socket\", \"single-vendor SASE\", \"Cato CTRL\"."
license: MIT
---

# Cato Networks

This skill covers Cato Networks' single-vendor SASE cloud platform. Cato delivers SD-WAN and the security service edge as one cloud-native platform. All traffic flows through Cato's single-pass cloud engine across Cato's global PoP network.

**Current state (as of December 2026):** The offering is the Cato SASE Platform, with 85+ PoPs on the Cato Neural Edge backbone (March 2026). It can be adopted as four modules in any combination: AI Security, SD-WAN, SSE and Universal ZTNA. Cato acquired Aim Security for AI security. Automation uses the GraphQL API; `catocli` is at 3.6.x, the Go SDK at 1.6.x and the Terraform provider `catonetworks/cato` at 2.1.x.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **SD-WAN** — Cato Socket, site connectivity, last-mile optimization, HA
   - **SWG/Internet security** — URL filtering, TLS inspection, threat prevention
   - **CASB/DLP** — SaaS visibility, inline control, data protection
   - **ZTNA** — Private application access, Cato Client, Zero Trust policies
   - **FWaaS** — Network firewall policies, IPS, anti-malware
   - **XDR** — Cato XDR, threat hunting, incident response
   - **Architecture** — PoP design, single-pass processing, deployment models

2. **Identify the deployment scope** — Sites (offices with Cato Sockets), mobile users (Cato Client), or cloud connectors (AWS/Azure VPCs).

3. **Recommend** — Provide Cato-specific guidance with Cato Management Application (CMA) navigation paths.

## Cato SASE Architecture

### Single-Vendor SASE Philosophy

Cato Networks (founded 2015) built its SD-WAN and security service edge as one cloud platform with a single policy and management model. It has since added acquired technology (Aim Security, AI security).

**Native integration benefits:**
- Single data model: One policy engine, one log schema, one management console
- Single agent: Cato Client handles ZTNA + internet security + SD-WAN optimization
- Single support: No finger-pointing between vendors for cross-component issues
- Single analytics: All traffic visible in one console, correlated automatically

### Cato Cloud Architecture

```
Cato SASE Cloud
├── Global PoP Network (85+ PoPs)
│   ├── Single-pass processing engine
│   ├── SD-WAN: WAN optimization, active-active HA
│   ├── NGFW / FWaaS: L4-L7 policy
│   ├── SWG: URL filtering, TLS inspection
│   ├── CASB: Inline + API SaaS security
│   ├── DLP: Data loss prevention
│   ├── IPS: Intrusion prevention
│   ├── Anti-malware: Multi-layer (signatures + behavioral + ML)
│   ├── DNS Security: Malicious domain blocking
│   ├── ZTNA: Private app access
│   └── RBI: Remote Browser Isolation (add-on)
│
├── Cato Management Application (CMA)
│   ├── Single console for all sites, users, policies
│   ├── Built-in analytics and reporting
│   └── Cato XDR (extended detection and response)
│
└── Cato CTRL (Threat Research)
    ├── Threat intelligence updates to all PoPs
    └── Threat hunting across customer telemetry
```

### Single-Pass Processing Engine

All traffic at every Cato PoP passes through a single processing pipeline — one TLS decrypt, all inspection engines run simultaneously.

```
Traffic arrives at Cato PoP
        ↓
Connection classification
(Is this SD-WAN site traffic, mobile user, or cloud resource?)
        ↓
TLS termination (single decrypt)
        ↓
┌────────────────────────────────────────────────────────┐
│                  Parallel Inspection                   │
│  App/Protocol    URL Category    IPS Signatures        │
│  Identification  DNS Security    Anti-malware          │
│  CASB Activity   DLP Content     Behavioral ML         │
└────────────────────────────────────────────────────────┘
        ↓
Policy decision (NGFW rule evaluation)
        ↓
Action + logging
        ↓
TLS re-encrypt + forwarding
```

## SD-WAN with Cato Socket

### Cato Socket

The Cato Socket is a hardware or virtual SD-WAN device deployed at office/branch locations.

**Socket models:**
- **X1500:** Small sites
- **X1600:** Mid-size sites; variants with LTE, 5G and Wi-Fi
- **X1700:** Large sites and data centres
- **vSocket:** Virtual appliance for hypervisors and public clouds

Size from the current Socket data sheets (throughput depends on model, licence and enabled inspection). Deploy a second Socket for HA.

**Socket connectivity:**
- 2 WAN interfaces (broadband, MPLS, LTE)
- 1+ LAN interfaces
- Management interface (out-of-band)

### Last-Mile Optimization

Cato Socket provides active-active dual WAN with intelligent path selection:

**Active-active bonding:**
Traffic distributed across both ISP links simultaneously (not just failover):
- Improves throughput for bulk transfers
- Reduces impact of single-ISP packet loss
- Seamless failover when one link degrades

**Path quality scoring:**
Cato scores each WAN link continuously:
- Latency to nearest Cato PoP
- Jitter
- Packet loss
- Availability (ICMP probes + TCP probes)

**Application-aware steering:**
```
VoIP (RTP/SIP): Route via lowest-jitter path
Video (Zoom): Route via lowest-latency path
Bulk backup: Route via highest-bandwidth path
Default: Load-balance across both links
```

**Link failure detection:**
Sub-second detection of link failures via continuous probes. Failover < 1 second with active-active bonding (vs. BGP convergence of 30-90 seconds with traditional router failover).

### Cloud On-Ramp

**For AWS/Azure/GCP:**
Deploy a vSocket in the cloud VPC/VNet:
1. Launch vSocket from marketplace (AWS AMI, Azure Marketplace)
2. Configure with Cato account credentials
3. vSocket connects to nearest Cato PoP
4. Route private subnets through vSocket

**Benefit:** All traffic from cloud workloads to the internet passes through Cato's security stack. No need for a separate cloud firewall or security appliance.

## ZTNA on Cato

### Private Application Access

**Universal ZTNA:**
Users with Cato Client access private applications through Cato's cloud — applications never exposed to the internet.

**Configuration:**
1. Define "IPSec Connections" or "Cloud Connectors" for app hosting location connectivity (already done if using vSocket)
2. Define application in Cato Management Application
3. Create access policy: User group → Application → Action: Allow

**ZTNA policy granularity:**
```
Policy: Finance Team → SAP
Source User: Group = "Finance" 
Source Device: Posture = "Compliant"
Destination App: SAP-Production (defined by IP/FQDN)
Service: TCP 443, TCP 8443
Action: Allow

Policy: Contractors → Limited Apps
Source User: Group = "Contractors"
Destination App: Contractor-Portal
Action: Allow
```

**Device posture for ZTNA:**
Cato Client reports device posture. Access policies can require:
- OS version
- Disk encryption
- Antivirus (specific vendor + update recency)
- EDR agent running

### Cato Client

**Supported platforms:** Windows, macOS, Linux, iOS, Android.

**Function:** Single agent for both ZTNA (private app access) and internet security (SWG via Cato cloud). No separate VPN client needed.

**Connection establishment:**
Cato Client connects to nearest Cato PoP. All corporate internet traffic + private app access flows through this connection.

**Always-on mode:** Cato Client can be configured always-on — device always connected to Cato SASE cloud. No user action required.

## FWaaS and Security Policies

### Firewall Policy Structure

Cato's firewall policy is a unified North-South + East-West rule set.

**Traffic directions:**
- **WAN → Internet:** Outbound internet traffic from sites/users
- **WAN → WAN:** Site-to-site traffic (between offices, or office to cloud)
- **Internet → WAN:** Inbound to DMZ/published services
- **ZTNA access:** User → Private Application

**Rule structure:**
```
Rule: Block Outbound Malware Categories
Source: Any (site or user)
Destination: URL Category = Malware, Phishing, Botnet
Action: Block

Rule: Allow M365
Source: Any
Destination: App = Microsoft 365 (App-ID)
Action: Allow + Inspect

Rule: Allow Finance to SAP (WAN to WAN)
Source: Site = HQ-Finance-VLAN (IP range 10.10.20.0/24)
Destination: IP = SAP-server (10.50.0.10)
Service: TCP 443, TCP 8443
Action: Allow
```

### IPS (Intrusion Prevention System)

Cato IPS uses a combination of signature-based and behavioral detection.

**IPS policy:**
- **Severity levels:** Critical, High, Medium, Low, Informational
- **Actions per severity:** Block / Alert / Allow
- **Recommended baseline:** Block Critical + High; Alert Medium

**IPS update mechanism:**
Cato CTRL (threat research team) pushes IPS signature updates to all PoPs continuously. No customer-side action required.

**Custom signatures:** Confirm custom IPS signature support and format in the Cato Knowledge Base before promising it.

### Anti-Malware

Multi-layer anti-malware:
1. **Signature-based (AV):** Known malware detection
2. **ML-based behavioral:** Detect novel malware by behavior patterns
3. **Threat intelligence:** Block known-malicious hashes (Cato CTRL + external feeds)
4. **Sandboxing (premium):** Full detonation for unknown files

**Anti-malware policy:**
```
Enable for: Downloads from internet, uploads to SaaS (if inline CASB enabled)
Malicious verdict action: Block
Unknown/suspicious verdict action: Alert + allow (or hold + sandbox)
File type scope: Executables, Office documents, PDF, Archives
```

## CASB and DLP

### Inline CASB

Cato's inline CASB provides application-level visibility and control for SaaS traffic flowing through the platform.

**Shadow IT discovery:**
All SaaS app usage visible in CMA → Monitoring → Cloud Apps:
- App name, risk category, usage volume
- User/site breakdown
- CCI (Cloud Confidence Index) equivalent score

**Application controls:**
```
Policy: Restrict personal cloud storage
Application: Google Drive Personal, Dropbox Personal, OneDrive Personal
Activity: Upload
Action: Block

Policy: Allow corporate storage
Application: Google Drive Corporate, OneDrive Corporate, Box Corporate
Activity: All
Action: Allow + DLP Inspect
```

### DLP

Cato DLP provides content inspection for sensitive data.

**Detection methods:**
- Pattern-based: Credit cards, SSN, IBAN, health data patterns
- Custom patterns: Organization-specific regex
- Keyword dictionaries: Custom sensitive word lists

**DLP policy:**
```
Profile: Confidential-Data
  Rules:
  - Credit Card Numbers (Luhn validated), count >= 3
  - Social Security Numbers, count >= 5
  - Custom: "Project-Confidential" keyword

Policy: Block Confidential Upload to Personal Storage
  DLP Profile: Confidential-Data
  Destination: Cloud Storage (Personal)
  Action: Block + Alert
```

## Cato XDR

### Threat Detection and Response

Cato XDR is built into the CMA console — no separate SIEM required for many use cases.

**Data sources for XDR:**
- All network flows (Cato processes 100% of traffic, full visibility)
- Security events (IPS alerts, malware detections, policy blocks)
- Identity signals (if IdP integrated)
- Endpoint signals (if Cato Client telemetry enabled)

**Threat stories:**
Cato XDR correlates individual events into "Threat Stories" — a timeline of related events suggesting an attack sequence.

Example Threat Story:
```
1. Suspicious DNS query to newly registered domain (14:02 UTC)
2. HTTP request to malicious URL from same user (14:03 UTC)
3. File download detected as potentially malicious (14:03 UTC)
4. Post-infection C2 callback detected (14:05 UTC)
→ XDR correlates: "Possible malware infection — User X, Device Y"
   Score: Critical
   Recommended action: Isolate device
```

**Investigation tools:**
- **Story timeline:** All events in chronological order
- **Entity graph:** Visual relationship map (user ↔ device ↔ destination ↔ file)
- **Raw event search:** Query all events with filters

**SOAR integration:**
Cato XDR can trigger webhooks to SOAR platforms (Palo Alto XSOAR, Splunk SOAR):
- Ticket creation in ServiceNow
- Automated device isolation
- Alert to SOC team

## Cato CTRL (Threat Research)

Cato CTRL is Cato's threat research team. Functions:
- Threat intelligence aggregation from open and commercial sources
- Original research on novel attack techniques
- CVE response and IPS signature development
- Threat hunting across Cato's global customer base (anonymized)
- Research publications: CTRL Cyber Threats Reports, vulnerability disclosures

**Intelligence delivery:** Cato CTRL updates are pushed to all PoPs continuously. No customer action required for new IOCs or IPS signatures.

## Management and Reporting

### Cato Management Application (CMA)

Single console at `cc.catonetworks.com`.

**Key sections:**
- **Network → Sites:** Cato Socket status, connectivity, WAN link health
- **Security → Policy:** FWaaS, NGFW rules
- **Security → Cloud Apps:** CASB shadow IT and policy
- **Security → DLP:** DLP profiles and policies
- **Monitoring → Dashboard:** Real-time traffic and security overview
- **Monitoring → Events:** Security event stream
- **XDR → Stories:** Threat stories and investigations
- **Reports → Executive:** CISO-level summary reporting

### SIEM Integration

**Log export:**
Export events through the GraphQL API, or use the event integrations offered in the Cato Management Application.

**SIEM integrations:**
- Splunk, Microsoft Sentinel and other SIEMs: check the Cato Knowledge Base for the currently supported connector or event export method, or collect with `catocli eventsFeed`

**API:** Cato exposes a single GraphQL endpoint authenticated with an `x-api-key` header. Use `eventsFeed` (marker-based) for events and `auditFeed` for configuration audit records.
```bash
python3 -m pip install --upgrade catocli
catocli configure set --cato-token "$CATO_TOKEN" --account-id "$CATO_ACCOUNT_ID"
catocli query eventsFeed --run --print-events --marker-file=./events-marker.txt
# Endpoint: https://api.catonetworks.com/api/v1/graphql2
```

### Site Provisioning

**Zero-touch provisioning:** Cato Sockets ship pre-provisioned. Plug in at branch, power on — Socket phones home to Cato cloud, downloads configuration, and is operational within minutes. No IT staff needed on-site.

**Provisioning process:**
1. Admin creates new site in CMA (name, timezone, WAN IP configuration)
2. CMA generates a provisioning token
3. Ship Socket to branch (with printed token)
4. Branch plugs in Socket; Socket connects to Cato cloud, downloads full config
5. Site is live — admin sees it turn green in CMA

**Configuration push:** All config changes in CMA are pushed to the Socket within seconds. No CLI access to individual Sockets needed for routine operations.

## Official Vendor Sources
Cite and fetch only these domains for Cato Networks; anything else needs owner vetting.
- Vendor: Cato Networks
- Domains: `catonetworks.com`, `support.catonetworks.com`, `knowledge.catonetworks.com`
- Key pages: https://support.catonetworks.com/hc/en-us/articles/34309562891037, https://support.catonetworks.com/hc/en-us/articles/115005910469-Cipher-Suites-Used-by-the-Cato-Socket-and-SDP-Client, https://www.catonetworks.com/blog/the-joint-statement-and-catos-path-to-post-quantum-readiness/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Cato offers optional PQC for TLS Inspection (disabled by default; enabled on request), set per Inspect rule separately for Client and Server sides with Standard (PQC + hybrid) or Advanced (PQC-only) modes on TLS 1.3. Where enabled, Windows Cato Client v6.0+ negotiates `X25519MLKEM768` over TLS 1.3, and IPsec IKEv2 can use an RFC 8784 PPK. DTLS 1.3 with ML-KEM for Sockets and RFC 9370 for IPsec were announced on 2026-12-03 without dates. Sockets today use DTLS 1.2 with PSK suites.

- Always verify both inspected legs (client-to-PoP and PoP-to-origin); a classical leg silently drops the browser's hybrid ML-KEM. Bypass the most sensitive destinations until both are confirmed.
- Always prefer Sockets or IKEv2 with AES-256 and DH 20/21 for IPsec sites, and keep private apps on their own TLS 1.3 so site traffic does not depend on tunnel crypto alone.
- Always upload an inspection CA from your own PKI with a short lifetime (see the `pki` skill).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification commands and interim hardening.

---
name: cisco-asa
description: "Expert coverage of Cisco ASA (Adaptive Security Appliance): security levels, ACLs, MPF, multiple context mode, failover HA, clustering, VPN (site-to-site and AnyConnect/Secure Client), NAT, and ASDM. Use for \"Cisco ASA\", \"ASA firewall\", \"security level\", \"ASDM\", \"ASA context\", \"ASA failover\", \"ASA VPN\", \"MPF\", \"ASA NAT\", \"crypto map\", \"tunnel-group\", \"WebVPN\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `firewall` skill."
license: MIT
---

# Cisco ASA

This skill covers Cisco ASA (Adaptive Security Appliance) running ASA 9.x software. ASA runs the LINA engine exclusively -- the same code that serves as the L2-L4 engine inside FTD. ASA does not include Snort; it relies on ACLs, stateful inspection, and MPF for security enforcement.

**Current releases (as of December 2026):** the newest release is ASA 9.24(15) (2026-12-16), following 9.24(10) (2026-09-21) and 9.24(1) (2025-12-03). ASA is still actively developed: 9.23 and 9.24 added features and new hardware support (Secure Firewall 200, 1200 and 6100 series models). Do not tell users that ASA is frozen or that all new hardware is FTD-only. The newest release is not automatically Cisco's suggested one; check the gold-star release on Cisco's software download page for the platform.

**Security floor (Cisco advisory of 2026-09-16, critical, no workarounds):** run at least the first fixed release of the train.

| ASA train | First fixed release |
|---|---|
| 9.16 and earlier | 9.16.4.103 |
| 9.18 | 9.18.4.94 |
| 9.20 | 9.20.4.49 |
| 9.22 | 9.22.3.26 |
| 9.23 | 9.23.1.47 |
| 9.24 | 9.24.1.26 |

Some higher-numbered hot fixes (for example 9.18.4.135, 9.20.4.235, 9.22.3.191, 9.23.1.211, 9.24.1.221) are still affected, so compare against the advisory rather than the build number: https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-hardening-asaftdfmc-uvpPROhN

**Exploited VPN web server flaws (CVE-2025-20333, CVE-2025-20362, CVE-2025-20363):** attackers have left persistence that survives an upgrade. Where compromise is suspected, treat the configuration as untrusted, reset to factory defaults and reissue passwords, certificates and keys. Follow https://sec.cloudapps.cisco.com/security/center/resources/asa_ftd_continued_attacks

Areas of expertise include:

- Security levels and implicit traffic rules
- Extended ACLs and object groups
- Modular Policy Framework (MPF): class-map, policy-map, service-policy
- Multiple security contexts (virtual firewalls)
- Active/Standby and Active/Active failover
- Clustering (Firepower 4100/9300 and Secure Firewall platforms)
- VPN: Site-to-site IKEv2, AnyConnect/Secure Client (SSL/DTLS/IKEv2), WebVPN
- NAT (Auto-NAT, Twice-NAT, Section 1/2/3)
- DAP (Dynamic Access Policies) for VPN
- ASDM and Security Cloud Control (formerly CDO) management

## When ASA is the Right Choice vs. FTD

### Use ASA When

| Requirement | Reason |
|---|---|
| Multi-context (virtual firewalls) | FTD does not support security contexts |
| Legacy hardware (ASA 5500-X) | Cannot run FTD 7.1+ |
| Complex multi-tenant | ASA contexts provide full per-tenant isolation |
| VPN-only use case | ASA CLI is simpler for VPN concentrator deployments |
| Clientless (browser) VPN | Not a reason to stay on ASA: removed in 9.17(1) |
| Regulatory/change freeze | Stable environment where FTD migration adds risk |
| VPN load balancing | Not supported on FTD |

### Use FTD Instead When
IPS, application visibility, URL filtering, SSL decryption, malware inspection, user-identity policy, zero trust, or any NGFW feature is needed. Recent Secure Firewall hardware can run either ASA or FTD; check the model against both compatibility guides.

## How to Approach Tasks

1. **Classify**: VPN troubleshooting, ACL design, context configuration, failover, or migration planning
2. **Determine context**: Single or multi-context mode? Routed or transparent?
3. **Identify version and platform**: features, hardware support and removals differ between 9.20, 9.22, 9.23 and 9.24
4. **Load context** from `references/architecture.md` for deep knowledge
5. **Analyze** using ASA-specific reasoning
6. **Recommend** with CLI examples

## Security Levels

Interfaces are assigned levels 0-100:
- **100 (inside)**: Highest trust; traffic to lower levels permitted by default
- **0 (outside)**: Lowest trust; traffic to higher levels denied unless permitted by ACL
- **50 (DMZ)**: Mid-level; requires ACLs for traffic in both directions
- Same-level traffic denied unless `same-security-traffic permit inter-interface`
- Explicit ACLs override security-level defaults

## Modular Policy Framework (MPF)

Three components for traffic processing:

**1. Class-Map** (traffic classifier):
```
class-map MATCH_HTTP
  match port tcp eq 80
```

**2. Policy-Map** (actions):
```
policy-map GLOBAL_POLICY
  class MATCH_HTTP
    inspect http
  class inspection_default
    inspect dns
    inspect ftp
    inspect sip
```

**3. Service-Policy** (bind to interface/global):
```
service-policy GLOBAL_POLICY global
```

`class inspection_default` matches the default ports of the inspectable protocols. Matching a port does not mean the inspection is enabled: confirm with `show running-config policy-map` before assuming, for example, that HTTP or ICMP is inspected.

## Multiple Context Mode

Partitions ASA into independent virtual firewalls:
- Each context: own interfaces, ACLs, NAT, routing, firewall rules
- System context (admin): manages physical chassis
- Supports routed and transparent mode per context
- **FTD does not support contexts** -- this is the primary reason to retain ASA
- Context limits depend on platform and license

## Failover HA

### Active/Standby
- Active owns IP/MAC; standby synchronized and idle
- Stateful failover: connections, NAT xlate, ARP, VPN tunnels, routing replicated
- VPN sessions survive failover without user reconnection
- Dedicated failover link (recommended: 100Mbps minimum)
- Supported in routed, transparent, single-context, and multi-context

### Active/Active
- **Requires multi-context mode**
- Contexts divided into two failover groups
- Group 1 active on ASA-1; Group 2 active on ASA-2
- VPN only supported on admin context in active/active (significant limitation)

## NAT

Same architecture as FTD (both use LINA):

**Section 1 (Manual NAT, pre-auto)**: First match wins. Complex scenarios.
**Section 2 (Auto-NAT)**: Object-based, auto-ordered by specificity.
**Section 3 (Manual NAT, `after-auto`)**: Catch-all.

**Identity NAT for VPN:**
```
nat (inside,outside) source static INSIDE INSIDE destination static VPN_POOL VPN_POOL no-proxy-arp route-lookup
```

## VPN

### Site-to-Site IKEv2
```
crypto ikev2 policy 10
  encryption aes-256
  integrity sha256
  group 14
  prf sha256
  lifetime seconds 86400

crypto ikev2 enable outside

tunnel-group 203.0.113.2 type ipsec-l2l
tunnel-group 203.0.113.2 ipsec-attributes
  ikev2 remote-authentication pre-shared-key SECRET
  ikev2 local-authentication pre-shared-key SECRET
```

### AnyConnect / Secure Client Remote Access
- SSL/TLS (TCP 443) + DTLS (UDP 443) preferred
- IKEv2 option for better performance
- DTLS recommended: avoids TCP-over-TCP retransmission issues
- Group policies define per-tunnel settings
- Tunnel groups define authentication method

### DAP (Dynamic Access Policies)
Dynamically adjusts access based on endpoint posture and group membership:
- Evaluated at VPN session establishment
- Aggregates AAA attributes + endpoint posture
- Can assign ACLs, group policies, bookmarks, or terminate connections
- More granular than static group policy assignment

### WebVPN (Clientless)
- Browser-based VPN without client software, available only on ASA 9.16 and earlier: [9.17(1) removed it](https://www.cisco.com/c/en/us/td/docs/security/asa/asa917/release/notes/asarn917.html)
- Move users to Secure Client or another access method before upgrading to 9.17 or later
- FTD alternative: clientless Zero Trust Access (7.4+)

## Common Pitfalls

1. **Security level misconceptions**: Security levels only control default traffic flow. Explicit ACLs override them. Don't rely on security levels alone for security.

2. **MPF inspection and NAT interaction**: MPF inspect actions (especially SIP, FTP) can interact unexpectedly with NAT. Disable unnecessary ALGs if causing problems.

3. **Context resource sharing**: In multi-context mode, all contexts share the same physical hardware. One context's high utilization can affect others.

4. **Active/Active VPN limitation**: VPN is only supported on the admin context in active/active mode. This severely limits VPN scalability in active/active.

5. **ASDM Java version**: ASDM 7.24 requires Oracle JDK 11, and later Java versions are not compatible. Check the Java requirement before upgrading ASDM.

6. **9.24 upgrade effects**: HTTP cut-through proxy is removed in 9.24(10) (HTTPS cut-through remains), IKEv1 IPsec-over-TCP is removed in 9.24, ASAv cannot be downgraded from 9.24(1), and the 9.24(15) Active/Standby upgrade is not hitless (plan a maintenance window).

7. **Distributed S2S VPN**: distributed VPN in clustering is for IKEv2 site-to-site and is platform-dependent (added for Secure Firewall 4200 in 9.23(1), inter-site in 9.24(10)). Remote access VPN remains centralized to the control node.

8. **Hardware ceilings**: Firepower 2100 ends at ASA 9.20; Firepower 4110/4120/4140/4150 and 9300 SM-24/36/44 end at 9.18; ASA 5500-X models end between 9.12 and 9.16.

## ASA to FTD Migration

Use the **Cisco Secure Firewall migration tool** (formerly Firepower Migration Tool):
1. Export `show running-config` from ASA
2. Load into the tool; it generates a pre-migration report
3. The tool converts: objects, ACLs, NAT, interfaces, static routes automatically
4. Manual work: VPN, dynamic routing, HA, clientless WebVPN, security contexts, complex MPF
5. Each ASA context becomes a separate FTD device
6. VPN load balancing has no FTD equivalent

## Official Vendor Sources
Cite and fetch only these domains for Cisco Secure Firewall ASA; anything else needs owner vetting.
- Vendor: Cisco
- Domains: `www.cisco.com`, `blogs.cisco.com`, `sec.cloudapps.cisco.com`, `github.com/CiscoDevNet`
- Key pages: https://www.cisco.com/c/en/us/td/docs/security/asa/roadmap/asa_new_features.html, https://www.cisco.com/c/en/us/td/docs/security/asa/asa924/configuration/general/asa-924-general-config/basic-hostname-pw.html, https://www.cisco.com/c/en/us/td/docs/security/asa/asa924/release/notes/asarn924.html, https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-hardening-asaftdfmc-uvpPROhN, https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap

## Post-Quantum Cryptography (PQC)

As of 2026-12, ASA supports RFC 8784 post-quantum preshared keys for IKEv2 (9.18+) and the RFC 9370/9242 multiple-key-exchange framework (9.20(1)+ per the ASA New Features page; Cisco's roadmap blog says 9.19); ML-KEM in IKEv2 is roadmapped for 9.25 (GA targeted late 2026; absent from release notes through 9.24(x) as of 2026-12-05), ML-DSA/SLH-DSA and PQC for Secure Client TLS/DTLS for 11.0 (2H 2027).

- Always add an RFC 8784 PPK to IKEv2 site-to-site tunnels that carry long-lived sensitive data today; it is the only shipping quantum-resistant option on ASA.
- Always move peers to IKEv2 with AES-256-GCM, PRF SHA-384 and DH/PFS group 20+; IKEv1 has no PQ path.
- Never assume remote-access (SSL/DTLS) sessions are quantum-resistant before 11.0; terminate high-value RA traffic on a PQC-capable headend if needed.

Read `references/encryption.md` for storage and transport encryption (config secrets, key stores, TLS/SSH/IPsec), PQ status, actions and sources; read `references/pqc-security.md` for the roadmap table, configuration, verification and interim hardening.

## Reference Files

- `references/architecture.md` -- Security levels, operating modes, contexts, failover, clustering, MPF, ASA 9.x release history, ASA vs FTD comparison. Read for architectural and migration questions.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status by version, configuration, verification, interim hardening. Read for any PQC, ML-KEM, PPK or CNSA 2.0 question.
- `references/encryption.md` -- Config/secret storage encryption (master key, password types), transport encryption (TLS/SSH/IPsec), post-quantum status, actions, vendor sources. Read for any encryption, FIPS or hardening-of-crypto question.

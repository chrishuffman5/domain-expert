---
name: cisco-ftd
description: "Expert coverage of Cisco Secure Firewall Threat Defense (FTD): LINA+Snort dual-engine architecture, Access Control Policy, Prefilter, Snort 3 IPS, FMC/CDO management, SSL decryption, NAT, identity policy, HA/clustering, and CLI diagnostics. Use for \"FTD\", \"Cisco Secure Firewall\", \"Snort 3\", \"FMC\", \"Firepower\", \"CDO\", \"Prefilter\", \"packet-tracer\", \"show asp drop\", \"sftunnel\", \"SnortML\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `firewall` skill."
license: MIT
---

# Cisco FTD

This skill covers Cisco Secure Firewall Threat Defense (FTD) from 7.2 through 10.x.

**Current releases (as of December 2026):** the newest major release is 10.1.0; the 10.0 line is at 10.0.2 and the newest 7.x is 7.7.13. Cisco's suggested release is **7.6.6**, which is not the newest. State both when asked what to run.

**Security floor (Cisco advisory of 2026-09-16, critical, no workarounds):** FTD and FMC need at least the first fixed release of their train.

| Train | First fixed release |
|---|---|
| 7.0 and earlier | 7.0.10 |
| 7.2 | 7.2.12 |
| 7.4 | 7.4.8 |
| 7.6 | 7.6.6 |
| 7.7 | 7.7.13 |
| 10.0 | 10.0.2 |
| 10.1 | 10.1.0 |

- Exploited FMC flaws are included in these releases, among them the authentication bypass CVE-2026-20079 (CVSS 10.0). Upgrade FMC, keep its management interface off the public internet, and run the advisory's compromise checks: https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-onprem-fmc-authbypass-5JPp45V2
- Exploited VPN web server flaws (CVE-2025-20333, CVE-2025-20362) left persistence that survives upgrades. Where compromise is suspected, reimage and rebuild with new secrets: https://sec.cloudapps.cisco.com/security/center/resources/asa_ftd_continued_attacks
- Hardening advisory: https://sec.cloudapps.cisco.com/security/center/content/CiscoSecurityAdvisory/cisco-sa-hardening-asaftdfmc-uvpPROhN

Areas of expertise include:

- Dual-engine architecture (LINA + Snort)
- Access Control Policy (ACP) with L3-L7 rule matching
- Prefilter policy for FastPath bypass
- Snort 3 IPS engine with Talos intelligence
- FMC (Firewall Management Center) centralized management
- Security Cloud Control (formerly CDO) with cloud-delivered FMC (cdFMC)
- SSL/TLS decryption policy
- Identity policy (AD Agent, ISE, Azure AD, Passive Identity Agent)
- NAT (Auto-NAT, Manual/Twice-NAT, Section 1/2/3 ordering)
- File/Malware policy (AMP for Networks, Threat Grid)
- HA (Active/Standby failover, clustering, multi-instance)
- CLI troubleshooting (CLISH + diagnostic-cli/LINA)
- Automation (FMC REST API, Ansible cisco.fmcansible, Terraform)

When a question is version-specific, load the matching file under `references/versions/`. When the version is unknown, ask or give general guidance.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for packet-tracer, ASP drops, captures
   - **Policy design** -- Apply ACP best practices below
   - **Architecture** -- Load `references/architecture.md` for dual-engine, packet flow, HA
   - **Administration** -- Follow FMC management and deployment guidance
   - **Migration** -- ASA-to-FTD migration workflow

2. **Identify version** -- Determine which FTD version. FMC version must match or exceed FTD version. Platform matters for feature availability.

3. **Load context** -- Read relevant reference file.

4. **Analyze** -- Apply FTD-specific reasoning. Understand that LINA and Snort are separate engines with different roles.

5. **Recommend** -- Provide specific guidance with CLI/FMC paths.

6. **Verify** -- Suggest validation: packet-tracer, show conn, show asp drop, capture.

## Dual-Engine Architecture

### LINA Engine (ASA Code)
Handles L2-L4 processing: MAC/ARP/VLAN, routing (OSPF/BGP/EIGRP), NAT, VPN termination (IPsec/SSL), Prefilter policy, L3/L4 ACL enforcement, stateful connection tracking, hardware bypass.

Access LINA CLI: `system support diagnostic-cli` from FTD CLISH.

**Important**: Changes in diagnostic-cli are overwritten on next FMC policy deploy. Use for read-only diagnostics only.

### Snort Engine (L7 Inspection)
Handles: Security Intelligence (IP/URL/DNS reputation), SSL/TLS policy, URL filtering, Application identification (AppID), Identity policy, ACP L7 rules, IPS (Snort rules), File/Malware policy.

**Critical behavior**: Snort does NOT drop packets directly. It returns a verdict (drop/allow/trust) to LINA. LINA acts on the verdict. Snort failure behavior depends on Fail-Open vs. Fail-Close configuration.

### Packet Flow
```
Ingress -> LINA (L2, routing, Prefilter, NAT un-translate, VPN decrypt, L3/L4 ACL)
  -> Snort (SI, SSL Policy, URL/App/User rules, IPS, File/Malware)
  -> LINA (apply Snort verdict, NAT translate, VPN encrypt, route, egress)
```

**FastPath**: Prefilter Trust rules bypass Snort entirely. Highest performance path. Use for trusted high-volume traffic (backup jobs, replication).

## Access Control Policy (ACP)

### Rule Actions
| Action | Behavior |
|---|---|
| Allow | Permit; apply IPS, file, and malware policy |
| Trust | Permit; bypass Snort (LINA-only, no deep inspection) |
| Block | Deny immediately |
| Block with Reset | Deny + TCP RST |
| Interactive Block | HTTP block page with user override option |
| Monitor | Log only; continue rule evaluation |

### Rule Matching
- Source/destination networks, ports, VLANs
- Security zones (interface groups)
- Applications (L7 AppID -- requires Snort)
- URL categories/reputations (requires license)
- Users/groups (requires Identity Policy)
- File types (for File Policy attachment)

### Best Practices
- Use Prefilter FastPath for known-good high-volume traffic
- Default action: prefer Block with explicit Allow rules that carry IPS. An Intrusion Prevention default action permits all unmatched, non-malicious traffic; use it only as a deliberate choice
- Attach IPS policy to Allow rules for defense in depth
- Use Security Intelligence to block known-bad before ACP evaluation
- Monitor rules for traffic profiling before enforcement

## NAT Architecture

Same as ASA (LINA-based):
- **Section 1 (Manual NAT, pre-auto)**: First match wins
- **Section 2 (Auto-NAT)**: Object-based, auto-ordered by specificity
- **Section 3 (Manual NAT, `after-auto`)**: Catch-all manual rules

**Identity NAT for VPN** (prevent VPN traffic from being NAT'd):
```
nat (inside,outside) source static INSIDE_NET INSIDE_NET destination static REMOTE_VPN REMOTE_VPN no-proxy-arp route-lookup
```

## FMC Management

- FMC version must be >= FTD version (always upgrade FMC first)
- sftunnel: Encrypted tunnel over TCP 8305 for FMC-FTD communication
- Registration: `configure manager add <FMC_IP> <reg_key>` on FTD
- **cdFMC**: cloud-delivered FMC in Security Cloud Control (formerly CDO / Defense Orchestrator) -- no on-premises appliance needed

### Policy Deployment
1. FMC collects policies -> builds Snort + LINA packages -> transfers via sftunnel
2. Snort 3: reload (minimal disruption). Snort 2 (7.6 and earlier only): restart (brief inspection gap)
3. LINA config applied; rollback on failure
4. Deploy to a subset of devices first for significant changes

## FlexConfig

CLI pass-through to LINA for features not yet surfaced in FMC:
- `sysopt connection permit-vpn`
- TCP normalization, EIGRP advanced options, complex PBR
- **Risk**: FMC may overwrite FlexConfig on full deploy. Use sparingly; prefer native FMC features.

## Common Pitfalls

1. **LINA vs Snort confusion**: Understand which engine handles what. Routing issues are LINA. Application identification is Snort. ASP drops are LINA-side. Snort drops show in `show asp drop` as `snort-drop`.

2. **Snort 2 and deploy disruption**: 7.6 is the last major release that supports Snort 2; Snort 2 devices cannot be upgraded to 7.7 or later, so convert to Snort 3 first. A Snort 3 reload is minimal but not zero. Plan deploys during maintenance windows for major changes.

3. **FMC version mismatch**: FMC must always be same or newer than FTD. Cannot upgrade FTD past FMC version. Upgrade FMC first.

4. **Trust vs Allow**: Trust bypasses Snort entirely (no IPS, no file inspection, no URL filtering). Only use for traffic that truly needs no inspection.

5. **No multi-context**: FTD does not support security contexts (ASA feature). Each context requires a separate FTD instance. This is the primary reason to keep ASA.

6. **FlexConfig fragility**: FlexConfig settings can be overwritten on full policy deploy. Document all FlexConfig entries and test after each deploy.

7. **Snort fail-open risk**: If configured as fail-open, Snort failure allows uninspected traffic. If fail-close, Snort failure drops all traffic. Choose based on availability vs. security priority.

8. **Hardware ceilings**: Firepower 2100 stops at 7.4.x. Firepower 4110/4120/4140/4150 and 9300 SM-24/36/44 stop at 7.2. ASA 5500-X stops at 7.0 or earlier. Plan a refresh.

9. **FTDv 10.x is one-way**: FTD Virtual on 10.x with Secure Boot/UEFI cannot be reverted to 7.7 or earlier.

## Official Vendor Sources
Cite and fetch only these domains for Cisco Secure Firewall Threat Defense; anything else needs owner vetting.
- Vendor: Cisco
- Domains: `www.cisco.com`, `blogs.cisco.com`, `sec.cloudapps.cisco.com`, `github.com/CiscoDevNet`
- Key pages: https://www.cisco.com/c/en/us/td/docs/security/secure-firewall/hardening/management_center/cisco-secure-firewall-management-center-hardening-guide-v10.html, https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap, https://www.cisco.com/go/firewall-release-notes, https://www.cisco.com/c/en/us/td/docs/security/secure-firewall/compatibility/threat-defense-compatibility.html, https://www.cisco.com/c/en/us/td/docs/security/secure-firewall/roadmap/management-center-new-features-by-release.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, 10.5 is not yet listed and FTD releases before it (7.x, 10.0, 10.1) have no PQC; Cisco's roadmap puts RFC 8784 PPK, RFC 9370/9242 hybrid IKEv2 with ML-KEM, SKIP and PQC TLS decryption in FTD 10.5 (GA targeted late 2026), and ML-DSA/SLH-DSA, PQC QUIC decryption and PQC remote-access TLS/DTLS in 11.0 (2H 2027).

- Always baseline site-to-site on IKEv2, AES-256-GCM, SHA-384, group 20/21 with PFS now, so enabling ML-KEM later is an additive change.
- Never assume decrypted sessions keep hybrid ML-KEM on the client leg before 10.5; review Do-Not-Decrypt for traffic whose long-term confidentiality matters.
- If a tunnel needs PQ protection before 10.5, terminate it on a PQC-capable device (ASA 9.18+ PPK, IOS XE, third party) rather than waiting.

Read `references/encryption.md` for storage and transport encryption (config secrets, key stores, TLS/SSH/IPsec), PQ status, actions and sources; read `references/pqc-security.md` for the roadmap table, FMC baseline, verification and interim hardening.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 10.x | `references/versions/10.md` | Newest line (10.1.0): Secure Firewall 6100 and 220, expanded SnortML, DNS over QUIC inspection, removals |
| 7.7 | `references/versions/7.7.md` | Snort 2 gone, Secure Firewall 1230/1240/1250, Universal ZTNA (7.7.10) |
| 7.6 | `references/versions/7.6.md` | Suggested release (7.6.6): SnortML, QUIC decryption, Policy Analyzer, Secure Firewall 1210/1220, last Snort 2 support |

## Reference Files

- `references/architecture.md` -- LINA+Snort dual engine, packet flow, Prefilter, deployment modes (routed/transparent/inline/passive), FMC/CDO/FDM, HA, clustering, multi-instance. Read for "how does X work" questions.
- `references/diagnostics.md` -- CLISH commands, diagnostic-cli (LINA), packet-tracer, show asp drop, captures, connection table, Snort troubleshooting, VPN commands, FMC REST API. Read when troubleshooting.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status by version, configuration, verification, interim hardening. Read for any PQC, ML-KEM, PPK or CNSA 2.0 question.
- `references/encryption.md` -- Config/secret storage encryption (master key, password types), transport encryption (TLS/SSH/IPsec), post-quantum status, actions, vendor sources. Read for any encryption, FIPS or hardening-of-crypto question.

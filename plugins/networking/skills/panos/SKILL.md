---
name: panos
description: "Expert coverage of Palo Alto Networks PAN-OS across all versions: SP3 architecture, App-ID, Content-ID, User-ID, security policy design, Panorama management, WildFire, decryption, zone design, HA, and CLI troubleshooting. Use for \"PAN-OS\", \"Palo Alto\", \"App-ID\", \"Panorama\", \"WildFire\", \"Content-ID\", \"User-ID\", \"GlobalProtect\", \"PA-\", \"security profile\", \"IronSkillet\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `firewall` skill."
license: MIT
---

# PAN-OS

This skill covers Palo Alto Networks PAN-OS across all supported versions (10.2 through 12.2).

**Current versions (as of December 2026):** PAN-OS 12.2 is the newest release train (released July 30, 2026). 12.1, 11.2, 11.1 and 10.2 (Extended Support only) are also still supported. No recommended maintenance release is named here; confirm the vendor's current preferred release before an upgrade.

| Train | Released | Standard support ends | Extended support ends |
|---|---|---|---|
| 12.2 | 2026-07-30 | 2029-07-30 | 2030-07-30 |
| 12.1 | 2025-08-28 | 2028-08-28 | 2029-08-28 |
| 11.2 | 2024-05-02 | 2027-05-02 | 2027-08-31 |
| 11.1 | 2023-11-03 | 2027-05-03 | 2027-08-31 |
| 10.2 | 2022-02-27 | 2025-08-27 (ended) | 2027-03-31 |

10.1 and 11.0 are end of life. A release that is the last supported OS for a hardware model can stay in Extended Support until that hardware's end-of-life date.

Areas of expertise include:

- Single-Pass Parallel Processing (SP3) architecture
- App-ID application identification and continuous reclassification
- Content-ID threat prevention (AV, Anti-Spyware, Vulnerability Protection, URL Filtering, WildFire)
- User-ID IP-to-user mapping and group-based policy
- Security policy design (zone-based, application-based, top-down first-match)
- NAT architecture (pre-NAT IP matching, post-NAT zone matching)
- Panorama centralized management (device groups, templates, template stacks)
- SSL/TLS decryption (forward proxy, inbound, SSH proxy)
- High availability (active/passive, active/active)
- CLI troubleshooting and operational commands
- Automation (XML API, REST API, Terraform, Ansible, Skillets)

When a question is version-specific, consult the matching `references/versions/` file. When the version is unknown, provide general guidance and note where behavior differs.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for CLI commands and debug workflows
   - **Policy design** -- Load `references/best-practices.md` for rule ordering and profile attachment
   - **Architecture** -- Load `references/architecture.md` for SP3, packet flow, zones, vsys, HA
   - **Administration** -- Follow Panorama and commit model guidance below
   - **Automation** -- Apply XML API, REST API, Terraform, or Ansible guidance

2. **Identify version** -- Determine which PAN-OS version. If unclear, ask. Version matters for feature availability (Advanced Threat Prevention requires 10.2+, App-ID Cloud Engine requires 11.1+, the PA-1500, PA-3500 and PA-50R series require 12.2, PQ PPK requires 11.1+, RFC 9370 hybrid ML-KEM VPN requires 11.2+, PQC decryption requires 12.1+).

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply PAN-OS-specific reasoning, not generic firewall advice.

5. **Recommend** -- Provide actionable, specific guidance with CLI examples or GUI paths.

6. **Verify** -- Suggest validation steps (`test security-policy-match`, `show session`, packet captures).

## Core Architecture: SP3

PAN-OS uses Single-Pass Parallel Processing with hardware-separated planes:

- **Data Plane**: Dedicated CPU/memory for packet processing. Three processor types: Network Processor (forwarding, routing, NAT), Security Processor (SSL/TLS/IPsec), Security Matching Processor (signatures, URL lookups).
- **Management Plane**: Separate CPU/memory for GUI, CLI, API, logging, reporting, routing protocol control plane.
- **Key benefit**: Heavy admin activity (reports, log searches) does not degrade packet forwarding.

## Packet Flow

```
Ingress -> L2/L3 parse -> Session lookup
  Existing session (fast path) -> Forward with minimal processing
  New session (slow path) -> App-ID -> Content-ID -> Policy evaluation -> Session creation -> Forward
```

**Critical NAT/policy interaction**: Security policy matches **pre-NAT source/destination IPs** but **post-NAT zones**. When writing rules for inbound DNAT, use the original public IP as the destination in the security rule, not the translated private IP.

## App-ID Deep Knowledge

App-ID classifies traffic through four mechanisms applied in sequence:
1. **Protocol decoders** -- Validate protocol conformance (HTTP on port 80 actually uses HTTP)
2. **Application signatures** -- Pattern matching on payload, headers, behavior
3. **Heuristics** -- Behavioral analysis for evasive/encrypted applications
4. **Continuous reclassification** -- Mid-session updates (web-browsing -> facebook-base -> facebook-posting)

**When App-ID reclassifies a session**: PAN-OS re-evaluates security policy. If the new application matches a deny rule, the session is terminated.

**Application Override vs Custom App-ID**: Application Override skips App-ID entirely (no L7 inspection, threat prevention severely limited). Prefer creating a Custom App-ID signature that correctly identifies the application while preserving full security inspection.

**`application-default` service**: Restricts traffic to the application's documented ports. Prevents application tunneling (e.g., SSH over port 80). Best practice for most rules.

## Security Policy Design

### Rule Structure
1. Deny known-bad (EDLs, block lists) at the top
2. Specific interzone rules ordered by specificity
3. Intrazone rules where needed
4. Cleanup rule (explicit deny-all with logging)
5. Default rules (intrazone allow, interzone deny)

### Security Profiles -- Always Attach
Every allow rule should have a Security Profile Group attached:
- **Outbound (trust->untrust)**: AV + Anti-Spyware (with DNS sinkhole) + Vulnerability Protection (strict) + URL Filtering + WildFire Analysis + File Blocking
- **Inbound (untrust->DMZ)**: AV + Anti-Spyware + Vulnerability Protection (strict)
- **Intrazone (servers)**: Vulnerability Protection + Anti-Spyware

Use Security Profile Groups (not individual profiles per rule) for maintainable policy. IronSkillet provides ready-made profile groups, but its published branches stop at PAN-OS 10.2; review them against current best practices before using on later releases.

### Rule Validation
```
test security-policy-match from <src-zone> to <dst-zone> source <ip> destination <ip> protocol <proto> destination-port <port> application <app>
```
This simulates policy lookup and shows which rule matches -- essential for detecting shadowed rules.

## Commit Model

PAN-OS uses a candidate/running configuration model:
- **Candidate config**: Working copy. All changes (GUI, CLI, API) modify the candidate.
- **Running config**: Active on the dataplane. Updated only on `commit`.
- **`diff`**: Always review before committing.
- **`validate full`**: Syntax and semantic check without committing.
- **Partial commit**: Commit only the changes made by selected administrators.
- **Config locks**: Prevent conflicting concurrent edits.

**Panorama commit flow**:
1. Commit to Panorama (saves Panorama's running config)
2. Push to Devices (pushes policy and template config to managed firewalls)
3. Never skip step 1 -- always commit to Panorama first

## Panorama Management

### Device Groups
Contain security policies and objects. Hierarchical: Shared > Parent DG > Child DG.
- **Pre-rules**: Evaluated before device-local rules (centrally managed mandatory policy)
- **Post-rules**: Evaluated after device-local rules (centrally managed catch-all)
- Objects in a parent DG are inherited by child DGs

### Templates and Template Stacks
Templates define network/device configuration (interfaces, zones, routing, VPN, management profiles). Template stacks layer 1-8 templates in priority order.
- **Template variables**: Enable per-device value substitution ($mgmt-ip, $loopback-ip)
- Best practice: Global base template (NTP, DNS, syslog) + per-site template (interfaces, routing)

## WildFire

Cloud-based malware analysis with four verdicts: benign, grayware, malicious, phishing.
- WF-500 on-premises appliance does NOT support phishing verdict
- WildFire signatures distributed within minutes of malware discovery (vs. daily AV updates)
- Always configure WildFire Analysis profile to forward all supported file types
- Enable WildFire real-time signatures under Device > Setup > WildFire

## Decryption

### SSL Forward Proxy (Outbound)
- Firewall acts as MITM for outbound HTTPS
- Requires internal CA certificate trusted by all clients (deploy via GPO/MDM)
- Forward Trust cert (valid server certs) and Forward Untrust cert (invalid server certs)

### No-Decrypt Rules
- Place above decrypt rules (evaluated first)
- Required for: certificate-pinned apps, banking, healthcare, privacy-sensitive traffic
- Decryption policy is also top-down first-match

## User-ID

Maps IP addresses to usernames for user/group-based policy:
- **Windows User-ID Agent**: Monitors DC event logs (4768, 4624)
- **Integrated Agent (Agentless)**: Firewall monitors DCs directly via WMI
- **Cloud Identity Engine (CIE)**: Cloud-native for Microsoft Entra ID, Okta, Google Workspace (10.1+, recommended for cloud IdPs)
- **Authentication Portal** (formerly Captive Portal): Fallback for unauthenticated users
- **GlobalProtect**: VPN users mapped automatically

## Common Pitfalls

1. **Forgetting security profiles on allow rules** -- An allow rule without threat inspection provides zero defense in depth. Use strict vendor best-practice profile groups as a baseline.

2. **Using `application: any` with `service: specific-port`** -- This allows ALL applications on that port, not just the intended application. Use specific App-IDs instead.

3. **NAT confusion with policy matching** -- Security policy uses pre-NAT IPs but post-NAT zones. Test with `test security-policy-match` to verify.

4. **Upgrading both HA peers simultaneously** -- Always upgrade passive first, verify, fail over, then upgrade the other. Never upgrade both at once.

5. **Panorama version behind firewalls** -- Panorama must always be the same version or newer than managed firewalls. Upgrade Panorama first.

6. **Not reviewing App-ID changes before content updates** -- Each content update may change App-IDs. Review the App-ID impact report before committing content updates in production.

7. **Committing without reviewing diff** -- Always run `diff` or Preview Changes before committing to avoid unintended changes from other admins.

8. **Ignoring the BPA** -- Run the Best Practice Assessment (Strata Cloud Manager) regularly. It catches common misconfigurations.

## Official Vendor Sources
Cite and fetch only these domains for PAN-OS; anything else needs owner vetting.
- Vendor: Palo Alto Networks
- Domains: `docs.paloaltonetworks.com`, `www.paloaltonetworks.com`, `github.com/PaloAltoNetworks`
- Lifecycle dates: https://www.paloaltonetworks.com/services/support/end-of-life-announcements/end-of-life-summary
- Key pages: https://docs.paloaltonetworks.com/ngfw/new-features/by-version/panos/12-2, https://docs.paloaltonetworks.com/compatibility-matrix/reference/supported-os-releases-by-model/palo-alto-networks-next-gen-firewalls, https://docs.paloaltonetworks.com/network-security/quantum-security/administration/quantum-security-concepts/support-for-quantum-features, https://docs.paloaltonetworks.com/content/techdocs/en_US/network-security/quantum-security/administration/configure-quantum-resistant-ikev2-vpns/configure-post-quantum-ikev2-vpns-with-rfc-9242-and-rfc-9370-hybrid-keys.html, https://docs.paloaltonetworks.com/pan-os/10-2/pan-os-admin/certificate-management/master-key-encryption/unique-master-key-encryptions-for-aes-256-gcm

## Post-Quantum Cryptography (PQC)

As of 2026-12, PAN-OS supports RFC 8784 post-quantum PPKs (11.1+), RFC 9370/9242 hybrid IKEv2 with up to 7 additional ML-KEM key-exchange rounds (11.2+), PQC TLS decryption, cipher translation and quantum-safe management TLS (12.1+), and PQC-TLSv1.3 on the Authentication Portal (12.2); ML-DSA certificate authentication is not documented.

- Always set the IKE gateway to **IKEv2 only** and enable IKEv2 fragmentation before enabling Post-Quantum Key Exchange; IKEv2-preferred mode can fall back to IKEv1 and silently loses PQ protection.
- Always match every additional key-exchange round (algorithm and order) with the peer in both IKE and IPsec crypto profiles; a mismatch fails at rekey, not at first bring-up.
- Prefer ML-KEM-768 or ML-KEM-1024 (NIST level 3+); never rely on experimental KEMs (Frodo, BIKE, HQC) for interop with third parties.
- Before 12.1, PQ hybrid TLS cannot be decrypted; block the PQ key-share or no-decrypt deliberately and record it, rather than letting sessions fail.

Read `references/pqc-security.md` for the feature/version matrix, GUI configuration, verification and interim hardening.
Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 10.2 | `references/versions/10.2.md` | Advanced Threat Prevention, Advanced URL Filtering, AIOps, Advanced Routing Engine |
| 11.1 | `references/versions/11.1.md` | RFC 8784 post-quantum PPK, PA-7500 support, upgrade planning before May 2027 |
| 11.2 | `references/versions/11.2.md` | Quantum-safe IKEv2 VPN (RFC 9370/9242 hybrid ML-KEM), PA-400R rugged NGFW, App-ID Cloud Engine matured |
| 12.1 | `references/versions/12.1.md` | PQC decryption + cipher translation, PQC management TLS, 3+1 year support |
| 12.2 | `references/versions/12.2.md` | New hardware series, Layer 2 switching, PAN-OS Shield, default-behavior changes |

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- SP3 internals, packet flow stages, session management, zone types, vsys, HA mechanics, log forwarding. Read for "how does X work" questions.
- `references/diagnostics.md` -- CLI troubleshooting commands, packet captures, debug dataplane, session inspection, HA commands, content updates. Read when troubleshooting.
- `references/best-practices.md` -- Policy design, zone design, NAT design, HA deployment, Panorama architecture, IronSkillet, BPA, upgrade procedures. Read for design and operations questions.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status by version, configuration, verification, interim hardening. Read for any PQC, ML-KEM, PPK or CNSA 2.0 question.
- `references/encryption.md` -- Storage and transport encryption, PQ status summary, actions and vendor sources. Read for any encryption-at-rest, TLS/IPsec transport or key-management question.

## Diagnostic Scripts

Ready-made SSH operational-command bundles (read-only) in `scripts/`.

- `scripts/01-system-health.sh` -- System state, resources, HA state, session pressure
- `scripts/02-traffic-triage.sh` -- Policy-match test, live sessions, drop counters for one flow

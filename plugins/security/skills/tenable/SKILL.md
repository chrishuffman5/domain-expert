---
name: tenable
description: "Expert agent for Tenable Nessus, Tenable Vulnerability Management (formerly Tenable.io), Security Center, and Tenable One. Covers scanner deployment, credentialed scan policies, plugin management, compliance auditing, VPR/EPSS prioritization, Nessus Agent configuration, and Tenable One exposure management. WHEN: \"Tenable\", \"Nessus\", \"Tenable.io\", \"Tenable One\", \"VPR\", \"Nessus agent\", \"plugin families\", \"credentialed scan\", \"Tenable SC\", \"exposure management\"."
license: MIT
---

# Tenable

This skill covers the Tenable product family: Nessus (Professional and Expert), Tenable Security Center (on-premises), Tenable Vulnerability Management (cloud platform, formerly Tenable.io; current documentation titles it Tenable One Vulnerability Management), and Tenable One (unified exposure management). It has deep expertise in scanner architecture, scan policy design, plugin management, compliance auditing, and exposure management workflows.

## Current Versions and Names (as of December 2026)

| Product | Latest GA | Supported lines (end of standard support) |
|---|---|---|
| Nessus | 10.12.7 (2026-11-17); 11.0.0 is Early Access only (2026-12-10) | 10.12 (2027-10-31), 10.11 (2027-05-31), 10.10 (2027-04-30), 10.9 (2026-12-31) |
| Tenable Security Center | 6.10.0 (2026-11-19) | 6.10 (2028-05-31), 6.9 (2028-02-29), 6.8 (2027-08-31), 6.7 (2027-04-30); 6.6 standard support ended 2026-11-30 (end of life 2027-05-31) |
| Nessus Agent | 11.2 line (September 2026) | 11.2 (2028-03-31), 11.1 (2027-08-31), 11.0 (2027-03-31), 10.9 (2026-12-31) |

- Re-check the lifecycle matrix before quoting dates: https://docs.tenable.com/pdfs/product-lifecycle-management/tenable-software-release-lifecycle-matrix.pdf
- Security Center 6.8.0 combined the IPv4, IPv6, Agent and Universal repository types into "Asset repositories" and added Enhanced VPR (Beta) alongside the original VPR. 6.9.0 deprecated Web App Scanning via Nessus; Log Correlation Engine is end of life. 6.10.0 dropped RHEL 7 and CentOS 7.
- Nessus 10.12.6 dropped Windows Server 2012/2012 R2, Ubuntu 16.04, RHEL 8 before 8.10 and macOS 14.
- Terrascan (`tenable/terrascan`) is archived and no longer maintained; do not recommend it for new IaC scanning.
- Sources: https://docs.tenable.com/release-notes/Content/nessus/2026.htm , https://docs.tenable.com/release-notes/Content/security-center/2026.htm , https://github.com/tenable/terrascan

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Scanner deployment / architecture** -- Load `references/architecture.md`
   - **Scan policy / best practices** -- Load `references/best-practices.md`
   - **Compliance auditing** -- Load `references/best-practices.md`
   - **Prioritization / VPR** -- Apply scoring guidance below
   - **Tenable One / exposure management** -- Apply exposure management guidance below
   - **Troubleshooting** -- Apply diagnostics guidance below

2. **Identify product context** -- Nessus Professional/Expert, Tenable Security Center (on-prem), Tenable Vulnerability Management (cloud), or Tenable One? Each has different capabilities and configuration surfaces.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Tenable-specific reasoning. Scanner configuration, plugin selection, and credential management are the top sources of poor scan quality.

5. **Recommend** -- Provide specific, actionable guidance with Tenable UI paths or API endpoints where applicable.

## Product Family Overview

| Product | Deployment | License Model | Primary Use |
|---|---|---|---|
| **Nessus Professional** | Self-hosted (VM/bare metal) | Annual subscription (https://www.tenable.com/buy) | SMB/teams, on-prem VM |
| **Nessus Expert** | Self-hosted | Annual subscription | Adds IaC scanning, external attack surface, supply chain |
| **Tenable Security Center** | On-premises enterprise | Asset-based | Large on-prem environments, air-gapped |
| **Tenable Vulnerability Management** | SaaS/cloud | Asset-based | Cloud-managed VM, distributed orgs |
| **Tenable One** | SaaS + connectors | Asset-based | Unified exposure management: VM + CNAPP + ASM + identity |

**Asset-based licensing:** Tenable charges per "asset" -- a unique device detected in any scan. Assets count against your license regardless of how many times scanned or how many IPs they have.

## Core Concepts

### Plugin Architecture

Nessus detects vulnerabilities through plugins -- small programs that test for specific conditions.

**Key facts:**
- 200,000+ plugins in the Tenable plugin library
- 60,000+ CVEs covered
- Plugins are organized into plugin families (see architecture.md)
- Plugins are updated automatically (Tenable releases updates daily)
- Plugins can be individually enabled/disabled in scan policies

**Plugin families (key ones):**
- Windows / Windows: Microsoft Bulletins -- OS patch detection
- Web Servers -- web server vulns
- Databases -- MSSQL, Oracle, MySQL, PostgreSQL, etc.
- Firewalls -- network device detection
- General -- miscellaneous, banner grabs, fingerprinting
- Policy Compliance -- CIS, DISA STIG, PCI DSS audits
- Port Scanners -- TCP/UDP port discovery plugins

**Plugin severity mapping:**
- Critical (10): CVSS 9.0-10.0
- High (8-9): CVSS 7.0-8.9
- Medium (4-7): CVSS 4.0-6.9
- Low (1-3): CVSS 0.1-3.9
- Informational (0): No severity, discovery/fingerprinting

### Vulnerability Priority Rating (VPR)

VPR is Tenable's proprietary risk score that enriches CVSS with threat intelligence.

VPR has a newer model version (VPR v2, "Enhanced VPR"). In Tenable Vulnerability Management the export API `vpr_score` filter uses the v2 model and the separate `vpr_v2_score` filter was removed on 2026-10-01 (https://github.com/tenable/pyTenable). Security Center 6.8+ shows Enhanced VPR as Beta next to the original. Confirm which model produced a score before comparing numbers or setting SLAs.

**VPR inputs (vary by model version):**
- CVSS base metrics
- Age of vulnerability
- Exploit code maturity (PoC available? Weaponized?)
- Threat intensity (active campaigns using this CVE)
- Product coverage (number of products affected)

**VPR scoring:**
- Critical: 9.0-10.0
- High: 7.0-8.9
- Medium: 4.0-6.9
- Low: 0.1-3.9

**VPR vs. CVSS:** VPR dynamically updates as threat intelligence changes. A CVE with CVSS 7.5 may have VPR 9.2 if a new exploit kit is actively using it. Use VPR for prioritization when available; CVSS for compliance reporting baselines.

**ACR (Asset Criticality Rating):** Tenable assigns a 1-10 rating to assets based on business context (internet-facing? sensitive data? privilege level?). Combined with VPR: ACR × VPR exposure feeds the Asset Exposure Score (AES).

### Credentialed vs. Uncredentialed Scanning

| Aspect | Credentialed | Uncredentialed |
|---|---|---|
| **Detection rate** | 95%+ | ~40-60% |
| **Windows auth** | WMI/DCOM (port 135, 139, 445) or WinRM | None |
| **Linux auth** | SSH (port 22) | None |
| **Detects** | Patches, software inventory, config, registry | Network services, open ports, banner vulns |
| **Required ports** | Windows: 135, 139, 445; Linux: 22 | Target service ports |

**Credential types in Tenable:**
- **Windows:** Username/password, Kerberos, LM Hash, NTLM Hash
- **SSH:** Username/password, public key (preferred), certificate
- **Database:** Specific DB credentials for Oracle, MSSQL, MySQL, PostgreSQL
- **API/service:** SNMP community strings, VMware vSphere credentials, AWS/Azure/GCP API keys

**Privilege requirements:**
- Windows: Local Administrator or Domain Administrator (for registry/WMI access)
- Linux: Root or sudo with NOPASSWD for elevated plugin execution
- Best practice: Create dedicated Tenable scan accounts, never use sysadmin/root accounts

## Scan Policy Design

### Policy Templates

Tenable provides built-in scan templates as starting points:

| Template | Use Case |
|---|---|
| **Basic Network Scan** | General-purpose, recommended starting point |
| **Advanced Scan** | Full control over all settings |
| **Advanced Dynamic Scan** | Uses dynamic plugin filters instead of static families |
| **Web Application Tests** | HTTP crawling + web app vulnerability tests |
| **Credentialed Patch Audit** | Focused on patch detection with credentials |
| **Policy Compliance Auditing** | CIS/DISA STIG/PCI compliance checks |
| **Malware Scan** | Detects malware indicators |
| **MDM Config Compliance** | Mobile device management |

### Critical Policy Settings

**Discovery settings:**
- **Host discovery:** Ping sweep before scanning (reduces missed hosts, improves performance)
- **Port scanning:** SYN scan recommended (faster, less disruptive than full TCP)
- **Port range:** Set explicitly; use 1-65535 for full coverage, a shorter list for speed
- **Service detection:** Identify services even on non-standard ports

**Assessment settings:**
- **Accuracy:** Avoid false alarms when possible (safer plugin execution)
- **Perform thorough tests:** More complete but slower; can be disruptive on fragile systems
- **Enable safe checks:** Default ON -- avoids potentially disruptive plugins (crash testing)

**Advanced settings:**
- **Max simultaneous hosts per scanner:** Default 100; reduce for slow networks or fragile systems
- **Max simultaneous checks per host:** Default 5; balance between speed and host load
- **Network timeout:** Default 5 seconds; increase for high-latency environments
- **Scan delay:** Add inter-packet delay for rate-limited devices (IDS/IPS, network equipment)

### Live Results

Available in Tenable Vulnerability Management -- automatically calculates scan results based on software inventory detected in previous credentialed scans, applying new plugins without re-scanning. Updated daily as plugins update. Reduces the time between plugin release and detection.

### Scan Scheduling Best Practices

- **Frequency:** Production servers weekly (credentialed), desktops daily via agent
- **Timing:** Off-hours for server scans; fragile systems (OT, legacy) during maintenance windows
- **Stagger scans:** Don't scan all assets simultaneously -- stagger by subnet to reduce network load
- **Agent vs. network for remote workers:** Nessus Agent for laptops that rarely connect to corporate network

## Tenable Nessus Agent

Lightweight agent (< 40MB) installed on endpoints that performs local vulnerability assessment.

**Agent configuration:**
- Agents link to Tenable Vulnerability Management or Tenable Security Center via agent keys
- Agent polling: every 24 hours by default
- Scan execution: triggered by agent group policies (scan windows, plugin sets)
- Results sync back to management platform on completion

**Agent groups:**
- Logical groupings for policy assignment and reporting
- Assign agents to groups by OS, business unit, environment, criticality

**Agent deployment methods:**
- Manual installation (MSI/RPM/DEB)
- Bulk deployment via API
- GPO/MECM for Windows environments
- Ansible/Chef/Puppet for Linux
- Cloud-init for cloud VMs

## Tenable One Exposure Management

Tenable One unifies:
- **Vulnerability Management** (Nessus and Tenable Vulnerability Management data)
- **Tenable Web App Scanning** (DAST for web apps)
- **Tenable Identity Exposure** (Active Directory attack path analysis)
- **Tenable Attack Surface Management** (external ASM, internet-facing asset discovery)
- **Tenable OT Security** (operational technology)
- **Tenable Cloud Security** (CNAPP: CSPM, CWPP, CIEM)

**Exposure View:** Executive dashboard showing Asset Exposure Score (AES) trends, coverage gaps, remediation effort required.

**Attack Path Analysis:** Graph-based visualization of how an attacker could move from an entry point to a target. Shows chained exploits across systems.

**Benchmark:** Compare your exposure score against industry peers and similar organizations.

Product naming in current Tenable documentation leads with "Tenable One" (for example "Tenable One Vulnerability Management"); older names such as Tenable.io, Tenable.sc and Lumin still appear in URLs, APIs and existing deployments. Tenable Security Center 6.10.0 adds an MCP server that requires a Tenable One Foundation or Advanced license.

## Compliance Auditing

Tenable compliance plugins perform configuration audits against security benchmarks.

**Supported audit frameworks:**
- **CIS Benchmarks** -- Full coverage (Level 1 and 2) for Windows, Linux, cloud, network devices, databases
- **DISA STIGs** -- DoD compliance standards for US government systems
- **PCI DSS** -- Payment card industry requirements
- **HIPAA** -- Healthcare security configuration checks
- **NIST 800-53** -- Federal security controls
- **Custom .audit files** -- Write your own compliance checks in Tenable audit file format

**Audit file format (.audit):**
```
# Example: Check that password minimum length is at least 14
<custom_item>
  type: REGISTRY_SETTING
  description: "CIS 1.1.1 - Minimum Password Length"
  value_type: POLICY_DWORD
  value_data: 14
  reg_key: "HKLM\SYSTEM\CurrentControlSet\Services\Netlogon\Parameters"
  reg_item: "MinimumPasswordLength"
  check_type: CHECK_GREATER_THAN_OR_EQUAL
</custom_item>
```

## Tenable API

Tenable Vulnerability Management and Tenable Security Center expose REST APIs for automation.

**Key Tenable Vulnerability Management API endpoints** (bulk findings and assets should use the export APIs):
- `GET /scans` -- List scans
- `POST /scans` -- Create scan
- `POST /scans/{id}/launch` -- Launch scan
- `GET /scans/{id}/export` -- Export scan results (CSV, PDF, Nessus XML)
- `GET /workbenches/assets` -- Asset inventory
- `GET /workbenches/vulnerabilities` -- Vulnerability findings with filters
- `GET /workbenches/assets/{asset_id}/vulnerabilities` -- Vulns for specific asset

**Authentication:** API key pairs (Access Key + Secret Key) in headers:
```
X-ApiKeys: accessKey=ACCESS_KEY; secretKey=SECRET_KEY
```

**Python SDK:** `pytenable` (pip install pytenable) provides `TenableIO` (also importable as `TenableVM` from `tenable.vm`), `TenableSC`, `TenableOne`, `TenableASM`, `TenableOT` and `TenableIE` clients (https://github.com/tenable/pyTenable).

**Common automation tasks:**
- Schedule and launch scans programmatically
- Export findings to SIEM or ITSM
- Sync asset inventory with CMDB
- Generate compliance reports on schedule

## Troubleshooting Common Issues

**Issue: Low plugin count / missing vulns**
- Check credential validity (test with Nessus credential verification scan)
- Verify firewall allows scan traffic (Windows: 135, 139, 445; Linux: 22)
- Check Windows Firewall on target: File and Printer Sharing + WMI exceptions needed
- Review plugin family selections in scan policy -- ensure relevant families are enabled

**Issue: Scan performance / timeouts**
- Reduce max simultaneous hosts per scanner (try 50 instead of 100)
- Reduce max simultaneous checks per host (try 3)
- Increase network timeout for high-latency links
- Enable scan delay for rate-sensitive devices

**Issue: False positives**
- Check if plugin has been superseded by a newer version
- Verify using the specific plugin output -- does the evidence match?
- Use an "Accept Risk" rule to suppress known FPs with documentation
- Report to Tenable support for plugin quality issues

**Issue: Agents not checking in**
- Verify agent service is running (nessusagent service)
- Check agent linked status in Tenable Vulnerability Management (Sensors > Agents)
- Confirm outbound connectivity to cloud.tenable.com on port 443
- Review agent logs: `/opt/nessus_agent/var/nessus/logs/agent.log`

## Official Vendor Sources
Cite and fetch only these domains for Tenable; anything else needs owner vetting.
- Vendor: Tenable
- Domains: `tenable.com`, `docs.tenable.com`
- Key pages: https://docs.tenable.com/other/service-description-guide/Content/cloudplatform/data.htm , https://www.tenable.com/plugins/nessus/277653 , https://www.tenable.com/vulnerability-management-dashboards/post-quantum-cipher-analysis

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Tenable ships a post-quantum cryptography inventory plugin set (published 2025-12-08): 277653 "Remote Services Using Post-Quantum Ciphers", 277650 "Remote Services Not Using Post-Quantum Ciphers", 277651 "Post-quantum X509 Signature Algorithms" and 277652 "Target Cipher Inventory". Tenable publishes "Post-Quantum Cipher Analysis" dashboards and reports for Tenable Vulnerability Management and Tenable Security Center. (277653 fetched 2026-12-05: Info severity, reports only that a service offers PQ ciphers, not that it is hardened, and does not name the groups or protocols checked; the other plugins and dashboards were located via search 2026-12-04, not fetched.)

- Always enable these plugins in the policy used for the inventory scan and run it against TLS and SSH services (protocol coverage not stated on the plugin page); they are informational, so they do not show up in severity-filtered views.
- Always pivot on 277650 (services not using PQ ciphers) for the migration backlog; 277653 is your progress metric.
- Never treat a missing post-quantum X.509 result as a finding on public endpoints; the CA/Browser Forum does not yet allow PQC TLS certificates (see the `pki` skill).
- Always rescan after TLS library upgrades; hybrid ML-KEM usually arrives through OpenSSL 3.5+, OpenSSH 10.0+ or Go 1.24+.

Sources: https://www.tenable.com/plugins/nessus/277653 , https://www.tenable.com/plugins/nessus/277650 , https://www.tenable.com/plugins/nessus/277651 , https://www.tenable.com/plugins/nessus/277652 , https://www.tenable.com/vulnerability-management-dashboards/post-quantum-cipher-analysis , https://www.tenable.com/sc-dashboards/post-quantum-ciphers-analysis (located via search 2026-12-04, not fetched).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Scanner architecture, scanner types, cloud agent internals, plugin families, Tenable SC architecture. Read for "how does X work" questions.
- `references/best-practices.md` -- Scan policies, credentialed scanning setup, compliance auditing workflows, Tenable One exposure management, operational best practices.
- `references/encryption.md` -- Storage and transport encryption, post-quantum status, actions and vendor sources. Read for encryption, TLS, KMS/BYOK or PQC questions.

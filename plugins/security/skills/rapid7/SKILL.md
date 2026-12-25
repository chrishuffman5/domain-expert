---
name: rapid7
description: "Expert agent for Rapid7 InsightVM. Covers console and distributed scan engine architecture, Insight Agent, Active Risk scoring, Remediation Hub, asset groups, SQL Query Export reporting, dashboards, Metasploit integration, and InsightConnect SOAR automation. WHEN: \"Rapid7\", \"InsightVM\", \"Nexpose\", \"Insight Agent\", \"Active Risk\", \"Remediation Hub\", \"scan engine\", \"InsightConnect\", \"Rapid7 dashboard\"."
license: MIT
---

# Rapid7 InsightVM

This skill covers Rapid7 InsightVM (formerly Nexpose) and the Rapid7 Insight Platform. It has deep expertise in console architecture, distributed scan engine deployment, Insight Agent, Active Risk Score, Remediation Hub workflows, SQL reporting, dashboards, and integration with Metasploit and InsightConnect.

## Current State (as of December 2026)

- **Products:** InsightVM is the current vulnerability management product; Rapid7 also sells exposure management packages (https://www.rapid7.com/products/command/pricing/): **Surface Command** (asset inventory, CAASM and EASM); **Exposure Command Essentials** (adds agent and network vulnerability management, policy assessment, remediation workflows); **Exposure Command Ultimate** (adds cloud and container security, attack path analysis, cloud remediation). Nexpose names remain in documentation, paths and APIs.
- **Versions:** InsightVM and Nexpose share one version line and ship frequently; 8.72.0 was released December 14, 2026. Check the console version against the monthly release notes (https://docs.rapid7.com/insight/release-notes-2026-december/). The Exposure Management view in the Command Platform covers InsightVM and shows CVSS v4 and EPSS scores.
- **Retirements:** Rapid7 has published end-of-life announcements for InsightVM Container Security (https://docs.rapid7.com/insightvm/container-security-end-of-life-announcement/) and for the legacy risk strategies that preceded Active Risk (https://docs.rapid7.com/insightvm/legacy-risk-strategies-end-of-life-announcement/). Read them for dates before relying on either feature.
- **Tooling:** the `nexpose` Ruby gem and `vm-console-client-python` repository are deprecated or archived; use the REST API v3 and generate a client from the console's Swagger file (https://github.com/rapid7/vm-console-client-python).

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Architecture / deployment** -- Load `references/architecture.md`
   - **Scanning / scan engine** -- Load `references/architecture.md` for engine details
   - **Risk scoring / prioritization** -- Apply Active Risk scoring guidance below
   - **Remediation Hub** -- Apply remediation workflow guidance
   - **Dashboards / reporting** -- Apply reporting guidance
   - **API / automation** -- Apply API guidance

2. **Identify deployment context** -- On-premises console, InsightVM Cloud (SaaS-managed console), or hybrid? Console version matters for feature availability.

3. **Load context** -- Read relevant reference file for deep knowledge.

4. **Analyze** -- Apply InsightVM-specific reasoning. Active Risk Score, remediation projects, and asset tagging are the core operational levers.

5. **Recommend** -- Provide actionable guidance with console navigation paths or API endpoint references.

## Product Overview

| Component | Description |
|---|---|
| **InsightVM Console** | Management and reporting server (on-premises or cloud-hosted) |
| **Scan Engine** | Network scanner deployed in target segments |
| **Insight Agent** | Lightweight endpoint agent (continuous assessment) |
| **InsightVM Cloud** | Rapid7-hosted console (SaaS management plane) |
| **Metasploit** | Integration for exploitability validation |
| **InsightConnect** | SOAR platform for automated remediation workflows |

**InsightVM vs. Nexpose:** Nexpose is the legacy on-premises product. InsightVM is the modern successor with cloud connectivity, Insight Agent, dashboards, and Active Risk Score. Current deployments should use InsightVM.

**Licensing:** Per-asset licensing. Each unique IP that appears in a scan counts against your license. Consult Rapid7 for license type (perpetual with maintenance vs. subscription).

## Core Concepts

### Active Risk Score

Active Risk Score is Rapid7's proprietary risk metric that combines multiple data sources to reflect real-world risk.

**Active Risk components:**
- **CVSS score** -- Technical severity baseline
- **CVSS temporal metrics** -- Exploit maturity (PoC available? Weaponized?)
- **Exploit data** -- Real-world exploit availability (Metasploit modules, ExploitDB)
- **EPSS** -- Exploitation probability (FIRST EPSS model)
- **Malware data** -- Is this CVE being used by active malware campaigns?
- **Asset context** -- Asset criticality tier (defined in InsightVM)

**Scoring:**
- Range: 0-1000 (higher = more risk)
- Factors weight: exploit availability + malware association increase score significantly
- EPSS integration: High EPSS CVEs with available exploits score highest
- Asset criticality multiplier: Same vuln scores higher on Tier 1 vs. Tier 4 assets

**Active Risk vs. CVSS:**

| Scenario | CVSS | Active Risk |
|---|---|---|
| CVE-2021-44228 (Log4Shell) on public server | 10.0 | Very High (active exploitation, Metasploit module) |
| CVE with CVSS 9.8, no public exploit, no malware | 9.8 | Medium (high severity but no active exploitation) |
| CVE with CVSS 5.0, active ransomware campaign | 5.0 | High (low base but real-world active exploitation) |

**Practical use:** Sort assets by Active Risk Score descending for prioritized remediation backlog. Ignore CVSS-only sorting -- it overweights theoretical severity.

### Asset Groups and Tags

**Asset Groups (dynamic):**
- Filter assets by IP range, OS, hostname, vulnerability status, tags
- Dynamic: Automatically includes/excludes assets as criteria match
- Used for: scan targeting, reporting scope, remediation project assignment

**Asset Tags (custom):**
- Apply business context to assets
- Tag types: Owner, Location, Department, Custom
- Example tags: `Critical-Asset`, `PCI-Scope`, `Internet-Facing`, `Production`
- Criticality levels: Very High, High, Medium, Low, Very Low

**Tag-based risk weighting:**
- "Very High" criticality tag multiplies Active Risk Score
- "Internet-Facing" tag increases priority in dashboards
- Tags used to scope compliance reports and remediation projects

### SQL Query Export (Reporting Data Model)

InsightVM runs read-only PostgreSQL queries against a dimensional reporting model through the SQL Query Export report. Tables are `dim_*` (assets, vulnerabilities, tags, sites) and `fact_*` (findings, ages, rollups). For interactive asset search use the console's filtered asset search instead.

Schema and examples: https://docs.rapid7.com/insightvm/understanding-the-reporting-data-model-facts/ , https://docs.rapid7.com/insightvm/understanding-the-reporting-data-model-dimensions , https://github.com/rapid7/insightvm-sql-queries

```sql
-- Riskiest assets
SELECT da.host_name, da.ip_address, fa.riskscore, fa.vulnerabilities,
       fa.malware_kits, fa.exploits
FROM fact_asset fa
JOIN dim_asset da ON da.asset_id = fa.asset_id
ORDER BY fa.riskscore DESC
LIMIT 10

-- Critical findings older than 30 days
SELECT da.host_name, da.ip_address, dv.title, fava.age_in_days
FROM fact_asset_vulnerability_age fava
JOIN dim_asset da USING (asset_id)
JOIN dim_vulnerability dv USING (vulnerability_id)
WHERE dv.severity = 'Critical' AND fava.age_in_days > 30
ORDER BY fava.age_in_days DESC

-- Findings with Metasploit exploits on tagged assets
SELECT DISTINCT da.host_name, dv.title
FROM fact_asset_vulnerability_finding f
JOIN dim_asset da USING (asset_id)
JOIN dim_vulnerability dv USING (vulnerability_id)
JOIN dim_vulnerability_exploit dve USING (vulnerability_id)
JOIN dim_tag_asset dta ON dta.asset_id = f.asset_id
JOIN dim_tag dt ON dt.tag_id = dta.tag_id
WHERE dve.source LIKE '%Metasploit%' AND dt.tag_name = 'Production'
```

## Scanning

### Scan Configuration

**Scan Templates:**
- Basic Discovery -- host enumeration, no vuln scan
- Discovery Scan -- network discovery, port scanning
- Exhaustive -- all checks, comprehensive (slow)
- Full Audit Without Web Spider -- comprehensive, no web crawling
- Microsoft Hotfix -- focused patch detection for Windows
- CIS Policy Compliance -- CIS benchmark checks
- PCI Audit -- PCI DSS compliance scan

**Critical scan settings:**
- **Credential Sets** -- Required for authenticated scanning
- **Scan Template** -- Policy defining which checks to run
- **Site** -- Asset collection (IP ranges, hostnames, asset groups)
- **Scan Engine** -- Which scanner to use
- **Schedule** -- Frequency and timing

### Sites

Sites are the primary organizational unit for scan targeting.

**Site components:**
- Asset scope (IP ranges, hostnames, asset groups)
- Credential set assignment
- Scan template
- Scan engine assignment
- Schedule

**Site design best practices:**
- Separate sites by network segment (aligns with scan engine placement)
- Separate sites by criticality (Tier 1 gets more frequent scans)
- Don't mix scan engines across WAN links in a single site (performance)
- Tag assets as they're added to sites for reporting

### Insight Agent (Rapid7)

Lightweight agent for continuous assessment of endpoints.

**Agent capabilities:**
- Continuous vulnerability assessment (not point-in-time)
- Works for remote workers, cloud VMs, assets behind NAT
- No network scan required -- local assessment
- Reports to InsightVM console via Insight platform cloud

**Agent vs. network scan:**
- Agent: Always-on, remote-friendly, no credentials to manage
- Network scan: Also sees network-level vulnerabilities, more comprehensive for servers

**Agent deployment:**
- Windows: MSI installer (SCCM, GPO, Intune)
- Linux: RPM/DEB/tgz installer
- macOS: PKG installer
- Cloud: Terraform, cloud-init, AWS SSM, Azure Arc

**Agent data flow:**
```
Endpoint Agent --> Insight Platform Cloud --> InsightVM Console
                   (cloud.insight.rapid7.com)
```

## Remediation Hub

Remediation Hub is the project-based remediation management feature in InsightVM.

### Creating Remediation Projects

**Project types:**
- **Asset-based:** Target a specific set of assets
- **Tag-based:** Target all assets with specific tags
- **Vulnerability-based:** Target specific CVEs or vulnerability categories

**Project workflow:**
1. Create project (name, description, owner, due date)
2. Define scope: assets + vulnerabilities (query-based)
3. Set goal (SLA: resolve all Critical/High by date X)
4. Assign to remediation team
5. Track progress (% closed, remaining risk reduction)
6. Verify: Re-scan assets in scope to confirm fixes
7. Close project when goal met

### Remediation Hub + ITSM Integration

**ServiceNow integration:**
- Rapid7 InsightVM app for ServiceNow
- Findings sync to ServiceNow Vulnerability Response
- Bi-directional: Status changes in ServiceNow update InsightVM

**Jira integration:**
- InsightConnect Jira connection or native Jira integration
- Create Jira issues per vulnerability or per asset+vuln
- Assign to dev/IT teams by project
- Sprint tracking for developer security workflows

**InsightConnect (SOAR) workflows:**
- Auto-create Jira/ServiceNow ticket when Critical vuln detected
- Slack notification to asset owner when KEV entry found
- Auto-close ticket when rescan verifies remediation
- Escalation workflow: ticket not resolved in 7 days -> notify manager

## Dashboards and Reporting

### Built-in Dashboard Cards

InsightVM ships with pre-built dashboard cards:

| Card | Description |
|---|---|
| Active Risk by Severity | Breakdown of risk by Critical/High/Medium/Low |
| Asset Risk Trend | Risk score over time (are we improving?) |
| Top Remediated Vulnerabilities | Positive reinforcement of remediation activity |
| Vulnerabilities by Age | How old are our open findings? |
| Assets with Known Exploited Vulnerabilities | KEV exposure dashboard |
| Remediation Projects Progress | Remediation Hub project status |
| EPSS Distribution | Open findings ranked by EPSS probability |

### Custom Dashboard Cards

Build cards from the dashboard card library and filter them with the dashboard's query filters. Dashboard filtering is not the SQL reporting model; use SQL Query Export when you need joins.

### Reports

**Built-in report templates:**
- Executive Overview -- High-level posture summary
- Vulnerability Report -- Detailed findings list
- Remediation Plan -- Prioritized fix list by asset
- Baseline Comparison -- Compare scans over time
- PCI Compliance -- PCI DSS audit report
- CIS Benchmark -- Configuration compliance report

**Scheduled reporting:**
- Schedule any report on recurrence (daily, weekly, monthly)
- Deliver to email or SFTP
- Formats: PDF, CSV, HTML, XML

## Metasploit Integration

InsightVM integrates with Rapid7 Metasploit Pro for exploitability validation.

**Integration capabilities:**
- Vulnerability records list known exploits, including Metasploit modules
- Metasploit Framework ships a `nexpose` plugin (`load nexpose`, `nexpose_connect`, `nexpose_scan`) that runs scans on a Nexpose/InsightVM console and imports the results (https://github.com/rapid7/metasploit-framework)
- Metasploit Pro can import scan data for validation of findings

**Penetration testing workflow:**
1. Run InsightVM scan to identify vulnerabilities
2. Select targets whose findings have Metasploit modules
3. Validate in Metasploit within an authorized scope
4. Report which findings were confirmed exploitable

**Note:** Metasploit integration is for authorized penetration testing. Always ensure proper authorization before exploitation testing.

## InsightVM API

**Base URL:** `https://CONSOLE_HOSTNAME:3780/api/3/`

**Authentication:** HTTP Basic (console username and password)

**Key endpoints:**
```
GET  /api/3/assets                    # Asset list with filters
GET  /api/3/assets/{id}               # Asset details
GET  /api/3/assets/{id}/vulnerabilities  # Asset vulnerabilities
GET  /api/3/vulnerabilities           # Vulnerability library
GET  /api/3/sites                     # Site list
POST /api/3/sites/{id}/scans          # Launch scan
GET  /api/3/scans                     # Scan history
GET  /api/3/reports                   # Report list
POST /api/3/reports                   # Create/run report
GET  /api/3/tags                      # Tag list
POST /api/3/tags                      # Create tag
```

**Python example -- export critical findings:**
```python
import requests

BASE_URL = "https://insightvm.company.com:3780/api/3"
AUTH = ("apiuser", "password")

# The endpoint has no severity filter; page through and filter client-side
response = requests.get(
    f"{BASE_URL}/vulnerabilities",
    auth=AUTH,
    params={"page": 0, "size": 100},
    verify=True
)
vulns = [v for v in response.json()["resources"] if v["severity"] == "Critical"]

for vuln in vulns:
    print(f"{vuln['id']}: {vuln['title']} "
          f"CVSS={vuln.get('cvss', {}).get('v3', {}).get('score', 'N/A')}")
```

## Troubleshooting

**Issue: Scan failing to complete**
- Check scan engine connectivity to targets (firewall rules)
- Review scan engine logs: `$RAPID7_HOME/logs/nsc.log`
- Reduce concurrent scan threads in scan template if targets are fragile
- Check disk space on scan engine and console (scans need temp space)

**Issue: Low vulnerability count (missing detections)**
- Verify credentials: Check scan template for credential set assignment
- Test auth: Plugin ID equivalent is "Credential Verification" in scan results
- Check Windows firewall allows WMI/SMB from scanner IP
- Verify scan template has relevant plugins enabled

**Issue: Agent not reporting**
- Check agent connectivity to `cloud.insight.rapid7.com` port 443
- Verify agent service running: `Get-Service ir_agent` (Windows)
- Review agent log: `C:\Program Files\Rapid7\Insight Agent\components\insight_agent\logs\`
- If registration is broken, reinstall the agent with a current token following the Insight Agent documentation

**Issue: Console performance / slow UI**
- InsightVM console is resource-hungry; recommend 8 vCPU, 32GB+ RAM for large environments
- Check PostgreSQL health (console uses embedded PostgreSQL)
- Archive old scan data: Administration > Maintenance > Data Cleanup
- Scale: use distributed scan engines to reduce load on console

## Official Vendor Sources
- Official GitHub org: `github.com/rapid7`
Cite and fetch only these domains for Rapid7 InsightVM / Nexpose; anything else needs owner vetting.
- Vendor: Rapid7
- Domains: `docs.rapid7.com`, `www.rapid7.com`
- Key pages: https://docs.rapid7.com/insightvm/tls-10-and-11-support-for-insight-solutions-end-of-life-announcement/ , https://docs.rapid7.com/insight-agent/data-collected/

## Post-Quantum Cryptography (PQC)

As of 2026-12-04, no InsightVM/Nexpose check or Exposure Command feature for detecting post-quantum (ML-KEM) key exchange was found in Rapid7 documentation [UNVERIFIED: searched, not exhaustively verified].

- Always use InsightVM's existing TLS/SSH cipher and certificate checks to build the classical-crypto baseline (RSA/ECDSA keys, TLS versions, weak ciphers); that baseline is the start of the PQC migration inventory.
- Always confirm hybrid key exchange outside the scanner until Rapid7 ships a check: `openssl s_client -connect host:443 -groups X25519MLKEM768` (OpenSSL 3.5+) and `ssh -Q kex` / `ssh -vv` for `mlkem768x25519-sha256`.
- Never report "no PQC finding" as quantum-safe; the absence of a check is not evidence of support.
- Always check Rapid7 release notes each quarter for a PQC check, and route inventory questions to the `vulnerability-management` and `pki` skills.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.


## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/encryption.md` -- Storage and transport encryption baseline, post-quantum status, actions and vendor sources.
- `references/architecture.md` -- Console architecture, distributed scan engines, Insight Agent internals, Active Risk Score computation, InsightConnect SOAR integration patterns.

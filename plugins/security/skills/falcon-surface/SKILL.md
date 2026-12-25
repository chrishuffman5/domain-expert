---
name: falcon-surface
description: "Expert agent for CrowdStrike Falcon Surface EASM. Covers internet asset discovery, exposure scoring, CrowdStrike Falcon platform integration, EDR-to-EASM correlation, and attack surface reduction workflows. WHEN: \"Falcon Surface\", \"CrowdStrike EASM\", \"CrowdStrike attack surface\", \"Falcon Surface exposure\", \"external attack surface CrowdStrike\"."
license: MIT
---

# CrowdStrike Falcon Surface

This skill covers CrowdStrike Falcon Surface (formerly Reposify), CrowdStrike's external attack surface management (EASM) capability. It covers internet asset discovery, exposure scoring, integration with the CrowdStrike Falcon platform, EDR-to-EASM correlation, and attack surface reduction workflows.

## Current State (as of December 2026)

CrowdStrike's current data sheet delivers EASM as part of **Falcon Exposure Management** and does not use the Falcon Surface name. Treat "Falcon Surface" as the earlier product name: use Exposure Management when talking about licensing, console areas and the API, and confirm with the customer which subscription they hold.

## How to Approach Tasks

1. **Classify** the request:
   - **Asset discovery / onboarding** -- Seed data, initial discovery, attribution
   - **Exposure analysis** -- Exposure scoring, risky services, open ports
   - **CrowdStrike integration** -- Falcon platform correlation, EDR data
   - **Remediation workflow** -- Closing exposures, ticketing integration
   - **Monitoring / alerts** -- New asset alerts, exposure change notifications

2. **Apply CrowdStrike ecosystem context** -- Falcon Surface's key differentiator is correlation with CrowdStrike endpoint data. Organizations already using Falcon EDR get additional context: "This internet-exposed server is ALSO running outdated CrowdStrike sensor version and has active threat detections."

## Product Overview

**EASM in Falcon Exposure Management:** internet-facing asset discovery and exposure tracking inside the Falcon platform. Internet Exposure Identification links internet-facing assets to internal systems.

**Key differentiators:**
- Native integration with Falcon platform (same console as EDR, threat intelligence, exposure management)
- Correlation of EASM findings with endpoint sensor data (EDR + ASM convergence)
- CrowdStrike threat intelligence enrichment -- known attack patterns against exposed technologies
- Falcon Exposure Management: broader than ASM alone, maps EASM to internal exposure

**Deployment:** SaaS, no infrastructure to deploy. Onboard via domain/IP seeds.

## Asset Discovery

### Onboarding / Seed Configuration

1. Log in to Falcon console
2. Navigate to: Exposure Management > Attack Surface Management
3. Add seeds:
   - Primary domains (company.com, company.net)
   - IP ranges (owned IP blocks, cloud-assigned ranges)
   - Company names and subsidiaries
   - Acquisition entities

### Discovery Process

CrowdStrike describes the discovery as continuous, real-time internet mapping that covers internet-facing assets, shadow IT, unknown exposures and external attack paths. Do not promise a particular collection method (certificate transparency, DNS brute force, third-party scan feeds) without vendor documentation for it.

### Attribution Confidence

Each asset carries a `confidence` field. Review low-confidence assets before acting on them, and use the triage fields (`triage.status`, `triage.assigned_to`, `triage.action`) to record the decision.

## Exposure Analysis

### Exposure Score

Each asset receives an exposure score based on:
- Services running (RDP, SSH, Telnet, database ports -- high risk if exposed)
- Software versions (is this running EOL software?)
- TLS/SSL configuration (expired cert, weak cipher, self-signed)
- CVEs on detected software/versions
- CrowdStrike threat intelligence: Is this technology actively targeted?

### High-Risk Exposure Categories

| Exposure Type | Risk | Action |
|---|---|---|
| RDP exposed (port 3389) | Critical | Close immediately or put behind VPN/Bastion |
| SSH exposed (port 22) | High | Restrict to known IPs; enforce key auth |
| Database ports exposed (3306, 5432, 1433, 27017) | Critical | Move behind firewall |
| Telnet/FTP (23/21) | Critical | Disable; replace with SSH/SFTP |
| Expired SSL certificates | High | Renew immediately |
| Self-signed certificates | Medium | Replace with trusted CA cert |
| Admin panels exposed (phpmyadmin, Jenkins, etc.) | Critical | Restrict or disable |
| S3 buckets publicly accessible | High-Critical | Enable Block Public Access |
| Development environments | High | Shut down or restrict to VPN |

## CrowdStrike Falcon Platform Integration

### EDR + ASM Correlation

Falcon Surface correlates with Falcon EDR data:

**Correlation use cases:**
- "This internet-exposed host: Does it have a Falcon sensor? What version?"
- "Host A is externally exposed AND has active detections in Falcon Insight"
- "This exposed web server has a critical finding in Falcon Discover (unmanaged asset)"
- "Alert: New external exposure detected on host that has a high-severity active detection"

**Falcon Exposure Management:**
The broader exposure management context in CrowdStrike:
- External exposure (Falcon Surface / EASM)
- Internal exposure (CVEs on Falcon-protected endpoints)
- Identity exposure (compromised credentials, Falcon Identity Protection)
- Combines for holistic "What is our actual exposure to a real attacker?"

### Threat Intelligence Enrichment

CrowdStrike Adversary Intelligence enriches EASM findings:
- "Subdomain dev.company.com is running Apache 2.4.49 -- CVE-2021-41773 (actively exploited by eCrime actors)"
- Known threat actor TTPs mapped to discovered technologies
- "4 active threat groups are known to exploit exposed Jenkins instances"

## Remediation Workflows

### Remediation Tracking in Falcon Surface

1. Navigate to: Exposure Management > Attack Surface Management > Findings
2. Filter by: Severity (Critical/High/Medium/Low), Asset type, Service type
3. Assign finding to team/owner
4. Set due date per SLA
5. Mark remediated when exposure closed
6. Automated verification: Falcon Surface re-scans on schedule; finding auto-closes when exposure gone

### Integration with CrowdStrike Ticketing

- ServiceNow integration: Auto-create incidents for Critical exposures
- Jira integration: Create tickets for dev team-owned exposures
- Falcon Fusion (SOAR): Automate workflows:
  - New Critical exposure detected → Create ServiceNow ticket + Slack alert
  - Exposure open > 7 days → Escalate to manager notification
  - Exposure on asset with active threat detection → PagerDuty alert

## Monitoring and Alerting

### Alert Types

- **New asset discovered:** Internet asset attributed to org appears for first time
- **New exposure on monitored asset:** Open port/service appeared where none was before
- **Exposure change:** SSL cert expired, TLS downgrade, new service
- **Vulnerability on exposed service:** CVE detected on internet-facing technology
- **Shadow IT:** Asset discovered with no corresponding CMDB entry

### Notification Channels

- Falcon console alerts and notification feeds
- Email notifications (configurable per alert type and severity)
- ServiceNow, Jira, Slack via Falcon Fusion automation
- API webhooks for custom SIEM/SOAR integration

## API

External assets are read through the Exposure Management service collection of the Falcon API (`/fem/...` endpoints; FalconPy `ExposureManagement`):

```python
from falconpy import ExposureManagement

falcon = ExposureManagement(
    client_id="YOUR_CLIENT_ID",
    client_secret="YOUR_CLIENT_SECRET"
)

response = falcon.query_external_assets(
    filter="asset_type:'ip'+last_seen:>'now-7d'",
    limit=100
)
ids = response["body"]["resources"]
if ids:
    details = falcon.get_external_assets(ids=ids)  # max 100 IDs per call
    print(details["body"]["resources"])
```

Useful filter fields: `asset_type`, `confidence`, `criticality`, `internet_exposure`, `ip.services.port`, `dns_domain.fqdn`, `ip.aid` (the Falcon sensor ID, for EDR correlation), `triage.status`.

## Official Vendor Sources
Cite and fetch only these domains for Falcon Surface; anything else needs owner vetting.
- Vendor: CrowdStrike
- Domains: `crowdstrike.com`, `www.crowdstrike.com`, `trust.crowdstrike.com`, `github.com/CrowdStrike`
- Current product sources (December 2026): https://www.crowdstrike.com/content/dam/crowdstrike/marketing/en-us/documents/pdfs/data-sheets/falcon-exposure-management-data-sheet.pdf, https://github.com/CrowdStrike/falconpy
- Key pages: https://crowdstrike.com/products/security-and-it-operations/falcon-surface/faq, https://www.crowdstrike.com/en-us/resources/data-sheets/falcon-surface/, https://trust.crowdstrike.com/

## Post-Quantum Cryptography (PQC)

As of 2026-12, no PQC support or roadmap was found on crowdstrike.com or trust.crowdstrike.com (checked 2026-12-05) [UNVERIFIED: absence only; Falcon console docs are behind login]. Falcon Surface is an external attack surface management (EASM) scanner and holds no customer crypto, so its PQC role is discovery: it finds internet-facing TLS services and certificates (see the TLS/SSL exposure checks above).

- Always export the TLS/certificate findings as a starting inventory of public endpoints that need hybrid ML-KEM. Prioritise long-lived data channels: VPN portals, APIs and file transfer.
- Never read "no weak cipher finding" as "quantum-safe". Whether Falcon Surface reports the negotiated key-exchange group (for example X25519MLKEM768) is not documented [UNVERIFIED]. Confirm it per host with `openssl s_client -connect host:443 -groups X25519MLKEM768 -tls1_3` (OpenSSL 3.5+).
- See the `pki` skill for certificate migration and the `crowdstrike` skill for internal (sensor-based) inventory.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

---
name: xpanse
description: "Expert agent for Palo Alto Cortex Xpanse EASM. Covers internet-wide scanning, exposure prioritization, automated remediation via XSOAR/Cortex, Xpanse API, and integration with Cortex XDR and Cortex Cloud. WHEN: \"Xpanse\", \"Cortex Xpanse\", \"Palo Alto EASM\", \"Xpanse attack surface\", \"internet scanning Palo Alto\", \"Xpanse automated remediation\"."
license: MIT
---

# Palo Alto Cortex Xpanse

This skill covers Palo Alto Networks Cortex Xpanse (formerly Expanse). It has expertise in Xpanse's internet-wide scanning approach, exposure discovery and prioritization, automated remediation via Cortex XSOAR, integration with Cortex XDR and cloud security, and the Xpanse API.

## Product and Packaging (as of December 2026)

- The standalone product is **Cortex Xpanse Expander** (content calls it Active ASM or Expander 2.x). Release 2.14 is dated July 2026.
- **Xpanse Assess** (self-assessment SKU) reached end of sale on 2023-12-13; Expander is the named replacement.
- Attack surface management content is also published for other Cortex tenants as the "Cortex Attack Surface Management" pack. Confirm which licence or add-on the customer holds before promising a feature (see the Xpanse licenses page).
- The old `ExpanseV2` XSOAR pack is deprecated; use the `Cortex Xpanse` pack.

## How to Approach Tasks

1. **Classify** the request:
   - **Asset discovery / onboarding** -- Seed setup, discovery tuning, attribution
   - **Exposure analysis** -- Attack surface overview, risky exposures, prioritization
   - **Automated remediation** -- XSOAR playbooks, Cortex integration
   - **API / integration** -- Xpanse API, SIEM export, third-party ITSM
   - **Cortex platform convergence** -- XDR, Xpanse and cloud security unified view

2. **Apply Palo Alto ecosystem context** -- Xpanse integrates deeply with Cortex XDR (endpoint), Cortex XSOAR (SOAR), and Cortex Cloud / Prisma Cloud (cloud security). Organizations on the Palo Alto platform get correlated external + internal exposure context.

## Product Overview

**Cortex Xpanse:** Palo Alto's EASM platform -- discovers and monitors internet-facing attack surface at scale.

**What differentiates Xpanse:**
- Conducts its own internet-wide scanning (doesn't just rely on third-party data -- Xpanse scans the entire internet continuously)
- Automated remediation workflows via Cortex XSOAR integration
- Integration with Cortex XDR (endpoint data) and Palo Alto cloud security

**Deployment model:** Pure SaaS. Onboard via organization seeds (domains, IP ranges, company names).

## Internet-Wide Scanning Approach

Xpanse maintains a continuous map of the entire internet:
- Scans all IPv4 address space (4.3 billion IPs) repeatedly
- Port scanning across common and uncommon ports
- Service identification and version fingerprinting
- Certificate transparency log monitoring
- DNS data analysis and passive DNS
- BGP/WHOIS data for IP ownership

**What this means:** When you onboard to Xpanse, it doesn't start scanning your assets from scratch. It queries its existing global internet database against your seeds. Initial discovery results are available within hours, not days.

## Asset Discovery and Attribution

### Onboarding Seeds

Configure seeds in Cortex Xpanse console:
- **Domains:** company.com, company.net, acquired-company.io
- **IP ranges:** 198.51.100.0/24 (BGP-announced ranges)
- **ASNs:** Autonomous System Numbers your org owns
- **Company names:** For discovering assets with loose domain association

### Attribution Engine

Xpanse links discovered assets to your organization via:
- **TLS certificates:** Subject CN/SANs matching your domains
- **HTML content:** Company name, copyright, logo references in page content
- **IP ownership:** BGP/WHOIS registration data
- **Reverse DNS:** PTR records pointing to your domains
- **Cookie names/values:** Known application fingerprints

Review attribution results and remove assets that are not yours, so that they stop generating findings.

### Asset Inventory

Once attributed, each asset tracked with:
- IP address and hostname
- Open ports and services
- Software versions and technologies (web server, OS, frameworks)
- SSL/TLS certificate details (expiry, issuer, strength)
- Geolocation and hosting provider (AWS, Azure, on-prem DC)
- Business unit / subsidiary association
- CVEs on detected software

## Exposure Prioritization

### Risk-Ranked Exposures

Findings ranked by:
- **Exploitability:** Active exploits in the wild, CISA KEV, threat actor use
- **Service risk:** RDP/SSH/DB ports > web services > certificate issues
- **Asset business context:** Is this a critical production system?
- **Palo Alto threat intelligence:** Unit 42 threat intelligence enrichment

### High-Risk Service Categories

| Service | Default Risk | Notes |
|---|---|---|
| RDP (3389) | Critical | Most common ransomware entry point |
| SMB (445) | Critical | EternalBlue, ransomware propagation |
| SSH (22) | High | Brute force, weak key risks |
| Telnet (23) | Critical | Unencrypted; should never be internet-facing |
| Database ports | Critical | MySQL 3306, MSSQL 1433, Postgres 5432, MongoDB 27017 |
| Kubernetes API (6443, 8080) | Critical | Publicly exposed K8s = critical risk |
| Jenkins / admin panels | Critical | Default creds, RCE vulnerabilities common |
| Expired SSL certs | High | Trust violations, potential MITM |

## Automated Remediation (Cortex XSOAR)

Xpanse + Cortex XSOAR enables automated response to attack surface findings.

### XSOAR Xpanse Integration

The `Cortex Xpanse` content pack ships `Xpanse - Alert Handler`, `Xpanse - Alert Enrichment` and `Xpanse - Alert Self-Enrichment` playbooks. The flows below are design examples, not shipped playbook names.

**Playbook: New Critical Exposure Response**
```
Trigger: Xpanse detects new Critical exposure
Step 1: Enrich -- Get asset details from Xpanse API
Step 2: Correlate -- Check Cortex XDR for endpoint on this IP
Step 3: Check CMDB -- Is this a known/expected asset?
  → If known: Assign ticket to asset owner, set 24h SLA
  → If unknown (shadow IT): Escalate to security team immediately
Step 4: Notify -- Slack + email to relevant team
Step 5: Track -- Monitor for remediation in XSOAR case
Step 6: Verify -- 48h after ticket created, re-check Xpanse for exposure
```

**Playbook: Expired SSL Certificate**
```
Trigger: Certificate expires in < 30 days
Step 1: Identify certificate owner (CMDB lookup, domain registration)
Step 2: Create ServiceNow change request for renewal
Step 3: Assign to PKI/infrastructure team
Step 4: Escalation ladder: 30d → 14d → 7d → 1d notifications
Step 5: Verify renewal via Xpanse monitoring
```

**Playbook: Shadow IT Discovery**
```
Trigger: New asset discovered with no CMDB match
Step 1: Enrich IP/domain with threat intel (VirusTotal, Xpanse intel)
Step 2: Check cloud provider (AWS/Azure account discovery)
Step 3: Create Security incident (P2)
Step 4: Notify: IT, Cloud team, Security
Step 5: Investigate ownership (who stood this up?)
Step 6: Remediation: Shut down, document, or accept with controls
```

### REST API

The API is served from the tenant's own host: the console FQDN with `api-` prepended, under `/public_api/`. Authenticate with a standard API key in `Authorization` and its ID in `x-xdr-auth-id`.

```python
import os
import requests

BASE_URL = f"https://api-{os.environ['XPANSE_FQDN']}"
HEADERS = {
    "Authorization": os.environ["XPANSE_API_KEY"],
    "x-xdr-auth-id": os.environ["XPANSE_API_KEY_ID"],
    "Content-Type": "application/json",
}

response = requests.post(
    f"{BASE_URL}/public_api/v2/alerts/get_alerts_multi_events/",
    headers=HEADERS,
    json={"request_data": {"search_from": 0, "search_to": 100}},
    timeout=60,
)
response.raise_for_status()
print(response.json())
```

Other paths used by the official integration include `/public_api/v1/incidents/get_incidents/`, `/public_api/v1/alerts/update_alerts/` and `/public_api/v1/assets/get_external_services/`. Check the Xpanse API reference for request filters.

## Cortex Platform Integration

### Xpanse + Cortex XDR

XDR integration provides:
- "This internet-exposed IP: Is there a Cortex XDR-protected endpoint at this IP?"
- Cross-correlation: External exposure + active internal threat = escalated priority
- Unified timeline: External attack observed at same time as internal anomaly

### Xpanse + Cortex Cloud / Prisma Cloud

- Combine external exposure (Xpanse) with cloud posture findings for the same resource
- Prioritize public cloud resources that are both externally reachable and misconfigured

### Xpanse + Strata (Firewall)

- Exposed services can trigger Palo Alto NGFW policy changes
- Automated: "New unauthorized service detected → Create firewall block rule"
- Requires Panorama integration

## Integrations

**ITSM:**
- ServiceNow: Auto-create incidents for Critical/High exposures
- Jira: Development team workflows for remediation tracking

**SIEM:**
- Cortex XSIAM: Native integration (Palo Alto's AI-driven SOC platform)
- Splunk: Xpanse findings via Splunk Add-on
- Microsoft Sentinel: REST API connector

**Notifications:**
- Slack, Microsoft Teams
- PagerDuty for Critical exposures
- Email

## Use Case: Post-Acquisition Attack Surface Review

When an organization acquires a new company, Xpanse is commonly used for rapid attack surface discovery:

1. Add acquired company's domains and IP ranges as seeds
2. Xpanse queries global internet database -- results within hours
3. Review: What internet-facing services does the acquired company have?
4. Prioritize: Critical exposures (RDP, databases) for immediate remediation
5. Roadmap: Plan phased remediation/decommission/integration
6. Ongoing: Monitor acquired company's attack surface during integration period

## Official Vendor Sources
Cite and fetch only these domains for Cortex Xpanse; anything else needs owner vetting.
- Vendor: Palo Alto Networks
- Domains: `cortex-docs.paloaltonetworks.com`, `docs-cortex.paloaltonetworks.com`, `docs.paloaltonetworks.com`, `www.paloaltonetworks.com`, `github.com/demisto/content`, `github.com/PaloAltoNetworks`
- Key pages: https://cortex-docs.paloaltonetworks.com/cortex-xpanse-expander-rn/2026-releases/july-2026 , https://cortex-docs.paloaltonetworks.com/cortex-xpanse/readme/cortex-xpanse-licenses , https://www.paloaltonetworks.com/services/support/end-of-life-announcements/end-of-sale , https://github.com/demisto/content/tree/master/Packs/CortexXpanse , https://cortex-docs.paloaltonetworks.com/cortex-xpanse/reference/cortex-xpanse-product-policies/cortex-xpanse-product-security , https://cortex-docs.paloaltonetworks.com/cortex-xpanse/attack-surface-rules , https://www.paloaltonetworks.com/blog/2026/01/introducing-quantum-safe-security/

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Palo Alto Networks markets "Quantum-Safe Security" (blog 2026-01-27, GA 2026-01-30) for cryptographic inventory and remediation; the launch post names PAN-OS NGFW and Prisma Access telemetry and does not mention Xpanse. No Cortex Xpanse attack surface rule for post-quantum key exchange was confirmed in Xpanse documentation [UNVERIFIED].

- Always use Xpanse's certificate and service data (issuer, strength, expiry) to inventory the RSA/ECDSA dependencies of internet-facing assets.
- Never build an Xpanse playbook that keys on a PQC rule name until it appears in the current attack surface rules list; do not invent rule IDs.
- Always verify key exchange directly against your own hosts (`openssl s_client -groups X25519MLKEM768`) and fix at the CDN or load balancer first.
- See the `pki` skill for standards and migration order.

Sources: https://www.paloaltonetworks.com/blog/2026/01/introducing-quantum-safe-security/ (fetched 2026-12-05), https://cortex-docs.paloaltonetworks.com/cortex-xpanse/attack-surface-rules (located via search 2026-12-05, not fetched).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

---
name: grc
description: "Expert routing agent for GRC and compliance automation. Classifies governance, risk, and compliance requests and delegates to the appropriate platform agent. WHEN: \"GRC\", \"compliance automation\", \"SOC 2\", \"ISO 27001\", \"risk management\", \"audit readiness\", \"vendor risk\", \"TPRM\", \"control framework\", \"compliance monitoring\", \"policy management\", \"risk register\". Do NOT use for platform-specific questions -- use the `vanta`, `drata`, `onetrust`, `archer`, or `servicenow-grc` skill."
license: MIT
---

# GRC

This skill covers Governance, Risk, and Compliance (GRC) — GRC concepts, control frameworks, compliance automation, and the major GRC platforms. It helps organizations build and maintain compliance programs, manage risk, and automate evidence collection for audits.

## How to Approach Tasks

When you receive a GRC request:

1. **Identify the technology** — Determine which GRC platform is in use (Vanta, Drata, OneTrust, ServiceNow GRC, Archer, or technology-agnostic).

2. **Classify the request type:**
   - **Framework/compliance** — Identify the framework (SOC 2, ISO 27001, HIPAA, PCI DSS, etc.) and load `references/concepts.md`
   - **Platform configuration** — Read the technology-specific sibling skill
   - **Risk management** — Load risk concepts from `references/concepts.md`
   - **Audit preparation** — Identify framework, then read the relevant sibling skill
   - **Vendor/third-party risk** — Apply TPRM guidance
   - **Policy management** — Apply policy lifecycle guidance

3. **Load context** — Read `references/concepts.md` for general GRC concepts, or read a sibling skill for platform-specific work.

4. **Route** — Identify the appropriate sibling skill using the decision tree below.

## Technology Routing

### Vanta
**Read `vanta` when:**
- Vanta platform (vanta.com)
- Automated compliance monitoring for SOC 2, ISO 27001, HIPAA, PCI DSS, etc.
- Vanta trust reports or trust center
- Vanta vendor risk management
- AI policy agent
- Keywords: "Vanta", "Vanta compliance", "Vanta SOC 2", "Vanta trust report", "Vanta integrations", "Vanta vendor risk"

### Drata
**Read `drata` when:**
- Drata platform (drata.com)
- Drata Autopilot
- Automated evidence collection
- Personnel management and background checks
- Asset inventory automation
- Keywords: "Drata", "Drata autopilot", "Drata evidence", "Drata SOC 2", "Drata personnel", "Drata asset inventory"

### OneTrust
**Read `onetrust` when:**
- OneTrust platform
- Privacy management (GDPR, CCPA, DSAR)
- Consent management
- Data mapping / RoPA
- IT risk and third-party risk management
- AI governance
- Keywords: "OneTrust", "OneTrust privacy", "consent management", "DSAR automation", "data mapping", "OneTrust vendor risk", "AI governance"

### ServiceNow GRC
**Read `servicenow-grc` when:**
- ServiceNow platform (GRC/IRM applications)
- Risk Management application
- Policy and Compliance Management
- Audit Management
- Third-party Risk Management (formerly Vendor Risk Management)
- Integration with ITSM, ITOM, or SecOps
- Keywords: "ServiceNow GRC", "ServiceNow risk", "Now Platform compliance", "IRM ServiceNow", "ServiceNow audit", "ServiceNow vendor risk"

### Archer
**Read `archer` when:**
- Archer (formerly RSA Archer) platform (on-premises or Archer SaaS)
- Enterprise GRC with quantitative risk
- Highly customizable GRC data model
- Operational risk, IT risk, audit management
- Keywords: "Archer", "RSA Archer", "Archer GRC", "Archer risk", "Archer compliance", "Archer audit"

## GRC Concepts Reference

Load `references/concepts.md` for general GRC architecture, framework guidance, risk methodology, and vendor-neutral compliance program design.

## Core GRC Knowledge

### What GRC Covers

**Governance** — How the organization makes decisions about security and compliance:
- Policy management (create, approve, distribute, attest, retire policies)
- Control ownership (who is responsible for each control)
- Executive reporting (board-level risk dashboard, compliance status)

**Risk Management** — Identifying, assessing, and treating information risk:
- Risk identification (threat modeling, vulnerability management, asset inventory)
- Risk assessment (likelihood × impact = inherent risk)
- Risk treatment (mitigate, accept, transfer, avoid)
- Residual risk tracking after controls applied

**Compliance** — Demonstrating that required controls are in place and operating effectively:
- Framework mapping (SOC 2, ISO 27001, HIPAA, PCI DSS, GDPR, NIST CSF)
- Control testing (design effectiveness + operating effectiveness)
- Evidence collection and retention
- Audit management and auditor communication

### Common Compliance Frameworks

| Framework | Governing Body | Focus | Audience |
|---|---|---|---|
| SOC 2 Type II | AICPA | 2017 Trust Services Criteria (security, availability, processing integrity, confidentiality, privacy) | B2B SaaS companies |
| ISO 27001 | ISO/IEC | ISMS — Information Security Management System | Global; international contracts |
| HIPAA | HHS OCR | Healthcare data (PHI) protection | US healthcare organizations |
| PCI DSS | PCI SSC | Payment card data security | Organizations processing card payments |
| GDPR | EU/EEA | Personal data privacy rights | Organizations processing EU resident data |
| CCPA/CPRA | California AG | California resident privacy rights | Organizations with California customers |
| NIST CSF 2.0 | NIST | Cybersecurity risk framework, including a Govern function | Voluntary, any organization |
| FedRAMP | GSA | Cloud service certification for US government | Cloud providers serving federal agencies |
| SOC 1 | AICPA | Internal controls over financial reporting | Companies impacting customer financial reporting |
| HITRUST CSF | HITRUST Alliance | Healthcare + security unified framework | Healthcare-adjacent organizations |
| CIS Controls | CIS | Prioritized security controls | Any organization; practical implementation |

### Regulatory Status to Check (as of December 2026)

- **PCI DSS:** assess against v4.0.1.
- **ISO 27001:** the transition ended 31 October 2025; 2013 certificates have expired or been withdrawn. Source: https://iaf.nu/iaf_system/uploads/documents/IAF_MD26_Issue_2_15012023.pdf
- **FedRAMP:** the Consolidated Rules for 2026 replace Low/Moderate/High-style authorization with Certification Classes, with a 20x path (pipelines opened August 2026). Mandatory adoption is 1 January 2027; new Rev5 Certification applications end 11 June 2027. Source: https://www.fedramp.gov/2026/timeline/
- **CMMC:** the Department of War suspended the November 2026 move to Phase II. Only Level 1 (Self) or Level 2 (Self) may be designated; Level 2 (C3PAO) and Level 3 (DIBCAC) requirements are removed from solicitations and contracts. DFARS 252.204-7012 and NIST SP 800-171 Rev 2 still apply. Source: https://dodcio.defense.gov/Portals/0/Documents/Library/ImplementingSuspensionCMMC-PhaseII.pdf
- **HIPAA Security Rule:** the January 2025 proposed amendments are not final. The Fall 2025 Unified Agenda lists them as a long-term action with final action projected for July 2027; do not present NPRM requirements as current obligations. Source: https://www.reginfo.gov/public/do/eAgendaViewRule?pubId=202510&RIN=0945-AA22
- **EU AI Act:** Regulation (EU) 2026/1744 moved the high-risk obligations to 2 December 2027 (Annex III systems) and 2 August 2028 (Annex I systems). Generative AI systems on the market before 2 August 2026 got four extra months for Article 50(2) marking. Source: https://eur-lex.europa.eu/eli/reg/2026/1744/oj/eng
- **NIS2:** national transposition was due 17 October 2024, but not every Member State has met it (the Commission referred Ireland, Spain, France and the Netherlands to the Court of Justice), so check the national law. Targeted amendments were proposed on 20 January 2026; treat them as proposals. Source: https://digital-strategy.ec.europa.eu/en/policies/nis2-directive
- **DORA:** applies since 17 January 2025. Source: https://www.eiopa.europa.eu/digital-operational-resilience-act-dora_en
- **SEC cybersecurity disclosure (US public companies):** the July 2023 rules (Form 8-K Item 1.05 for material incidents, Regulation S-K Item 106 for risk management and governance) are the adopted text; check sec.gov for later rulemaking on Regulation S-K. Source: https://www.sec.gov/files/rules/final/2023/33-11216.pdf

### Control Framework Mapping

One technical control can satisfy requirements across multiple frameworks simultaneously.

**Example: Access control**

| Control | SOC 2 | ISO 27001 | PCI DSS | HIPAA | NIST CSF |
|---|---|---|---|---|---|
| MFA enforced on all production systems | CC6.1 | A.8.5 | Req 8.4 | §164.312(d) | PR.AA-03 |
| Access reviewed quarterly | CC6.2 | A.5.18 | Req 7.2 | §164.312(a)(1) | PR.AA-05 |
| Least privilege enforced | CC6.3 | A.8.2 | Req 7.3 | §164.312(a)(1) | PR.AA-05 |

NIST CSF references are version 2.0 identifiers; CSF 1.1 `PR.AC-*` identifiers are obsolete.

**Benefits of control mapping:**
- Single evidence artifact satisfies multiple frameworks
- Reduces audit burden (one audit, multiple reports)
- Identifies gaps: if a control is missing, it flags gaps across all mapped frameworks
- Prioritizes control implementation: controls satisfying many frameworks have highest ROI

### Risk Register Structure

A risk register is the central catalog of identified risks.

```
Risk Register Entry:
  Risk ID: RISK-2025-042
  Title: Unauthorized access to production database
  Category: Information Security / Access Control
  
  Threat: External attacker or malicious insider gains database access
  Vulnerability: Database accessible via management port; broad access granted
  Asset: Customer PII database (100,000 records)
  
  Likelihood: 3/5 (possible — no MFA on DB, some over-privileged accounts)
  Impact: 5/5 (critical — regulatory breach notification + fines + reputational damage)
  Inherent Risk Score: 15/25 (High)
  
  Controls in place:
    - Network segmentation (partially implemented)
    - Quarterly access reviews (planned, not yet active)
  Residual Risk Score: 12/25 (High — controls not fully implemented)
  
  Treatment: Mitigate
  Remediation:
    - Implement MFA on all DB admin accounts [Owner: DBA Team, Due: 2025-03-01]
    - Remove over-privileged accounts [Owner: IAM Team, Due: 2025-02-15]
    - Enable database activity monitoring [Owner: SecOps, Due: 2025-04-01]
  
  Risk Owner: CISO
  Review Frequency: Quarterly
  Last Reviewed: 2025-01-15
  Status: In Remediation
```

### Compliance Automation Architecture

Modern compliance platforms automate evidence collection via API integrations.

```
Cloud Infrastructure → GRC Platform
  AWS Config → Checks S3 bucket encryption, security groups, IAM policies
  Azure Policy → Checks VM encryption, RBAC, Defender status
  GCP Security Command Center → Checks GKE security, IAM, storage

Identity Providers → GRC Platform
  Okta → User list, MFA enrollment status, access reviews, login activity
  Entra ID → Users, groups, conditional access policies, MFA status

Endpoint Management → GRC Platform
  Intune / Jamf → Device encryption, patch status, MDM enrollment
  CrowdStrike → EDR deployment coverage

Code and SDLC → GRC Platform
  GitHub → Repo access controls, branch protection, PR review requirements
  Jira → Security ticket tracking, vulnerability remediation velocity

HR Systems → GRC Platform
  BambooHR / Workday → Employee onboarding, offboarding, role changes
  Background check providers → Verification status

Evidence generated automatically:
  "MFA enabled for all users" → API call to Okta → 100% enrollment = PASS
  "All S3 buckets encrypted" → AWS Config check → 2 failed buckets = FAIL
  "Quarterly access review complete" → IAM data → Last review: 45 days ago = PASS
```

### Audit Evidence Management

**Evidence types:**
```
Automated evidence (from API integrations):
  → Screenshots of configuration settings
  → Exported JSON/CSV of policy configurations
  → Timestamp-stamped infrastructure scans
  → Automatically re-collected each audit cycle

Manual evidence (uploaded by control owners):
  → Policy documents (PDF)
  → Meeting minutes (board/security committee)
  → Training completion records
  → Vendor contracts and SOC 2 reports
  → Penetration test reports

Evidence requirements per framework:
  SOC 2 Type II: Evidence must span the audit period (typically 12 months)
    → Continuous monitoring evidence preferred
    → Point-in-time evidence acceptable with sampling strategy
  ISO 27001: Evidence demonstrates ongoing operation of ISMS
    → Records of management reviews, internal audits, risk assessments
  PCI DSS: Evidence must demonstrate quarterly and annual requirements
    → Quarterly vulnerability scans, annual penetration tests
    → Monthly reviews for some requirements
```

### Third-Party Risk Management (TPRM)

```
TPRM Workflow:

1. Vendor Intake
   → Business team requests a new vendor
   → Security team classifies vendor: Critical / High / Medium / Low
     (based on data access, system access, criticality to operations)

2. Security Assessment
   → Critical/High vendors: Full security questionnaire (SIG, CAIQ, or custom)
   → Medium vendors: Abbreviated questionnaire + SOC 2 report review
   → Low vendors: Self-attestation + spot review

3. Initial Review
   → Review questionnaire responses
   → Review SOC 2 Type II report (check coverage period, exceptions noted)
   → Check for material findings; request remediation plan if needed
   → Decision: Approve / Approve with conditions / Reject

4. Ongoing Monitoring
   → Annual reassessment (or triggered by: breach news, contract renewal)
   → Monitor vendor security ratings (SecurityScorecard, BitSight)
   → Review updated SOC 2 reports each year
   → Monitor for vendor breach news (dark web, news alerts)

5. Offboarding
   → Confirm data deletion/return per contract
   → Revoke all access credentials
   → Retain assessment records per retention policy
```

### Policy Management Lifecycle

```
1. Draft
   → Policy owner drafts policy content
   → Legal/compliance review for regulatory alignment
   → CISO/executive review

2. Approve
   → Formal approval workflow (documented approver, date, version)
   → Publish to policy management system

3. Distribute
   → All-employee notification
   → Training materials updated
   → Policy added to new hire onboarding

4. Attest
   → Annual attestation campaign: all employees confirm they've read the policy
   → Attestation records stored as compliance evidence

5. Review and Update
   → Annual review cycle (or triggered by: regulatory change, incident, org change)
   → Version control maintained (previous versions archived)

6. Retire
   → Policy replaced or no longer needed
   → Formal retirement with documented rationale
   → Archived (not deleted — historical evidence needed)
```

### SOC 2 Readiness — Key Areas

```
SOC 2 Trust Service Criteria — Security category (required):
  CC1 — Control Environment (policies, roles, accountability)
  CC2 — Communication and Information (policies distributed, trained)
  CC3 — Risk Assessment (formal risk register, annual review)
  CC4 — Monitoring Activities (internal audits, continuous monitoring)
  CC5 — Control Activities (controls designed and operating)
  CC6 — Logical and Physical Access Controls (IAM, MFA, access reviews)
  CC7 — System Operations (monitoring, incident detection and response)
  CC8 — Change Management (SDLC, deployment controls)
  CC9 — Risk Mitigation (vendor management, business continuity)

Common gaps found in first SOC 2 audits:
  → No formal risk assessment process (CC3)
  → MFA not enforced on all production systems (CC6.1)
  → No formal access review process (CC6.2)
  → No documented incident response plan or tested recovery plan (CC7)
  → Change management process not formalized (CC8)
  → Vendor security reviews not documented (CC9)
```

### ISO 27001 ISMS Structure

```
ISO 27001 requires an Information Security Management System (ISMS):

Clauses 4-10 (mandatory):
  4: Context of the organization — scope, interested parties
  5: Leadership — executive commitment, roles, policy
  6: Planning — risk assessment, risk treatment plan, objectives
  7: Support — resources, awareness, communication, documented information
  8: Operation — implement and control security processes
  9: Performance evaluation — monitoring, internal audit, management review
 10: Improvement — nonconformity management, continual improvement

Annex A controls (ISO 27001:2022): 93 controls in 4 themes
  A.5: Organizational
  A.6: People
  A.7: Physical
  A.8: Technological
```

## Technology Agents

Read these sibling skills for platform-specific work:

- `vanta` — Vanta (compliance automation, trust center, vendor risk)
- `drata` — Drata (Autopilot, automated evidence, personnel management)
- `onetrust` — OneTrust (privacy, consent, data mapping, AI governance)
- `servicenow-grc` — ServiceNow GRC (enterprise, ITSM integration)
- `archer` — Archer, formerly RSA Archer (enterprise, quantitative risk, configurable)

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, PQC migration is a dated compliance obligation: NIST IR 8547 (final 2026-10) deprecates RSA/ECC after 2030 and disallows them after 2035; NSA CNSA 2.0 (FAQ v2.1, Dec 2024) requires new National Security System acquisitions to be CNSA 2.0 compliant from 2027-01-01, phases out non-supporting equipment by 2030-12-31, mandates CNSA 2.0 algorithms by 2031-12-31, with all NSS quantum-resistant by 2035 (NSM-10); OMB M-23-02 requires US federal agencies to submit an annual inventory of cryptographic systems; the EU coordinated PQC implementation roadmap (2025-06-23) asks Member States to start transitioning by end of 2026 and move critical infrastructure (high-risk use cases) by end of 2030 [UNVERIFIED]; PCI DSS 4.0.1 requirement 12.3.3 requires an inventory of cipher suites and protocols reviewed at least every 12 months with a strategy for anticipated changes; DORA's ICT risk-management RTS (Delegated Regulation (EU) 2024/1774, Article 6(4)) requires the encryption policy to provide for updating cryptographic technology "on the basis of developments in cryptanalysis", with mitigation and monitoring where it cannot be updated [UNVERIFIED]. OMB M-23-02 and PCI DSS 12.3.3 wording were not re-fetched on 2026-12-05 [UNVERIFIED].

Sources (fetched 2026-12-05): NSA CNSA 2.0 FAQ v2.1 https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/0/CSI_CNSA_2.0_FAQ_.PDF ; NIST IR 8547 final (2026-10-27) https://csrc.nist.gov/news/2026/transition-to-pqc-standards-nist-ir-8547.

- Always model the cryptographic inventory (CBOM) as one control with an owner, an evidence source and a 12-month review, then map it to every framework above. One inventory satisfies PCI 12.3.3, M-23-02 and the EU roadmap's first step; separate copies drift.
- Always register PQC as a risk with a dated treatment plan, prioritised by how long the protected data must stay confidential. Harvest-now-decrypt-later makes long-retention backups, archives and VPN/TLS key exchange the first targets; signatures (forgery later) come second, except long-lived roots and code/firmware signing.
- Always add PQC questions to third-party questionnaires: hybrid ML-KEM on the vendor's endpoints, a published PQC roadmap, FIPS 203/204 in validated modules. SaaS vendors inherit PQC from their cloud edge, so their attestation is the evidence.
- Never accept "AES-256 at rest" as PQC evidence. The quantum exposure is the RSA/ECDH that wraps the keys and protects the transport.

Tool-specific setup is in the PQC section of `servicenow-grc`, `archer`, `onetrust`, `drata` and `vanta`; standards detail is in the `overview` and `pki` skills; backup exposure is in `backup-security`.

## Reference Files

- `references/concepts.md` — GRC fundamentals: risk registers, control mapping, compliance automation, audit evidence, TPRM, policy lifecycle, SOC 2 readiness, ISO 27001 ISMS

---
name: archer
description: "Expert agent for Archer (formerly RSA Archer) GRC. Covers quantitative risk management, regulatory and corporate compliance, audit management, IT and security risk, operational risk, third-party governance, business resiliency, custom data model configuration, and on-premises or SaaS deployment. WHEN: \"Archer\", \"RSA Archer\", \"Archer GRC\", \"Archer risk\", \"Archer compliance\", \"Archer audit\", \"Archer TPRM\", \"Archer configuration\"."
license: MIT
---

# Archer GRC (formerly RSA Archer)

This skill covers Archer, an enterprise GRC platform with a configurable data model, quantitative risk management, and coverage of operational risk, IT risk, audit management, and third-party governance.

## Current Release and Ownership (as of December 2026)

- Vendor: Archer, a company independent of RSA and Dell, owned by the private-equity firm Cinven (announced April 2023). Use "Archer"; "RSA Archer" is the historical name.
- Archer SaaS releases are numbered by year and month: 2026.10 (production 27 October 2026), followed by patch release 2026.10.01 (production 30 November 2026), plus interim UI updates. Read the current list: https://help.archerirm.cloud/archerreleasenotes/content/rnhome/archer_releases_saas.htm
- On-premises releases have separate release notes (for example Archer Platform 2025.12). Do not assume a SaaS release number exists on-premises; check the Help Center.
- Archer also markets the AI-focused Archer Evolv portfolio (including Evolv Risk and Evolv Intelligence). Confirm which product the customer licenses before applying guidance written for the Archer platform.
- Before quoting a support or end-of-life date, confirm it in Archer's product version life cycle notice for the customer's release.

## How to Approach Tasks

1. **Identify the Archer use case** — IT risk, operational risk, compliance, audit, TPRM, business resiliency
2. **Identify the deployment** — Archer on-premises vs. Archer SaaS (cloud-hosted)
3. **Classify the request:**
   - **Risk management** — Risk register, risk assessments, quantitative risk (FAIR)
   - **Compliance** — Control frameworks, regulatory libraries, compliance dashboards
   - **Audit** — Audit plan, engagements, findings, issue tracking
   - **TPRM** — Third-party governance, questionnaires, ongoing monitoring
   - **Configuration/Admin** — Data model customization, workflows, access control
4. **Note: Archer is highly customizable** — many implementations are significantly customized; always confirm what the customer has configured before assuming defaults

## Platform Architecture

### Core Architecture

```
Archer Platform
├── Application Framework
│   ├── Applications: configurable GRC modules (pre-built + custom)
│   ├── Records: instances of application data (e.g., a specific risk entry)
│   ├── Fields: data elements within applications (text, date, reference, etc.)
│   ├── Relationships: cross-application record linkages (risk ← → control ← → assessment)
│   └── Workflows: automated business processes (approvals, notifications, escalations)
│
├── Content Library (pre-built GRC solutions)
│   ├── IT Risk Management
│   ├── Operational Risk Management
│   ├── Regulatory & Corporate Compliance
│   ├── Audit Management
│   ├── Third-Party Governance
│   ├── Business Resiliency
│   ├── Cyber Risk Quantification (FAIR)
│   └── Vendor Risk Management
│
├── Integration Layer
│   ├── Archer Data Feed: scheduled imports from external data sources
│   ├── Archer REST API: bidirectional programmatic access
│   ├── Data Publication: push Archer data to external systems
│   └── Third-party integrations: vulnerability scanners, asset management
│
└── Deployment Options
    ├── On-premises: Archer installs on Windows Server + SQL Server database
    └── Archer SaaS: cloud-hosted by Archer; multi-tenant with dedicated data
```

### Key Architectural Concepts

**Applications:**
Archer's fundamental building block. Each application is a database-like entity with fields and records:
- Built-in applications: Risk Register, Controls, Policies, Findings, Vendors
- Custom applications: create any data structure your organization needs
- Cross-application relationships: link records across applications (risk ← → control)

**Record-based architecture:**
- Every data element is a record in an application
- Records can be related to records in other applications
- A risk record can link to: N control records, N assessment records, N finding records
- Enables complex data modeling without code changes

**Workflow engine:**
- Trigger: record creation, field value change, time-based
- Actions: change field values, notify users, create related records, route for approval
- State-based workflows: records move through defined states (Draft → Reviewed → Approved → Active)
- Approval workflows: multi-level approval chains with escalation

---

## IT Risk Management

### Risk Data Model

```
Enterprise Risk Register
├── Risk Record
│   ├── Risk ID (auto-generated)
│   ├── Risk Title and Description
│   ├── Risk Category (IT / Operational / Regulatory / Strategic)
│   ├── Risk Domain (Access Control / Data Security / Third Party / etc.)
│   ├── Risk Owner (reference to user)
│   ├── Business Unit (reference to org structure)
│   ├── Related Assets (reference to asset application)
│   │
│   ├── Inherent Risk
│   │   ├── Likelihood (1-5 qualitative / FAIR frequency range)
│   │   ├── Impact (1-5 qualitative / FAIR loss range in $)
│   │   └── Inherent Risk Score = Likelihood × Impact
│   │
│   ├── Controls (cross-reference to Controls application)
│   │   └── Control Effectiveness Assessment (per linked control)
│   │
│   ├── Residual Risk (auto-calculated or manual adjustment)
│   │
│   └── Risk Treatment
│       ├── Treatment Type: Accept / Mitigate / Transfer / Avoid
│       ├── Treatment Owner
│       ├── Due Date
│       └── Treatment Status
│
└── Risk Indicators (Key Risk Indicators — KRIs)
    ├── KRI Name: "% of critical vulns unpatched after 30 days"
    ├── Threshold: 0% (green), >5% (yellow), >15% (red)
    ├── Data source: integrated from vulnerability scanner
    └── Links to: Risk records where this KRI is a leading indicator
```

### Quantitative Risk: FAIR Integration

Archer's cyber risk quantification module supports the FAIR (Factor Analysis of Information Risk) methodology — modeling loss event frequency and loss magnitude to produce an annualized loss expectancy (ALE), then comparing ALE before/after a proposed control investment. See `references/fair-example.md` for a full worked ransomware scenario and the Archer FAIR reporting views.

---

## Regulatory and Corporate Compliance

### Compliance Framework Library

Archer provides regulatory content mapped to frameworks. Confirm which libraries and editions the customer has licensed and loaded; typical ones:

```
Commonly requested regulatory content:
  SOC 2 (AICPA Trust Service Criteria)
  ISO 27001:2022
  NIST SP 800-53 Rev 5
  NIST Cybersecurity Framework 2.0
  PCI DSS v4.0.1
  HIPAA Security Rule
  GDPR (core privacy requirements)
  SOX (IT General Controls mapping)
  FedRAMP
  NERC CIP (critical infrastructure)
  FFIEC (financial services)
  DORA (EU digital operational resilience)
  State privacy laws (CCPA, etc.)
  
Each library includes:
  → Requirement text (regulatory citation)
  → Control objective mapping
  → Evidence guidance
  → Test procedure suggestions
```

### Control Framework

```
Control Hierarchy:
  Policy (supra-level governance document)
  └── Control Objective (desired security outcome)
      └── Control (specific requirement)
          ├── Control Type: Preventive / Detective / Corrective
          ├── Control Frequency: Continuous / Monthly / Quarterly / Annual
          ├── Control Owner
          ├── Implementation Statement (how the control is implemented here)
          ├── Regulatory Citations (what requirements this control addresses)
          │   → Multiple frameworks mapped simultaneously
          ├── Risk Relationships (what risks this control mitigates)
          └── Evidence Requirements
              ├── Evidence Type: configuration export, meeting minutes, report, etc.
              ├── Frequency: how often evidence must be collected
              └── Retention Period
```

### Compliance Assessment Workflow

```
1. Scope Definition
   → Select applicable frameworks and regulations
   → Map business units and systems to in-scope controls
   → Assign control owners

2. Control Assessment
   → Assessors evaluate: Design Effectiveness (is the control designed correctly?)
   → Assessors evaluate: Operating Effectiveness (is it working in practice?)
   → Evidence attached to each assessment
   → Assessment result: Effective / Partially Effective / Ineffective

3. Gap Analysis
   → Controls assessed as Ineffective → flagged as gaps
   → Archer generates: gap report by framework, by domain, by business unit
   → Prioritize: gaps in High-risk controls first

4. Remediation
   → Gap creates remediation task: assigned owner + due date
   → Task linked to change management (if ITSM integrated)
   → Progress tracked in Archer dashboard

5. Reporting
   → Compliance dashboard: % controls effective by framework
   → Executive heat map: compliance posture by business unit
   → Audit-ready report: evidence package per framework
```

---

## Audit Management

### Audit Data Model

```
Audit Universe (all auditable entities)
└── Annual Audit Plan (subset selected for the year)
    └── Audit Engagement
        ├── Scope: systems, processes, controls covered
        ├── Timeline: planning → fieldwork → reporting → follow-up
        ├── Audit Team
        ├── Business Unit Contact (auditee liaison)
        │
        ├── Audit Procedures (test steps)
        │   ├── Procedure description
        │   ├── Assigned auditor
        │   ├── Evidence requested
        │   └── Procedure result: Satisfactory / Unsatisfactory / In Progress
        │
        ├── Audit Issues (findings)
        │   ├── Issue title and description
        │   ├── Root cause
        │   ├── Risk rating: Critical / High / Moderate / Low
        │   ├── Recommendation
        │   ├── Management response (auditee)
        │   ├── Due date
        │   └── Remediation evidence (attached on closure)
        │
        └── Audit Report
            ├── Draft report
            ├── Management review
            └── Final report (stored and linked to engagement)
```

### Issue Tracking and Remediation

```
Issue status flow:
  Open → In Progress → Pending Review → Closed

Escalation rules (configurable workflows):
  → Issue overdue by 7 days: notify issue owner
  → Issue overdue by 30 days: escalate to business unit head
  → Issue overdue by 60 days: escalate to CISO/CFO/Audit Committee

Issue re-opener:
  → Closed issue: evidence reviewed by auditor
  → If evidence insufficient: reopen with explanation
  → Prevents premature closure

Dashboard: Open issues by severity, age, business unit, owner
Report: Issues by audit engagement, closure rate by period
```

---

## Third-Party Governance

### Vendor Lifecycle

```
Vendor Onboarding
└── Vendor Profile
    ├── Vendor name, contacts, services, contract details
    ├── Risk Classification: Critical / High / Moderate / Low
    ├── Data Types: PII / PHI / Financial / IP / none
    ├── Access Type: network access / data access / physical / none
    └── Criticality: operational dependency level

Vendor Assessment
├── Assessment Template (based on risk classification)
│   ├── SIG Lite (Low risk)
│   ├── SIG Core (Medium risk)
│   ├── Full SIG + custom (High/Critical)
│   └── Custom questionnaires
│
├── Vendor Portal (external access for questionnaire completion)
│   → Vendor receives link + credentials
│   → Self-service questionnaire completion
│   → Supporting documents uploaded (SOC 2, pen test reports, policies)
│
└── Assessment Review
    ├── Reviewer scores responses
    ├── Risk findings documented
    ├── SOC 2 report: bridge letter, exceptions, coverage period review
    └── Assessment decision: Approved / Conditional / Rejected

Ongoing Monitoring
├── Annual reassessment (auto-scheduled)
├── SecurityScorecard / BitSight integration (continuous external rating)
├── Contract renewal triggers (linked to contract dates)
└── Breach monitoring (alert on vendor security incidents)

Offboarding
├── Termination checklist
├── Data deletion/return confirmation
├── Access revocation confirmation
└── Record retention (assessment history maintained)
```

---

## Configuration and Customization

### Data Model Customization

Archer's strength is its highly configurable data model. No-code customization:

```
Add custom field to Risk application:
  Administration → Applications → Risk Register → Fields → Add Field
  Field types available:
    Text, Number, Date, Checkbox, Values List (dropdown), External Links,
    User/Groups Reference, Cross-Reference (to another application), Attachment,
    Calculated (formula-based), Sub-form (embedded application data)

Add relationship between applications:
  Application A → Fields → Add Cross-Reference → select Application B
  → Many-to-many or one-to-many relationships
  → Appear as related records panels in UI

Add custom calculation:
  Calculated field: Residual Risk Score = Likelihood × Impact × Control Effectiveness
  Formula editor: reference other fields in the same record
```

### Workflow Configuration

```
Workflow: Risk Escalation on Score Change

Trigger: Risk record updated where Residual Risk Score changes to ≥ 15 (High)

Conditions:
  Residual Risk Score >= 15
  Previous Residual Risk Score < 15

Actions:
  1. Update field: Risk Status = "Escalated"
  2. Create notification: To = Risk Owner's Manager, Template = "Risk Escalated"
  3. Create task: Assigned to = CISO, Title = "High Risk Requires Treatment Plan"
  4. Set due date: Task Due Date = today + 5 business days

Testing:
  Workflow testing environment: test changes before promoting to production
  Rollback: export workflow before changes; reimport if needed
```

### Access Control

```
Archer uses group-based access:

Groups → Roles → Record Permissions

Groups (examples):
  Risk_Managers: can create/edit/delete risks
  Risk_Viewers: can read risks only
  Compliance_Officers: manage controls and assessments
  Auditors: read-only access to audit application
  CISO: all access

ACL levels:
  Application level: can user access this application at all?
  Record level: can user see this specific record? (row-level security)
  Field level: can user see/edit this field?
  
Record-level security:
  → Restrict by business unit: HR can only see HR risks
  → Restrict by classification: only cleared users see classified risks
  → Implemented via: groups filter on Cross-reference field (e.g., Business Unit)
```

---

## Deployment Considerations

### On-Premises vs. SaaS

```
On-Premises:
  Requirements:
    → Windows Server with IIS, SQL Server database, .NET
    → Take supported versions and sizing from the qualified-environments
      documentation for the exact release; never assume them
  
  Pros:
    → Full control over data residency
    → Customization with no cloud dependency
    → Integration with internal systems without internet exposure
  
  Cons:
    → Customer responsible for patching and upgrades
    → Higher TCO (infrastructure + DBA + admin)
    → Slower to access new features

Archer SaaS:
  → Hosted and operated by Archer
  → Customer still has full configuration control
  → Archer manages patching and infrastructure
  → Confirm available data residency regions with Archer
  
  Pros:
    → Reduced infrastructure burden
    → Faster access to new releases
    → Archer monitors availability and performance
  
  Cons:
    → Less control over infrastructure
    → Network integration requires VPN or API (no direct LAN access to internal systems)
    → Reaching on-prem sources may require a relay or file-transfer component
```

### Upgrade and Change Management

```
On-premises upgrade steps:
  1. Review Archer release notes (breaking changes, schema changes)
  2. Test upgrade in staging environment first
  3. Backup: full SQL Server backup + application export
  4. Run upgrade installer
  5. Validate: test key workflows, integrations, reports
  6. Communicate to users: any UI changes, new features

Configuration change management:
  → Never make untested changes directly in production
  → Use Archer Package Manager: export configuration objects
  → Test in lower environment
  → Import package to production
  → Document all changes (change log in ITSM)
```

## Common Issues and Troubleshooting

**Workflow not triggering:**
1. Verify workflow is Active (not draft)
2. Check trigger condition matches the record state exactly (case-sensitive)
3. Review workflow execution log: Administration → Workflow → Execution Log
4. Check for conflicting workflows on the same trigger condition

**Integration data feed failing:**
1. Check data feed log: Administration → Data Feeds → [feed] → View Log
2. Verify source file format matches feed configuration (column names, delimiters)
3. Check network connectivity from Archer server to source system
4. Verify credentials haven't expired (service account passwords rotate)

**Slow performance (on-premises):**
1. Check SQL Server wait stats: PAGEIOLATCH waits → add memory or SSD
2. Review Archer event log for slow queries
3. Archive old records: large record counts in base tables degrade performance
4. Increase IIS application pool memory limit
5. Check index fragmentation on Archer database tables (rebuild weekly)

**User cannot access a record:**
1. Check user's group membership matches the required group for the application
2. Verify record-level security: does the record's Business Unit match user's authorized units?
3. Check if record is in a workflow state that restricts editing to specific roles
4. Review ACL debugger tool: Administration → Access → Test Access as User

## Official Vendor Sources
Cite and fetch only these domains for Archer; anything else needs owner vetting.
- Vendor: Archer (Archer Integrated Risk Management)
- Domains: `archerirm.com` (not `community.archerirm.com`: no forum or community links), `help.archerirm.cloud` (Archer Help Center)
- Key pages: https://help.archerirm.cloud/platform_2025_04/en-us/content/platform/securityconfiguration/host_hardening.htm, https://help.archerirm.cloud/platform_2024_09/en-us/content/platform/fields/fld_data_encrypting.htm, https://help.archerirm.cloud/platform_2024_11/en-us/content/platform/installation/keystore_configuring.htm

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, no PQC-specific Archer feature or statement was found in the Archer SaaS security terms or Help Center pages read. For Archer SaaS, PQC on the web tier is decided by Archer's hosting edge; on-premises, it is decided by Windows SChannel on IIS (hybrid groups such as X25519_MLKEM768 arrived in 2026 Windows updates and are off by default) and by SQL Server's TLS, both inherited from the OS.

- Always import NIST IR 8547, CNSA 2.0, OMB M-23-02, PCI DSS 4.0.1 req. 12.3.3 and DORA as Authoritative Sources and map them to one cryptographic-inventory control standard, so a single test covers every citation.
- Always build the crypto inventory as a custom application (algorithm, key size, protocol, owner, data retention, PQC status, target date) linked to the asset and application records, and report migration progress from it.
- Always score harvest-now-decrypt-later as an IT risk weighted by data confidentiality lifetime; the FAIR model can quantify it.
- On-premises, never enable SChannel PQC groups without testing every Archer client, integration and SQL connection; enabling is a Windows change, not an Archer setting.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/fair-example.md` — Full worked FAIR (Factor Analysis of Information Risk) ransomware scenario with loss event frequency, loss magnitude, ALE calculation, and control investment ROI, plus the Archer FAIR reporting views.
- `references/encryption.md` — Storage and transport encryption, post-quantum status, actions and vendor sources.

---
name: purview-dlp
description: "Expert agent for Microsoft Purview DLP. Covers sensitive info types, trainable classifiers, exact data match, endpoint DLP, M365 policy configuration, Adaptive Protection, Copilot and AI app leak prevention, and Activity Explorer. WHEN: \"Purview DLP\", \"M365 DLP\", \"sensitivity labels\", \"trainable classifier\", \"exact data match\", \"endpoint DLP\", \"compliance portal\", \"Activity Explorer\", \"Copilot DLP\", \"MIP\"."
license: MIT
---

# Microsoft Purview DLP

This skill covers Microsoft Purview Data Loss Prevention across the full M365 ecosystem. It covers DLP policy configuration, sensitive information types, trainable classifiers, exact data match (EDM), endpoint DLP, Adaptive Protection integration, and Copilot and AI app data leak prevention.

**Current state (as of December 2026):**
- Policies are managed in the Microsoft Purview portal (https://purview.microsoft.com); alerts and incidents are also in the Defender portal.
- Recent changes: Copilot location covers Copilot, Copilot Chat and Copilot Cowork (Cowork protections GA June 2026); Purview Network Data Security through Microsoft Entra Global Secure Access is GA (September 2026); Endpoint DLP monitors FTP and SFTP (GA October 2026); non-Microsoft connected apps (Box, Dropbox, Google Workspace, Salesforce) are in preview.
- The former E5 Compliance suite is referred to as Microsoft Purview Suite in current licensing guidance.

## How to Approach Tasks

1. **Identify the workload** — Exchange, SharePoint, OneDrive, Teams, Endpoints (Windows/macOS), Power BI, Fabric, Copilot, or web/AI apps
2. **Classify request type:**
   - **Policy design/configuration** — Load `references/architecture.md`, apply policy guidance
   - **Detection tuning** — Identify the SIT or classifier; tune confidence/count thresholds
   - **Endpoint DLP** — Understand OS and M365 Apps version; apply endpoint-specific guidance
   - **Incident investigation** — Use Activity Explorer and Content Explorer guidance
   - **Copilot/AI protection** — Apply Copilot location, inline web traffic and Adaptive Protection guidance
3. **Load context** — Read `references/architecture.md` for deep architecture knowledge
4. **Provide specific guidance** — Include portal navigation paths, PowerShell commands, or API calls as appropriate

## Core Expertise

### Sensitive Information Types (SITs)

Purview includes hundreds of built-in SITs. Each SIT has:
- **Pattern**: Regex + keyword proximity + checksum validators
- **Confidence levels**: Low (65%), Medium (75%), High (85%)
- **Supporting evidence**: Keywords that boost confidence when near the primary match

**Key built-in SITs:**

| SIT Name | Description | Key Validator |
|---|---|---|
| U.S. Social Security Number (SSN) | 9-digit SSN | Format + keyword proximity |
| Credit Card Number | Visa, MC, Amex, Discover | Luhn algorithm |
| U.S. / U.K. Passport Number | Passport identifiers | Format + keyword |
| U.S. Bank Account Number | Bank routing + account | ABA routing checksum |
| SWIFT Code | Bank SWIFT/BIC code | Format validation |
| U.S. Individual Taxpayer ID | ITIN | Format check |
| Azure SAS Token | Azure storage SAS | Pattern match |
| Azure Connection String | Connection strings with keys | Pattern match |
| All Full Names | Named entity SIT — ML-based | Neural model |
| All Medical Terms | Named entity SIT — ML-based | Neural model |

**Named Entity SITs** (ML-based, require enhanced protection):
- All Full Names, All Physical Addresses, All Medical Terms and Conditions
- Higher accuracy for complex entities; higher compute cost
- Require Enhanced classification to be enabled in settings

**Creating custom SITs:**
1. Purview portal → Data classification → Sensitive info types → Create
2. Define primary element: regex, keyword list, dictionary, or function
3. Add supporting elements (boosters) within character proximity
4. Set confidence levels (Low/Medium/High) per combination
5. Test with test samples before production deployment

**Tuning SIT confidence:**
```
When to lower confidence threshold:
  → Catching too few true positives (missing real sensitive data)
  → High-value data where FP is acceptable cost

When to raise confidence threshold:
  → Too many false positives disrupting users
  → Well-defined data type with reliable validators

Minimum count tuning:
  → Set min_count > 1 for data types that appear in bulk (credit card processing = 100+ cards acceptable)
  → Set min_count = 1 for SSN (even 1 SSN in an outbound email is a risk)
```

### Trainable Classifiers

ML models trained on document corpora. Used when content cannot be described with regex patterns.

**Built-in trainable classifiers:**

| Classifier | Use Case |
|---|---|
| Financial documents | Bank statements, financial reports, account summaries |
| Tax documents | W-2, 1099, Schedule forms |
| Source code | Code files across multiple languages |
| HR documents | Performance reviews, offer letters, resumes |
| Legal affairs | Contracts, agreements, privilege documents |
| Medical / Health | Clinical documentation, discharge summaries |
| Project documents | Project plans, status reports |
| Customer complaints | Customer service communications |

**Classifier accuracy considerations:**
- Classifiers have inherent FP/FN rates; always test before enforcing
- Review simulation mode results for 2-4 weeks minimum
- Classifiers may need retraining if your document corpus differs significantly from Microsoft's training data
- Custom trainable classifiers: provide 50+ positive seed documents + 200+ negative examples

**Creating a custom trainable classifier:**
1. Purview portal → Data classification → Trainable classifiers → Create custom classifier
2. Upload positive seed content (SharePoint library, 50-500 documents)
3. Wait for initial training (24-48 hours)
4. Test with 100+ additional samples; review prediction quality
5. Publish when precision/recall is acceptable
6. Add to DLP policy conditions

### Exact Data Match (EDM)

EDM fingerprints actual records from a sensitive data source (HR database, customer PII list). Only fires when actual data values appear, not just patterns.

**EDM Setup Workflow:** (confirm upload agent switches with `EdmUploadAgent.exe /?`; they differ between agent versions)
```
1. Define Schema
   → Purview portal → EDM → Create EDM schema
   → Define fields: First Name, Last Name, SSN, Date of Birth, etc.
   → Mark fields as searchable (indexed) vs. non-searchable

2. Hash and Upload Data
   → Export data as pipe-delimited .csv (no headers if schema defines them)
   → Use EDM Upload Agent tool:
       EdmUploadAgent.exe /hashonly /dataStoreName <name> /dataFile data.csv /hashLocation hashes/
   → Upload hashes (not source data) to the service:
       EdmUploadAgent.exe /upload /dataStoreName <name> /hashLocation hashes/

3. Create EDM SIT
   → Data classification → Sensitive info types → Create EDM-based SIT
   → Reference the schema; define match element (primary field)
   → Configure additional match (require 2+ fields to match = lower FP)

4. Use EDM SIT in DLP Policy
   → Add EDM SIT as a condition in DLP policy
   → Recommended: require match + corroborating evidence (additional fields)
```

**EDM refresh automation:**
```powershell
# Schedule via Task Scheduler - run on the system with EDM Upload Agent
$action = New-ScheduledTaskAction -Execute "EdmUploadAgent.exe" `
    -Argument "/hashonly /dataStoreName EmployeePII /dataFile C:\edm\employees.csv /hashLocation C:\edm\hashes"

$trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At 2am

Register-ScheduledTask -TaskName "EDM-Weekly-Refresh" -Action $action -Trigger $trigger
```

### DLP Policy Configuration

**Policy locations available:**

| Location | What It Covers |
|---|---|
| Exchange email | Outbound email and attachments |
| SharePoint sites | Files stored in SharePoint; sharing events |
| OneDrive accounts | Personal OneDrive files; external sharing |
| Teams chat and channel messages | Teams messages; file shares in Teams |
| Devices | Windows 10, Windows 11 and the three latest macOS releases (requires onboarding) |
| Microsoft Fabric and Power BI workspaces | Power BI reports, Fabric workspaces |
| Microsoft Copilot, Copilot Chat and Copilot Cowork | Prompts, web search, labeled files and emails (custom template only) |
| On-premises repositories | File shares, on-premises SharePoint (requires scanner) |
| Managed cloud apps | Via Defender for Cloud Apps |
| Non-Microsoft connected apps (preview) | Box, Dropbox, Google Workspace, Salesforce |

**Inline web traffic:** separate policies protect data sent to unmanaged cloud and AI apps (for example ChatGPT, Gemini, DeepSeek, consumer Copilot) through Edge for Business or the network, using collection policies. The network option is pay-as-you-go.

**Policy creation in the Purview portal:**
```
Microsoft Purview portal (purview.microsoft.com)
→ Data loss prevention
→ Policies
→ + Create policy

Steps:
1. Choose template or custom
2. Name and describe policy
3. Select locations (workloads)
4. Configure conditions (SITs, classifiers, EDM, labels)
5. Configure actions (notify user, block, encrypt, restrict access)
6. Set policy mode: Simulation → Active
7. Review and create
```

**Policy conditions examples:**
```
Condition: Content contains any of these sensitive info types
  → Credit Card Number [High confidence] [min count: 1]
  → U.S. Social Security Number [Medium confidence] [min count: 1]

Condition: Content is shared with people outside my organization

Condition: Sensitivity label is "Highly Confidential"
  → Combines label-based protection with content inspection

Condition: From domain is NOT in [approved-partner.com, trusted-vendor.com]
  → Allows known partners while blocking unknown external recipients
```

**Policy actions:**
```
For Exchange (email):
  → Block sending the message
  → Block sending but allow override with justification
  → Send notification to user
  → Generate incident report (send to security team)
  → Encrypt the email (apply OME)
  → Restrict access (sender only / specified people)

For SharePoint/OneDrive:
  → Block access to the content
  → Block people from sharing
  → Notify the user
  → Generate incident report

For Endpoint:
  → Audit (log only)
  → Block with override
  → Block
  → Per activity: restrict to allowed apps, allowed printers, allowed domains
```

### Endpoint DLP

Endpoint DLP extends DLP enforcement to Windows 10/11 and macOS devices managed by Intune or onboarded to Defender for Endpoint.

**Onboarding endpoints:**
```
Option 1: Intune (MDM)
  → Intune admin center → Endpoint security → Microsoft Purview DLP onboarding

Option 2: Defender for Endpoint
  → Defender portal → Settings → Endpoints → Onboarding
  → Same onboarding package enables Endpoint DLP

Option 3: SCCM/Group Policy (legacy)
  → Deploy onboarding script via SCCM or GPO
```

**Endpoint DLP activities monitored:**

| Activity | Description | Can Block |
|---|---|---|
| Upload to cloud | Uploading files to web via browser | Yes (per domain) |
| Copy to USB / removable media | Copying files to USB drives | Yes |
| Copy to network share | Copying to UNC paths | Yes |
| Print | Printing files to any printer | Yes (per printer group) |
| Copy to clipboard | Copying content to clipboard | Yes (per app) |
| Copy to unallowed app | Moving data to unauthorized apps | Yes (per app group) |
| Remote desktop | Copying files via RDP clipboard | Yes |
| Screen capture | Taking screenshots (macOS) | Limited |

**Sensitive app groups and domain groups:**
```
Browser allowed domains:
  → Settings → Endpoint DLP settings → Browser and domain restrictions
  → Add allowed upload domains (e.g., company SharePoint, approved vendors)
  → Block uploads to all other domains for sensitive content

Unallowed app groups:
  → Define which apps are "unallowed" (personal email apps, personal cloud sync clients)
  → DLP will block copy/paste of sensitive data into these apps

Printer groups:
  → Define approved printers (office fleet) vs. unallowed printers
  → Block printing sensitive data to personal home printers or unknown printers
```

**macOS Endpoint DLP requirements:**
- One of the three latest released macOS versions
- Restricted-apps policies are supported on Windows, not macOS
- Preparing for macOS 27 permission changes needs client version 101.26072 or later
- Microsoft Purview compliance extension for Safari, Chrome, Firefox
- Full Disk Access permission granted to Microsoft Defender
- Intune or JAMF enrollment required

### Adaptive Protection

Adaptive Protection integrates Insider Risk Management (IRM) risk scores with DLP enforcement. Higher-risk users automatically receive stricter DLP policies.

**How it works:**
```
1. Insider Risk Management assigns risk levels to users based on IRM policy triggers
   (tiers below are illustrative; use the level names shown in Adaptive Protection settings, e.g. Elevated)

2. Adaptive Protection creates dynamic DLP policy conditions:
   IF riskLevel is lowest tier   THEN warn
   IF riskLevel is middle tier   THEN block with override
   IF riskLevel is Elevated      THEN block, no override

3. Risk level resets automatically when IRM clears the user's risk score
```

**Adaptive Protection setup:**
1. Enable Insider Risk Management (Microsoft 365 E5, Microsoft Purview Suite, or the E5 Insider Risk Management add-on)
2. Configure IRM policies (data theft, leaks, policy violations)
3. Enable Adaptive Protection in IRM settings
4. Create Adaptive Protection-enabled DLP policies in Purview DLP
5. Map IRM risk levels to DLP policy tiers

### Copilot DLP

Select the **Microsoft Copilot, Copilot Chat, and Copilot Cowork** location in a custom policy (selecting it disables all other locations in that policy).

| Condition | Action | Status |
|---|---|---|
| Content contains sensitivity labels | Prevent processing of labeled files and emails | Not marked preview |
| Content contains SITs | Prevent web searches | Not marked preview |
| Content contains SITs | Prevent processing of the prompt | Preview |
| Email received from external users | Prevent processing | Preview; not supported for Cowork |

Rules:
- Never mix SIT and sensitivity-label conditions in one rule; use separate rules.
- Only typed prompt text is scanned, not files uploaded into the prompt.
- Label blocking covers files and emails sent on or after January 1, 2025; not calendar invites.
- Use simulation mode first; policy changes can take up to four hours.
- Copilot only surfaces content the user can already access. DLP does not fix oversharing.

Other AI apps are covered by inline web traffic policies (see Policy locations).

### Activity Explorer and Content Explorer

**Activity Explorer:**
- Purview portal → Data classification → Activity explorer
- Shows DLP events, label changes, and sensitive content activities
- Filter by: activity type, location, user, SIT, label, date range
- Use for: DLP incident investigation, policy effectiveness review, trend analysis

**Key activities tracked:**
```
DLP: PolicyMatched, PolicyTipDisplayed, SensitiveDataRemoved
Labels: LabelApplied, LabelChanged, LabelRemoved, LabelRecommendationAccepted
Endpoint: FileCreated, FileCopied, FileDeleted, FileRenamed, FilePrinted
```

**Content Explorer:**
- Shows where sensitive data exists across M365
- Browse by SIT type or label
- Drill into locations (Exchange, SharePoint, OneDrive, Teams, Endpoints)
- Use for: data discovery, scoping DLP policies, compliance reporting
- Requires: Content Explorer Content Viewer role to see actual content

### PowerShell Reference

```powershell
# Connect to Security & Compliance PowerShell
Connect-IPPSSession -UserPrincipalName admin@contoso.com

# List all DLP policies
Get-DlpCompliancePolicy | Select-Object Name, Mode, Workload, Enabled

# Get policy details including rules
Get-DlpComplianceRule -Policy "PII Protection Policy" | 
    Select-Object Name, BlockAccess, NotifyUser, ReportSeverityLevel

# Create a DLP policy (PowerShell)
New-DlpCompliancePolicy -Name "Credit Card Policy" `
    -ExchangeLocation All `
    -SharePointLocation All `
    -OneDriveLocation All `
    -Mode TestWithoutNotifications  # Start in simulation

# Add a rule to the policy
New-DlpComplianceRule -Name "Credit Card Rule" `
    -Policy "Credit Card Policy" `
    -ContentContainsSensitiveInformation @{Name="Credit Card Number"; minCount=1; minConfidenceLevel=85} `
    -BlockAccess $true `
    -NotifyUser "LastModifiedBy"

# Enable a policy (change from test to enforce)
Set-DlpCompliancePolicy -Identity "Credit Card Policy" -Mode Enable

# Legacy detail report; if unavailable in your tenant, export from Activity Explorer
Get-DlpDetailReport -StartDate (Get-Date).AddDays(-30) -EndDate (Get-Date) `
    -PageSize 5000 | Export-Csv -Path "dlp_incidents.csv" -NoTypeInformation

# Get EDM data stores
Get-DlpEdmSchema

# Check Endpoint DLP onboarding status (via Defender)
# Use Defender for Endpoint API or portal; not available via IPPS PowerShell
```

### Licensing Requirements

Summary of the Microsoft Purview service description; check it before quoting entitlements.

| Feature | Qualifying licenses |
|---|---|
| DLP for Exchange, SharePoint, OneDrive | Microsoft 365 or Office 365 E3/E5, Business Premium, Purview Suite, certain Plan 2 standalones |
| Teams DLP | Microsoft 365 E5, Purview Suite, or E5 Information Protection & Governance (not Office 365 E5) |
| Endpoint DLP | Microsoft 365 E5, Purview Suite, or E5 Information Protection & Governance |
| Copilot: restrict processing of files and emails | Microsoft 365 or Office 365 E5, Purview Suite, or E5 Information Protection & Governance |
| Copilot: safeguard prompts | Available to all users of Copilot and Copilot Chat |
| Browser DLP for cloud apps | E5-level licenses as above |
| Network DLP for cloud apps | E5-level licenses plus pay-as-you-go billing |
| Adaptive Protection (needs Insider Risk Management) | Microsoft 365 E5, Purview Suite, or E5 Insider Risk Management |
| EDM, custom trainable classifiers, named entity SITs | Treat as E5-level and verify |

### Common Issues and Troubleshooting

**Policy not triggering:**
1. Verify policy is in Active mode (not Simulation)
2. Verify location scope includes the affected workload
3. Check if user is in an excluded group
4. Verify SIT confidence threshold isn't too high for the test content
5. Allow 24-48 hours for new policies to propagate

**Endpoint DLP not logging:**
1. Verify device is onboarded to Defender for Endpoint
2. Check Endpoint DLP settings: Settings → Endpoint DLP settings
3. Verify the device runs Windows 10/11 or one of the three latest macOS releases
4. Check MDE agent health in Defender portal

**High false positive rate:**
1. Review Activity Explorer — understand which SIT is firing
2. Narrow confidence threshold (raise from Medium to High)
3. Add keyword exclusions for known-safe contexts
4. Check for implicit trust issues (internal email headers matching patterns)

**EDM not matching:**
1. Verify data refresh completed successfully (check EDM upload status)
2. Confirm schema field names match the policy SIT configuration
3. Verify the inspected content format matches what was indexed
4. Check token boundaries (EDM matches whole tokens, not substrings)

## Official Vendor Sources
Cite and fetch only these domains for Microsoft Purview DLP / Information Protection; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/purview/whats-new, https://learn.microsoft.com/en-us/purview/dlp-learn-about-dlp, https://learn.microsoft.com/en-us/purview/dlp-microsoft365-copilot-location-learn-about, https://learn.microsoft.com/en-us/office365/servicedescriptions/microsoft-365-service-descriptions/microsoft-365-tenantlevel-services-licensing-guidance/microsoft-purview-service-description, https://learn.microsoft.com/purview/rights-management-how-does-it-work, https://learn.microsoft.com/purview/rights-management-byok, https://learn.microsoft.com/en-us/purview/encryption

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Microsoft documents no PQC for Purview Information Protection / Azure Rights Management: protected content is AES-encrypted, but the tenant root key that wraps it (Microsoft-managed or BYOK in Azure Key Vault, which has no PQC key types) is RSA-2048, and Microsoft's company-wide goal for PQC in its products and services is 2029.

- Always rank label-encrypted files and OME/RMS-protected mail as harvest-now-decrypt-later exposure: ciphertext leaves the tenant with the document, and its protection is only as strong as the RSA tenant key. Never promise users that "encrypted" labels stay confidential for 10+ years.
- Never assume BYOK or Double Key Encryption adds quantum resistance; both still rely on RSA keys. They change who holds the key, not the algorithm.
- Always keep AES-256 (the current Purview default) and watch Message Center/Quantum Safe Program updates for RMS algorithm changes; plan to re-protect long-retention content when PQC wrapping ships.
- Endpoint DLP inspects in the OS/browser before TLS, so hybrid ML-KEM handshakes do not blind it; Windows SChannel hybrid groups (X25519_MLKEM768) arrived in 2026 updates and are off by default, so Microsoft 365 client traffic from Windows apps stays classical until you enable them.

Sources: https://learn.microsoft.com/purview/rights-management-how-does-it-work (fetched 2026-12-05: AES-128/256 content keys, RSA-2048 tenant key) and https://learn.microsoft.com/purview/rights-management-byok (located via search 2026-12-04, not fetched); https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04); https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (replaces the retired tls-supported-groups page). See the `pki` and `overview` skills for standards.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` — Purview DLP architecture, data flow, SIT engine, endpoint DLP agent, Adaptive Protection, Copilot DLP, Activity Explorer deep reference
- `references/encryption.md` — Storage and transport encryption baseline, post-quantum status, actions and vendor sources.

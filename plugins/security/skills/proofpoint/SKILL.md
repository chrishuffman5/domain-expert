---
name: proofpoint
description: "Expert agent for Proofpoint Email Protection. Covers SEG, Targeted Attack Protection, URL Defense, Very Attacked People, TRAP post-delivery remediation, and email DLP. WHEN: \"Proofpoint\", \"Proofpoint SEG\", \"TAP\", \"Targeted Attack Protection\", \"URL Defense\", \"TRAP\", \"Nexus People Risk\", \"Very Attacked People\", \"VAP\", \"Proofpoint quarantine\", \"Proofpoint DLP\"."
license: MIT
---

# Proofpoint Email Protection

This skill covers Proofpoint's email security platform, covering the full product suite: Secure Email Gateway (SEG), Targeted Attack Protection (TAP), URL Defense, Nexus People Risk Explorer, and Threat Response Auto-Pull (TRAP). 
**Current state (as of December 2026):** Proofpoint sells these capabilities as cloud services and bundles that it repackages over time (for example the Collaboration Security Prime packaging), so match module names to the customer's contract and the product terms (https://www.proofpoint.com/us/legal/license/product-terms). Proofpoint completed the acquisition of Hornetsecurity on December 8, 2025 (Microsoft 365 security, backup and compliance, aimed largely at SMB and MSP channels) and has also acquired Acuvity (AI security and governance). The TAP API in use is v2.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **SEG configuration** — Policies, rules, filtering, quarantine management
   - **TAP/URL Defense** — Sandbox configuration, URL rewriting, click tracking
   - **Investigation** — Message trace, TRAP remediation, threat hunting
   - **People risk** — VAP analysis, Nexus People Risk Explorer
   - **DLP/encryption** — Email DLP policies, email encryption (Proofpoint Encryption)
   - **Architecture** — Deployment model, connector configuration, MX setup

2. **Identify the deployment** — Cloud (Proofpoint hosted), on-premises, or hybrid. Cloud API vs. SEG deployment.

3. **Load context** — For architecture and product integration questions, read `references/architecture.md`.

4. **Recommend** — Provide Proofpoint-specific guidance including UI navigation paths, policy rule syntax, and SmartSearch query examples.

## Proofpoint SEG Architecture

### Mail Flow

Proofpoint SEG operates as an inline gateway — the organization's MX record points to Proofpoint's infrastructure, not directly to the mail server.

**Inbound flow:**
```
Internet → Proofpoint SEG (MX: *.pphosted.com) → Filtering → Customer mail server (M365/Google/on-prem)
```

**Outbound flow:**
```
Customer mail server → Proofpoint SEG (SMTP smarthost) → Internet
```

**MX records:** use the tenant-specific hostnames (`*.pphosted.com`) shown in your Proofpoint console or onboarding material; do not copy example hostnames.

**Locking M365 to Proofpoint (prevent SEG bypass):**
In Exchange Admin Center → Mail flow → Connectors:
- Create inbound connector: From "Partner organization" to "Office 365"
- Restrict to Proofpoint IP ranges
- Require TLS

### Filtering Stack (Inbound, in order)

1. **Connection-level filtering** — IP reputation, senderscore, blocklists (Proofpoint and third-party sources)
2. **Reputation scoring** — Dynamic Reputation (DR) — ML-based IP and domain reputation
3. **Anti-virus** — Multiple anti-virus engines
4. **Anti-spam** — Machine learning + rules; configurable spam threshold (score 0-100)
5. **TAP Sandbox** — Detonation for suspicious attachments (if TAP licensed)
6. **URL Defense** — URL rewriting and analysis (if TAP licensed)
7. **Content policies** — Custom rules, DLP, regulatory compliance
8. **Email authentication** — SPF, DKIM, DMARC verification and enforcement

### Policy and Rule Framework

Proofpoint policies are organized hierarchically:

**Policy Routes:** Define which policy applies to which traffic (based on sender domain, recipient domain, IP, etc.)

**Policy (Filter) Rules:** Within a route, rules are processed in order (priority). Each rule can:
- Match on: sender, recipient, subject, body, attachments, headers, authentication results, spam score
- Take action: deliver, quarantine, block, tag subject, add header, redirect, discard, encrypt

**Rule action precedence:** Block > Quarantine > Discard > Encrypt > Deliver (higher severity wins when multiple rules match)

**Quarantine folders:**
- Default: Spam, Bulk, Adult, Virus, Impostor, Phish
- Custom quarantine folders can be created per policy
- Users can access Proofpoint End User Spam Digest (daily email with quarantined message summary)

## Targeted Attack Protection (TAP)

TAP provides sandboxing and URL analysis for advanced threats that evade traditional signature-based detection.

### TAP Attachment Defense

**Supported file types for sandbox detonation:**
- Office documents (`.doc`, `.docx`, `.xls`, `.xlsx`, `.ppt`, `.pptx`, `.xlsm`, `.docm`)
- PDFs
- Archives (`.zip`, `.rar`, `.7z` — one level)
- Executables (`.exe`, `.dll`)
- Scripts (`.js`, `.vbs`, `.ps1`, `.bat`)
- Image files with embedded macros

**Detonation process:**
1. Message arrives with attachment
2. Attachment submitted to TAP sandbox (cloud-based, multiple OS environments)
3. Behavioral analysis: file system, network, process, registry activity
4. Static analysis: code patterns, embedded URLs, macros
5. Verdict returned: Malicious / Suspicious / Clean
6. Action applied per TAP policy

**TAP policies:**
- **Allow on timeout:** If detonation times out, deliver or hold. Recommendation: Hold to prevent time-sensitive attacks.
- **Malicious action:** Quarantine (recommended) — deliver a quarantine notification
- **Suspicious action:** Deliver with warning tag or quarantine

### URL Defense

URL Defense rewrites all URLs at delivery time and performs time-of-click analysis.

**Rewritten URL formats:** `https://urldefense.proofpoint.com/v2/url?u=...` (older v2) and `https://urldefense.com/v3/__<url>__;...` (v3). Decode with Proofpoint's URL Decoder API (`POST https://tap-api-v2.proofpoint.com/v2/url/decode`, documented at https://help.proofpoint.com/Threat_Insight_Dashboard/API_Documentation/URL_Decoder_API) instead of hand-parsing.

**Time-of-click analysis:**
When a user clicks a URL Defense-wrapped link:
1. Request hits Proofpoint URL Defense servers
2. URL checked against Proofpoint's threat intelligence
3. Redirect chain followed, final URL checked
4. Page detonated if unknown/suspicious
5. Block or pass based on verdict

**Click tracking (TAP dashboard):**
- All URL clicks logged with timestamp, user identity, URL, verdict, action
- Used to identify who clicked malicious links post-incident
- Available via API for SIEM integration

**URL Defense bypass list:** Add trusted URLs that should not be rewritten (internal tools, SSO URLs that break with rewriting, banking partner URLs with signature validation).

**Configuring URL Defense policy:**
```
TAP → Email Filtering → URL Defense
- Enable URL rewriting: On
- Rewrite all URLs: On (not just suspicious)
- Follow redirects: On
- Block malicious clicks: On
- Allow suspicious with warning: Configurable
- Permitted click-throughs: Off (strictest)
```

## People Risk and Very Attacked People

Proofpoint's people-risk reporting (Nexus People Risk Explorer and the TAP People views) quantifies which users are targeted. Confirm the current module name in the customer's console.

### Very Attacked People (VAP)

VAP identifies users who are disproportionately targeted by advanced threats (credential phishing, malicious attachments, targeted attacks — not bulk spam).

**VAP calculation factors:**
- Volume of targeted attacks received (weighted by attack sophistication)
- Percentage of attacks in top percentile
- Attack types: credential phishing, malware delivery, BEC
- Time trend (increasing or decreasing targeting)

**Use cases:**
- Prioritize security awareness training for VAPs
- Apply stricter email policies to VAP group (e.g., force sandbox all attachments)
- Provide security coaching to high-VAP executives
- Feed VAP list to incident response prioritization

**VAP API integration:** the TAP People API returns VAPs and top clickers for SIEM, IAM or training workflows. It uses the TAP service principal and secret with HTTP Basic auth (https://help.proofpoint.com/Threat_Insight_Dashboard/API_Documentation/People_API):
```
GET https://tap-api-v2.proofpoint.com/v2/people/vap?window=30&size=100&page=1
GET https://tap-api-v2.proofpoint.com/v2/people/top-clickers?window=30
```
`window` is 14, 30 or 90 days.

### Attack Index

Normalized attack severity scoring per user. Combines:
- Attack volume
- Attack sophistication (TAP sandbox hits weighted more than spam)
- Trend direction
- Historical baseline

Enables comparison across departments and peer groups.

## TRAP — Threat Response Auto-Pull

TRAP automates post-delivery email remediation, removing malicious messages from user mailboxes after they have been delivered.

### How TRAP Works

**Trigger sources:**
1. TAP detection — malicious verdict on delivered message
2. Manual submission by analyst
3. Automated playbook from SIEM/SOAR integration
4. Proofpoint Threat Intelligence feed

**TRAP remediation flow:**
1. Malicious message identified (by hash, message ID, or TAP verdict)
2. TRAP queries mail server for all mailboxes containing the message
3. TRAP connects to mail server via API (the mail platform's APIs, for example Microsoft Graph for Microsoft 365 and the Gmail API for Google Workspace)
4. Message moved to Deleted Items or permanently deleted based on policy
5. Forwarded copies (if message was forwarded by user) also remediated
6. Audit trail maintained for all actions

**TRAP for M365:**
```
TRAP → Microsoft Graph API → Exchange Online mailboxes
Authentication: Service account or app registration with Mail.ReadWrite permission
```

**TRAP for Google Workspace:**
```
TRAP → Gmail API → Google Workspace mailboxes
Authentication: Service account with domain-wide delegation
```

### TRAP Abuse Mailbox Integration

TRAP can automate processing of user-reported phishing (from abuse/phishing@example.com mailbox):

1. Users forward suspicious emails to phishing@example.com
2. TRAP monitors the abuse mailbox
3. TRAP analyzes reported messages
4. If confirmed malicious: automatically remediate from all mailboxes
5. If uncertain: route to analyst queue
6. Always send reporter feedback (confirmed phish / not malicious)

**Abuse mailbox workflow configuration:**
- Define disposition rules (malicious threshold for auto-remediation)
- Configure reporter notifications
- Set escalation to Proofpoint or analysts for borderline cases
- Track reporter accuracy over time (gamification for security awareness)

## Email DLP

Proofpoint Email DLP scans outbound email (and optionally inbound) for sensitive data.

### Policy Configuration

**Data types (built-in):**
- Credit card numbers (Luhn algorithm)
- Social Security Numbers
- HIPAA-regulated terms (PHI indicators)
- PCI DSS cardholder data
- GDPR personal data identifiers
- Financial data (ABA routing numbers, IBAN, SWIFT)

**Custom dictionaries:**
Define organization-specific sensitive terms, product names, project code names. Weight terms by sensitivity level.

**DLP actions:**
- **Quarantine:** Hold for compliance review
- **Block:** Reject with NDR
- **Encrypt:** Automatically encrypt the message (requires Proofpoint Encryption)
- **Tag:** Add header or subject prefix for downstream processing
- **Notify:** Alert sender, manager, compliance officer
- **Log only:** Record match without blocking (for monitoring/baselining)

**DLP policy example — SSN detection:**
```
Rule: Outbound SSN Detection
Match: Body or attachment contains SSN pattern (9-digit format) AND count >= 5
Action: Quarantine to "DLP Review" folder
Notification: Alert compliance@example.com
Exception: If recipient is HR@example.com or Payroll@example.com
```

## Proofpoint Encryption

On-demand or policy-based email encryption for regulatory compliance.

**Delivery styles:**
- **Portal delivery:** the recipient gets a notification and reads the message in the Proofpoint Secure Reader portal.
- **S/MIME / PGP:** certificate or key based encryption where configured. Confirm the options licensed for the tenant.

**Auto-encryption triggers:**
- DLP policy match (encrypt instead of block)
- Keyword in subject (e.g., [ENCRYPT], CONFIDENTIAL)
- Recipient domain in encryption list (for specific partner relationships)
- User-initiated (Outlook plugin button)

## Proofpoint SIEM Integration

**Log types available:**
- **Message logs:** All processed messages, filtering decisions, scores
- **Tap Syslog (SIEM format):** Threat events, click events, blocked messages
- **TRAP audit logs:** Remediation actions

**Proofpoint SIEM API (TAP):** (https://help.proofpoint.com/Threat_Insight_Dashboard/API_Documentation/SIEM_API)
```
GET https://tap-api-v2.proofpoint.com/v2/siem/all?format=json&sinceSeconds=3600
Authorization: Basic {base64(servicePrincipal:secret)}
```
Each request covers between 30 seconds and 1 hour, and data can be fetched at most about one week back, so poll continuously and checkpoint. Related paths: `/v2/siem/clicks/blocked`, `/v2/siem/clicks/permitted`, `/v2/siem/messages/blocked`, `/v2/siem/messages/delivered`, `/v2/campaign/ids`, `/v2/forensics`.

Response includes: `messagesDelivered`, `messagesBlocked`, `clicksPermitted`, `clicksBlocked`

**Supported SIEM integrations:**
- Splunk (Proofpoint App for Splunk, available on Splunkbase)
- Microsoft Sentinel (Proofpoint connector)
- IBM QRadar (Proofpoint DSM)
- Generic syslog CEF format

## SmartSearch — Message Investigation

Proofpoint's SmartSearch provides detailed message tracing and filtering.

**Key search fields:**
- `sender` — From address or domain
- `recipient` — To address or domain
- `subject` — Subject line (supports wildcards)
- `disposition` — delivered, quarantined, discarded, blocked
- `message_id` — RFC 2822 Message-ID header value
- `routing` — Policy route matched
- `spam_score` — Score range filter
- `date_range` — Time window

**Investigation workflow:**
1. SmartSearch → locate message by sender/recipient/subject/date
2. View message details: headers, filtering decisions, rule matches, scores
3. View related messages: same campaign, same sender, same attachment hash
4. Take action: release from quarantine, block sender, submit to TAP
5. Export message for forensic analysis

## Official Vendor Sources
Cite and fetch only these domains for Proofpoint; anything else needs owner vetting.
- Vendor: Proofpoint, Inc.
- Domains: `www.proofpoint.com`, `help.proofpoint.com`
- Key pages: https://www.proofpoint.com/sites/default/files/data-sheets/pfpt-us-ds-encryption-architecture.pdf, https://www.proofpoint.com/us/legal/trust/email-dlp-and-email-encryption, https://help.proofpoint.com/Proofpoint_Essentials/Email_Security/Administrator_Topics/How_TLS_Delivery_Occurs

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Proofpoint publishes no PQC statement: neither the Proofpoint Encryption Architecture brief (AES-256 with RSA-2048) nor the Email DLP/Encryption trust page mentions it (both fetched 2026-12-05). PQC for Proofpoint is decided by the PPS/PoD MTA TLS stack (inbound/outbound STARTTLS) and by Proofpoint Encryption's key management.

- Always check what the PoD MX negotiates: `openssl s_client -starttls smtp -connect <your-pod-mx>:25 -groups X25519MLKEM768` (OpenSSL 3.5+). If it fails, key exchange is classical and SMTP captured today is harvest-now-decrypt-later exposed.
- Keep Require TLS / TLS fallback rules for regulated partners and enforce MTA-STS/DANE; TLS stripping is a bigger present risk than quantum.
- Proofpoint Encryption (pull/portal, S/MIME, PGP) uses classical RSA/ECC key wrapping; never present it as long-term confidentiality for 10+ year data. S/MIME PQC needs SMC-013-era certificates and CMS ML-KEM client support (see `email-security`).
- Ask Proofpoint for its PQC roadmap for PoD TLS and Encryption key management and record it in your crypto inventory.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load for deep product architecture knowledge:

- `references/architecture.md` — Proofpoint SEG architecture, TAP Nexus threat intelligence, URL Defense formats, TRAP API integration, Proofpoint on-premises vs. cloud deployment.
- `references/encryption.md` — Storage and transport encryption baseline, post-quantum status, actions and vendor sources.

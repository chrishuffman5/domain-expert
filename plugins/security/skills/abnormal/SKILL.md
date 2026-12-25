---
name: abnormal
description: "Expert agent for Abnormal AI (formerly Abnormal Security). Covers API-based behavioral AI email protection, BEC detection, vendor email compromise, account takeover, and native M365/Google Workspace integration without MX changes. WHEN: \"Abnormal Security\", \"Abnormal AI\", \"behavioral email security\", \"BEC detection\", \"vendor email compromise\", \"VEC\", \"API email security\", \"account takeover email\", \"Abnormal SIEM\"."
license: MIT
---

# Abnormal AI (formerly Abnormal Security)

This skill covers Abnormal AI's email security platform. Abnormal uses behavioral AI and API integration (no MX change required) to detect sophisticated attacks that evade traditional secure email gateways — primarily BEC, vendor email compromise, supply chain fraud, and account takeover.

**Current state (as of December 2026):** the company renamed from Abnormal Security to Abnormal AI (https://abnormal.ai/newsroom/press-releases/announcing-abnormal-ai) and positions the product as a behavioral security platform that goes beyond email, including account takeover protection and security posture management for Microsoft 365. It is SaaS with no customer version number; check https://abnormal.ai/platform/whats-new for current modules. API hostnames and some product assets still use the older name.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Deployment** — API integration, permissions, M365/Google setup
   - **BEC/VEC detection** — Behavioral AI, attack signals, detection tuning
   - **Account takeover (ATO)** — Detection, remediation, signals
   - **Investigation** — Case analysis, threat log review, SIEM integration
   - **Policy/configuration** — Detection thresholds, safe senders, remediation actions
   - **Reporting** — Attack briefings, SOC feed, executive reporting

2. **Identify the mail platform** — Abnormal supports Microsoft 365 and Google Workspace. Deployment and detection capabilities vary.

3. **Apply behavioral AI context** — Abnormal's core differentiation is behavioral modeling. Understanding the signals that drive its detections is key to investigation and tuning.

## Deployment Architecture

### No MX Change Required

Abnormal connects entirely via platform APIs — no MX record modification, no DNS change, no disruption to mail flow.

**Integration method:**
- **M365:** Microsoft Graph API (via Azure App Registration with admin consent)
- **Google Workspace:** Gmail API + Directory API (via Service Account with domain-wide delegation)

**Onboarding:** API connection is quick; allow a baselining period before judging detection quality.

### M365 Integration (Microsoft Graph API)

**Typical Microsoft Graph application permissions** (the authoritative list is the one on the admin consent screen and current setup guide; review it before approving):
```
Microsoft Graph - Application Permissions:
- Mail.ReadWrite            # Read and delete messages (for remediation)
- Mail.Read                 # Read message content for analysis
- MailboxSettings.Read      # Detect forwarding rules, OOF, delegates
- User.Read.All             # User directory, roles, attributes
- Group.Read.All            # Group membership (detect unusual recipients)
- AuditLog.Read.All         # Sign-in logs for ATO detection
- Directory.Read.All        # Org structure (reporting relationships)
- SecurityEvents.Read.All   # Microsoft security alerts correlation
- Policy.Read.All           # Conditional access, MFA status
```

**Data accessed:**
- Email messages (metadata + content for analysis)
- User sign-in logs (for ATO detection via impossible travel, new locations)
- Mailbox rules (detect suspicious forwarding rules post-compromise)
- Additional sources depending on licensed modules

### Google Workspace Integration

**Typical service account scopes** (confirm against the current setup guide):
```
https://www.googleapis.com/auth/gmail.readonly        # Read messages
https://www.googleapis.com/auth/gmail.modify          # Remediate messages
https://www.googleapis.com/auth/admin.directory.user.readonly  # User directory
https://www.googleapis.com/auth/admin.reports.audit.readonly   # Audit logs
```

**Domain-wide delegation** required — the service account must be authorized to act on behalf of all users in the organization.

## Behavioral AI Detection Model

### Identity Graph and Behavioral Baseline

Abnormal builds a unique behavioral profile for every identity in the organization (employees, contractors, vendors, third parties who email your users).

**Per-identity signals profiled:**
- Typical email communication patterns (who they email, frequency, times)
- Writing style (vocabulary, sentence structure, formality)
- Geographic sending locations
- Device and browser fingerprints
- Time-of-day patterns
- Communication relationship graph (have these two people emailed before?)
- Subject line patterns
- Link and attachment sending behaviors

**Organization-level signals:**
- Organizational hierarchy (reporting relationships from directory)
- Finance team members and roles
- Common payment/invoice processes
- Internal communication norms

**Baselining period:** Abnormal analyzes historical email to build baselines. New messages are scored against this model.

### BEC Detection Signals

Abnormal's BEC detection identifies attacks based on behavioral deviation, not signatures.

**Social engineering signals:**
- Urgency + secrecy combination ("please handle this before EOD, don't mention to others")
- Unusual action request (wire transfer, gift cards, invoice payment change)
- Financial keywords in context of unusual sender relationship
- Request to take action outside normal business processes

**Identity signals:**
- Sender's writing style deviates significantly from established baseline
- Message tone inconsistent with prior communication history
- Sender's normal patterns (location, time, device) not matching this message
- Reply-to address different from From address (common in CEO fraud)

**Relationship signals:**
- No prior communication between sender and recipient
- Low-frequency relationship suddenly sending high-importance financial request
- Message references a recent company event (acquisition, merger) — indicates targeted research

**Technical signals:**
- SPF/DKIM/DMARC failures (surface to detection model, though Abnormal also catches authenticated BEC)
- Domain lookalike (Abnormal includes character analysis of sender domain)
- Free email account impersonating executive (exec@gmail.com instead of exec@company.com)

### Vendor Email Compromise (VEC) Detection

VEC is among the hardest attacks to detect because the attacker has compromised a legitimate vendor's email account — DKIM passes, the domain is real, the sender is trusted.

**Abnormal's VEC approach:**

**Vendor profile baseline:**
Abnormal builds behavioral models for frequent external senders, not just internal identities. The model learns:
- How vendor X normally formats invoice emails
- What attachments they typically send
- Their normal account numbers and payment references
- Communication patterns with your AP team

**VEC attack signals:**
- Account number, routing number, or payment instructions changed from established pattern
- Request to update payment details (deviates from established vendor behavior)
- Message sent from a new geographic location or IP range
- Slight writing style change (attacker's style vs. victim's normal style)
- Request urgency or deadline unusual for this vendor relationship
- New email thread referencing invoice (not a reply to existing thread)

**VEC investigation flow:**
1. Abnormal flags message as VEC risk with explanation
2. Analyst reviews: What changed from established pattern?
3. Verify via out-of-band channel (phone vendor using known number)
4. If confirmed: Remediate message, alert AP team, notify vendor

### Account Takeover (ATO) Detection

Abnormal monitors post-authentication behaviors to detect when a legitimate account has been compromised.

**ATO trigger signals:**
- **Impossible travel:** Login from city A, then city B, within a timeframe impossible by travel (e.g., New York + London within 2 hours)
- **New country:** Login from a country the user has never accessed from
- **New ASN/IP:** Access from an ISP or IP range not seen in user's history
- **Anonymous network:** Login through Tor exit node, known VPN exit IP, or datacenter IP
- **MFA bypass patterns:** Conditional access policy change, legacy authentication enabled
- **Unusual session properties:** Unusual user agent, new device fingerprint

**Post-compromise indicators:**
- Inbox rule created: Forward all email to external address
- Inbox rule created: Delete messages containing "phish", "fraud", "security", "unusual" (attacker hiding evidence)
- Delegate access granted to external account
- Mass email sent to external recipients
- OAuth app granted mail access permissions
- Password change or MFA device added

**Abnormal's ATO response:**
- Alert generated with full compromise chain (login signals + behavioral changes)
- Recommended actions: Disable user session, force password reset, review inbox rules
- Integration with identity providers (Entra ID, Okta) for automated account suspension

## Attack Analysis and Case Management

### Abnormal Portal — Case Review

Each detected attack creates a case in the Abnormal portal with:

**Attack summary:**
- Attack type (BEC, VEC, ATO, phishing, malware, etc.)
- Reason for detection (which signals triggered)
- Confidence score
- Remediation status

**Why Abnormal flagged it:**
Abnormal provides plain-language explanation of detection reasoning:
> "This message was flagged because the sender 'CEO Name' has never previously emailed the recipient 'AP Manager', the request involves a wire transfer of $47,000, and the reply-to address (attacker@gmail.com) differs from the From address."

**Message details:**
- Full email content (headers, body, attachments)
- Authentication results (SPF/DKIM/DMARC)
- Sender behavioral profile deviation
- Similar historical messages from sender for comparison

**Timeline view:**
Multi-stage attacks (e.g., initial reconnaissance, then wire transfer request) shown in a unified timeline.

### Remediation Actions

**Automatic remediation:**
Abnormal can automatically remediate detected attacks. Set behavior by attack type in the portal; do not assume specific score thresholds.

**Manual remediation:**
From the case, analysts can:
- Move message to junk or delete
- Add sender to blocklist
- Trigger user notification
- Initiate ATO response workflow

**Remediation API:** threats and cases are managed by posting an action to the object (allowed values are in the API documentation):
```
POST https://api.abnormalplatform.com/v1/threats/{threatId}
Authorization: Bearer {api_key}
Body: {"action": "<action>"}
```

## SIEM and SOAR Integration

### Abnormal Security API

REST API for integration with SIEM/SOAR platforms.

**Authentication:**
```
Authorization: Bearer {api_key}
```
API keys generated in Abnormal portal under Settings → Integrations.

**Key endpoints** (base `https://api.abnormalplatform.com/v1`):
```
GET  /threats                          # Detected threats
GET  /threats/{threatId}               # Threat detail and messages
POST /threats/{threatId}               # Act on a threat
GET  /cases                            # Account takeover cases
GET  /cases/{caseId}                   # Case detail
GET  /cases/{caseId}/analysis          # Analysis and timeline
POST /cases/{caseId}                   # Act on a case
GET  /abusecampaigns                   # User-reported (abuse mailbox) campaigns
GET  /vendors, /vendor-cases           # Vendor email compromise context
GET  /employee/{email}                 # Employee profile (also /identity, /logins)
```

For push-style alerting, confirm the available integrations in the portal.

**SIEM integrations (native):**
- Splunk (Abnormal App for Splunk)
- Microsoft Sentinel (Abnormal connector)
- Palo Alto Cortex XSOAR (playbook integration)
- ServiceNow (ticket creation)

### SOC Email Threat Feed

Abnormal provides a SOC-level threat feed with:
- All detected attacks with full context
- IOCs (sender IPs, domains, URLs, file hashes)
- MITRE ATT&CK tactic mapping for each attack
- Time to detect and time to remediate metrics

**Splunk integration example:**
```
index=abnormal_security source="abnormal:cases"
| where attack_type="BEC"
| stats count by sender_domain
| sort -count
```

## Reporting and Executive Visibility

### Attack Briefings

Abnormal generates automated attack briefings (daily/weekly) showing:
- Total attacks detected and remediated
- BEC attacks by type (wire fraud, gift cards, credential phishing)
- Estimated financial risk prevented (calculated from attack context)
- Top targeted employees
- Attack trend vs. previous period

### CISO Dashboard

Board-ready metrics:
- Email risk posture score
- BEC risk by department
- Top 10 most targeted employees
- Vendor ecosystem risk (VEC exposure)
- ATO events detected

## Abnormal vs. SEG Comparison

The difference is architectural. Compare specific products and licensed modules for detection capability, since gateway vendors also sell API-based and identity protection add-ons.

| Aspect | Gateway (MX) deployment | Abnormal (API) |
|---|---|---|
| Deployment | MX record change | API connection, no MX change |
| Point of action | Before delivery | After delivery (detect and remediate) |
| URL rewriting | Commonly offered | Not part of the API model |
| Internal mail visibility | Only mail routed through the gateway | Mailbox-level via API |
| Mail platforms | Any SMTP mail server | Cloud mail APIs (M365, Google Workspace) |

**Best practice:** Deploy Abnormal alongside EOP/Defender for O365 (or alongside a SEG). The layers complement each other — SEG handles bulk spam, malware, and signature-based phishing; Abnormal handles behavioral BEC, VEC, and ATO that evades signature-based tools.

## Official Vendor Sources
Cite and fetch only these domains for Abnormal; anything else needs owner vetting.
- Vendor: Abnormal AI (formerly Abnormal Security)
- Domains: `abnormal.ai`, `abnormalsecurity.com`, `files.abnormalsecurity.com`
- Key pages: https://abnormal.ai/trust-center , https://files.abnormalsecurity.com/production/files/Abnormal-AI-Product-Privacy-Guide.pdf

## Post-Quantum Cryptography (PQC)

As of 2026-12-05: No PQC statement in Abnormal's Trust Center or Product Privacy Guide; the guide describes transport as TLS 1.2 with a 2048-bit RSA key (classical). Abnormal is API-based and carries no SMTP traffic, so PQC is decided by the Microsoft Graph / Gmail API endpoints and Abnormal's own cloud, not by Abnormal policy.

- Mail-flow PQC belongs to the mail platform (`defender-o365`) or SEG (`proofpoint`, `mimecast`); Abnormal cannot add or remove it.
- The OAuth grant and tokens Abnormal holds have read/write mailbox scope; protect them with conditional access and review consent regularly. Token signing is classical everywhere today; forgery is a later, not HNDL, risk.
- Ask the vendor which key-exchange groups its API connectors and console negotiate (hybrid ML-KEM X25519MLKEM768 or classical) and record it in your crypto inventory.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

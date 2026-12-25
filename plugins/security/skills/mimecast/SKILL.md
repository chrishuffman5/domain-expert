---
name: mimecast
description: "Expert agent for Mimecast Email Security. Covers SEG, targeted threat protection, email continuity, DMARC analyzer, awareness training, and archiving/compliance. WHEN: \"Mimecast\", \"Mimecast SEG\", \"Mimecast URL protection\", \"Mimecast impersonation\", \"Mimecast continuity\", \"Mimecast DMARC\", \"Mimecast archive\", \"Mimecast awareness training\"."
license: MIT
---

# Mimecast Email Security

This skill covers Mimecast's cloud-based email security platform covering the Secure Email Gateway, Targeted Threat Protection (TTP), Email Continuity, DMARC Analyzer, Security Awareness Training, and Mimecast Archive.

**Current state (as of December 2026):** Mimecast's gateway product is Email Security Cloud Gateway, with Email Security Cloud Integrated as the API-based M365 option. Integrations are moving from API 1.0 to API 2.0 (OAuth 2.0): creation of generic API 1.0 applications stays available only until the end of 2026 (https://mimecastsupport.zendesk.com/hc/en-us/articles/43572890309651-API-Integrations-API-1-0-End-of-Life-Project-Extension-Aug-2025). Build everything new on API 2.0 and inventory any 1.0 integrations now.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Gateway configuration** — Policy rules, anti-spam/malware, content examination
   - **TTP (Targeted Threat Protection)** — URL protection, attachment protection, impersonation protection
   - **Email continuity** — Outage scenarios, emergency inbox, sync
   - **DMARC Analyzer** — DMARC deployment, report aggregation, enforcement journey
   - **Archive/compliance** — Retention policies, legal hold, eDiscovery
   - **Awareness training** — Phishing simulations, training campaigns

2. **Identify the Mimecast plan** — Email Security Cloud Gateway (MX-based), Email Security Cloud Integrated (M365 API-based), Advanced Email Security, or the full suite with Archive.

3. **Recommend** — Provide guidance with Mimecast Administration Console (MAC) navigation paths, policy priority concepts, and PowerShell/API references where applicable.

## Gateway Architecture

### Mail Flow

Mimecast operates as an inline SEG with MX records pointing to Mimecast's infrastructure.

**MX records (varies by region):**
```
; US
example.com  MX  10  us-smtp-inbound-1.mimecast.com.
example.com  MX  20  us-smtp-inbound-2.mimecast.com.

; EU
example.com  MX  10  eu-smtp-inbound-1.mimecast.com.
```

**Mimecast data centers:** US, EU, UK, South Africa, Australia, Canada — customer selects region for data residency compliance.

**M365 direct injection:** Mimecast delivers to M365 using the tenant's direct MX (`tenant.mail.protection.outlook.com`) via a Smart Host connector. Lock M365 inbound connector to Mimecast IPs to prevent SEG bypass.

### Policy Framework

Mimecast policies are evaluated in priority order (1 = highest priority). Policies apply based on sender/recipient matching.

**Policy types:**
- **Anti-Spam and Virus** — Inbound scanning, scoring thresholds
- **Anti-Spoofing** — SPF/DKIM/DMARC enforcement + Mimecast's own DMARC check
- **Content Examination** — DLP rules, keyword scanning, attachment filtering
- **Attachment Management** — Extension blocking, sandboxing integration
- **URL Rewriting** — TTP URL protection configuration
- **Impersonation Protection** — Display name/domain lookalike detection

**Policy evaluation order:**
For each policy type, the first matching policy wins. Policies can be scoped to:
- All internal/external senders
- Specific sender domains
- Specific recipient addresses or groups
- Address groups and managed senders lists

### Anti-Spam and Anti-Malware

**Spam scanning:** policy definitions control detection sensitivity and the action for spam and bulk/graymail (hold, tag, bounce or deliver). Take the available levels from the console rather than assuming score thresholds.

**Anti-malware engines:** Mimecast uses multiple anti-virus engines.

**Dangerous file types:** Pre-defined list of blocked extensions; customizable. Similar to Proofpoint's common attachments filter.

## Targeted Threat Protection (TTP)

TTP is Mimecast's advanced threat protection layer, covering URLs, attachments, and impersonation.

### TTP URL Protection

All URLs in inbound emails are rewritten to route through Mimecast's URL scanning service.

**Rewritten URL format:**
```
https://protect-{region}.mimecast.com/s/<encoded-url>?d=<domain>&c=<campaign>&p=...
```

**Time-of-click analysis:**
- URL reputation checked at click time
- Redirect chains followed
- Sandboxing of unknown/suspicious pages
- Block or allow based on verdict

**Policy settings:**
- **Scan level:** Aggressive / Relaxed — affects false positive rate
- **Inbound messages:** Enable for all inbound email from external senders
- **Internal messages:** Optional — catches compromised internal account links
- **Browser isolation:** Route suspicious URLs through isolated browser (add-on)

**User experience on block:** Mimecast presents a block page with the organization's branding. Can configure override option for users to report a false positive.

### TTP Attachment Protection

**Sandbox detonation:** Attachments are detonated in Mimecast's multi-layer sandbox.

**Supported formats:** Office documents, PDFs, archives, executables.

**Actions:**
- **Safe file (transcription):** Convert Office documents to a safe PDF/HTML version, deliver immediately. Prevents macro execution — balances security with zero delay.
- **Sandbox:** Hold while detonating; deliver clean or block malicious
- **Block:** Block all attachments of specified types

**Safe file delivery:** the document is converted to a clean format and delivered immediately, with the original released after sandbox verdict. Similar in concept to MDO's Dynamic Delivery.

### TTP Impersonation Protection

Protects against display name spoofing and domain lookalike attacks.

**Detection methods:**
- Display name similarity matching (CEO/CFO names from directory)
- External sender using internal display names
- Domain lookalike analysis (similar to MDO impersonation detection)
- "New domain" detection (domains less than 30 days old)
- Internal domain impersonation (sending from outside but appearing internal)

**Configuration:**
1. Populate the list of protected names (executives, finance team)
2. Configure action: Tag subject, move to quarantine, block, or deliver with warning
3. Enable internal impersonation protection separately
4. Add trusted senders exceptions (PR agencies, vendors)

**Safety tips:** Similar to MDO — visual indicators shown to end users when impersonation is suspected.

## Email Continuity

Mimecast's Email Continuity service maintains email access during primary mail server outages.

### How Continuity Works

**Normal operation:**
```
Mimecast SEG → Deliver to M365/Exchange (direct)
                       ↓
              Messages spooled in Mimecast continuity store
              (retention of the continuity copy depends on the subscription)
```

**During M365 outage:**
```
Inbound email → Mimecast SEG → Held in continuity queue
                               Users redirect to emergency inbox
                               
Outbound email → From emergency inbox via Mimecast
```

**Emergency inbox:**
- Accessible via Mimecast Personal Portal (web browser)
- Mimecast mobile app (iOS/Android)
- Mimecast Outlook plugin (Windows, Mac)
- Recent mail available during an outage (window depends on the subscription)

**Sync on recovery:**
When M365 comes back online:
1. Mimecast detects M365 availability (DNS + SMTP probe)
2. Held inbound messages delivered to M365
3. Messages sent via emergency inbox synced to Sent Items
4. Resolution confirmed by automated health checks

**RTO / RPO:** take recovery commitments from the contract SLA, and test continuity activation before relying on it.

### Continuity for Compliance

Continuity spool is separate from Mimecast Archive. For compliance purposes, Mimecast Archive captures messages independently of the continuity spool.

## DMARC Analyzer

Mimecast DMARC Analyzer is a stand-alone or add-on product for DMARC deployment and management.

### Feature Set

**Aggregate report ingestion:** Automatically receives and parses RUA reports from all major mail providers (Google, Microsoft, Yahoo, Comcast, etc.).

**Dashboard views:**
- **Email streams:** All identified sending sources with authentication status
- **Compliant vs. non-compliant:** Volume breakdown, trend over time
- **Threat summary:** Unauthorized senders trying to use the domain
- **Top senders:** Largest volume sources, pass/fail rates

**Enforcement journey tracking:**
DMARC Analyzer guides organizations through the `p=none → quarantine → reject` journey:
1. Current published policy shown on dashboard (the `pct` tag was removed from DMARC by RFC 9989; do not plan percentage ramps)
2. Recommendations engine identifies remaining non-compliant senders
3. Step-by-step policy tightening with risk assessment
4. Automated alerts when new senders appear or pass rates drop

**Sender guidance:** For identified legitimate senders failing DMARC, Mimecast provides setup guides for common ESPs (HubSpot, Salesforce, Mailchimp, etc.).

**BIMI readiness check:** Shows whether DMARC policy is sufficient for BIMI (quarantine or reject) and provides BIMI setup guidance.

### Subdomain DMARC Management

Separate subdomains each need their own `_dmarc` records or inherit from the organizational domain. DMARC Analyzer shows subdomains identified in sending data and their authentication status.

**Subdomain policy (`sp=`):**
```
_dmarc.example.com TXT "v=DMARC1; p=reject; sp=quarantine; ..."
```
`sp=` applies to subdomains not covered by their own DMARC record.

## Mimecast Archive

Mimecast Archive provides cloud-based email archiving for compliance, legal hold, and eDiscovery.

### Architecture

**Capture:** All inbound, outbound, and internal email is captured at the Mimecast gateway (before delivery). Users cannot delete archived copies.

**Storage:** Encrypted at rest; immutable storage with tamper-evident audit trail.

**Retention:** Configurable retention policies (1 year, 7 years, indefinitely). Automatic deletion after retention period.

**Compression:** Mimecast uses single-instance storage — duplicate messages (same hash) stored once.

### eDiscovery and Legal Hold

**Legal hold:** Mark specified custodians under legal hold — messages preserved regardless of retention policy, cannot be expired.

**Search:**
- Keyword search (full-text search of message body and attachments)
- Sender/recipient/date range filters
- Subject line, attachment filename
- Tag-based filtering

**Export formats:** PST, EML, MSG, CSV with metadata.

**Audit trail:** All search and export actions logged with user identity, timestamp, search criteria.

### eDiscovery API

Mimecast Archive provides REST API for integration with legal discovery platforms (Relativity, Nuix, Everlaw):
```
POST https://api.services.mimecast.com/api/archive/get-message-list
Authorization: Bearer <access_token>
Body: {"data": [{"start": "2024-01-01", "end": "2024-01-31", "searchReason": "litigation-hold-001"}]}
```

## Security Awareness Training

Mimecast Security Awareness Training (acquired Ataata) provides adaptive training and phishing simulation.

### Key Features

**Adaptive training:** Machine-learning-based training engine adjusts training difficulty and frequency based on individual user risk scores.

**Phishing simulations:**
- Pre-built templates (thousands of templates mimicking real campaigns)
- Custom template creation
- Spear phishing simulations using LDAP user data
- Reporting on: click rate, credential submission rate, reporting rate

**Training content:** 2-4 minute microlearning videos. Topics: phishing, password hygiene, data handling, social engineering, remote work security.

**Risk scoring:** Per-user risk score based on:
- Phishing simulation failure rate
- Training completion
- Threat exposure (if integrated with TTP)

## PowerShell and API

**API 2.0 authentication (use this):** create an API application in the Administration Console, then use the OAuth 2.0 client credentials flow (migration guide: https://developer.services.mimecast.com/api-1-0-to-2-0-migration-guide):
```powershell
$token = Invoke-RestMethod -Method Post -Uri 'https://api.services.mimecast.com/oauth/token' `
  -Body @{ grant_type = 'client_credentials'; client_id = $ClientId; client_secret = $ClientSecret }
$headers = @{ Authorization = "Bearer $($token.access_token)" }
```
Tokens are short-lived; renew them based on `expires_in`.

**API 1.0 (legacy, being retired):** HMAC-SHA1 signed requests with application ID and key plus access and secret keys (`Authorization: MC ...`, `x-mc-date`, `x-mc-app-id`). Do not build new integrations on it.

**Common API endpoints:**
```
POST /api/message-finder/search        # Message trace/search
POST /api/archive/get-message-list     # Archive search
POST /api/ttp/url/get-logs             # URL click logs
POST /api/ttp/attachment/get-logs      # Attachment sandbox logs
POST /api/account/get-account          # Account information
POST /api/user/get-internal-users      # Directory listing
```

**Mimecast for Outlook (Outlook plugin):**
Provides users with: Archive search, spam management, large file send, email signature, and security awareness reporting button — all accessible from within Outlook.

## Official Vendor Sources
Cite and fetch only these domains for Mimecast; anything else needs owner vetting.
- Vendor: Mimecast
- Domains: `mimecast.com`, `www.mimecast.com`, `developer.services.mimecast.com`, `mimecastsupport.zendesk.com` (vendor knowledge base)
- Key pages: https://mimecast.com/company/mimecast-trust-center/technical-and-organizational-measures/email-and-web-security-services

## Post-Quantum Cryptography (PQC)

As of 2026-12-05: no PQC statement in Mimecast's trust center technical and organizational measures (fetched 2026-12-05). As a SEG, Mimecast terminates inbound and outbound SMTP TLS, so its MTA TLS stack decides whether mail hops get hybrid ML-KEM.

- Always test your Mimecast MX and outbound delivery: `openssl s_client -starttls smtp -connect <mimecast-mx>:25 -groups X25519MLKEM768` (OpenSSL 3.5+); a failure means classical key exchange and HNDL exposure for captured mail.
- Keep enforced TLS policies for sensitive partner domains and publish MTA-STS/DANE; Mimecast DMARC Analyzer helps with DKIM, but DKIM stays RSA/Ed25519 (no PQ DKIM standard).
- The archive is long-retention data: confirm at-rest encryption is AES-256 and ask Mimecast how archive keys are wrapped and on what PQC roadmap.
- See `email-security` for SMTP/S/MIME PQC standards and the `pki` and `overview` skills for algorithm detail.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

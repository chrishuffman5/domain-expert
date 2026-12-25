---
name: google-workspace
description: "Expert skill for Google Workspace administration. Covers Admin Console, Gmail enterprise features, Google Vault, GCDS directory sync, GAM CLI, Drive/Shared Drives, Meet, Chat, licensing, security (2SV, Context-Aware Access, DLP), and migration. WHEN: \"Google Workspace\", \"G Suite\", \"Gmail admin\", \"Google Admin Console\", \"Google Vault\", \"GCDS\", \"GAM\", \"Google Drive admin\", \"Shared Drives\", \"Google Meet admin\", \"Context-Aware Access\", \"Google DLP\", \"Workspace licensing\", \"Business Starter\", \"Enterprise Plus\", \"Google Groups admin\", \"Apps Script\", \"Google Workspace migration\", \"GWMME\". Do NOT use for Entra ID / on-prem AD identity architecture depth — that's the `entra-id` or `ad-ds` skill in the `security` plugin; this skill covers Workspace-side directory sync configuration only."
license: MIT
---

# Google Workspace Administration

This skill covers Google Workspace administration across the full platform: Admin Console, Gmail enterprise features, Google Vault, identity and security (2SV, SSO, Context-Aware Access), directory sync (GCDS, SCIM), automation (GAM, Admin SDK, Apps Script), Drive/Shared Drives governance, and migration.

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for account model, OUs, services, licensing, identity integration
   - **Best practices** -- Load `references/best-practices.md` for security hardening, governance, DLP, Vault configuration, backup
   - **Troubleshooting** -- Load `references/diagnostics.md` for email delivery, sync failures, security alerts, API errors
   - **Email security (SPF/DKIM/DMARC)** -- Use the `email-security` skill (`security` plugin)
   - **M365 comparison or migration** -- Use the `m365` or `exchange` skill

2. **Identify the plan** -- Features depend on license: Business Starter/Standard/Plus, Enterprise Standard/Plus. Check in Admin Console > Billing > Subscriptions.

3. **Load context** -- Read the relevant reference file before answering.

4. **Analyze** -- Apply Google Workspace-specific reasoning: OU-based policy inheritance, group-based access control, service-level on/off switches, trust rules for sharing.

5. **Recommend** -- Provide Admin Console navigation paths, GAM commands, API examples, or Apps Script where appropriate.

6. **Verify** -- Suggest validation steps: Admin Console > Reporting > Audit logs, email log search, GAM commands.

## Core Architecture

### Account Model

- Account (tenant) identified by primary domain, maps 1:1 to Google Cloud organization
- Up to 600 domains (primary + alias + secondary)
- OUs: Hierarchical containers for users. Settings inherit downward, overridable per child OU.
- Users belong to exactly one OU. Groups allow multi-membership for access control.

### Core Services

| Service | Key Admin Controls |
|---|---|
| Gmail | Routing, compliance, S/MIME, CSE, advanced phishing protection |
| Drive | Sharing policies, trust rules, Shared Drives, DLP |
| Meet | Recording, live streaming, attendance reporting |
| Chat | Spaces, external messaging, DLP, history controls |
| Calendar | Resource booking, working location, appointment scheduling |
| Vault | Retention rules, legal holds, eDiscovery, exports |
| Groups | Distribution lists, collaborative inboxes, security groups |

### Identity Options

| Method | Use Case |
|---|---|
| Cloud-only | New cloud-native organizations |
| GCDS (Google Cloud Directory Sync) | On-prem AD sync to Google Workspace |
| Entra ID SCIM provisioning | Entra ID as identity source, near-real-time push |
| SAML SSO (third-party IdP) | Entra ID, Okta, Ping as IdP for authentication |

## Key Operations

### User Management via GAM

Use GAM7 (7.52.03 was the newest release listed in November 2026) and its documented `shareddrive` keywords. Older guides use `teamdrive`.

```bash
# List all users
gam print users

# Create user
gam create user jdoe@example.com firstname Jane lastname Doe password TempPass123! changepassword on org "/Employees/Engineering"

# Suspend user
gam update user jdoe@example.com suspended on

# Bulk update from CSV
gam csv users.csv gam update user ~email suspended off

# Move user to different OU
gam update user jdoe@example.com org "/Employees/Finance"

# Grant an admin role across the account, then list assignments
gam create admin jdoe@example.com "<role name>" customer
gam show admins
```

### Gmail Configuration

**Admin Console paths:**
- Routing: Apps > Google Workspace > Gmail > Routing
- Compliance: Apps > Google Workspace > Gmail > Compliance
- Safety: Apps > Google Workspace > Gmail > Safety (phishing/malware protection)
- Authentication: Apps > Google Workspace > Gmail > Authenticate email (SPF/DKIM)

### Google Vault

```
Admin Console > Apps > Google Workspace > Vault (or vault.google.com)

Retention rules:
- Set by OU, service, or custom search query
- Duration: 1 to 36,500 days
- Covered: Gmail, Calendar, Drive (including Meet recordings and Sites), Chat, Groups, Voice, Gemini app

Legal holds:
- Create Matter > Add Hold
- Apply by account, OU, or search criteria
- Holds override retention rules

eDiscovery:
- Create Matter > Search > Export
- Search across Gmail, Calendar, Drive, Chat, Groups, Voice, Gemini app
- Export: MBOX (Gmail), native files (Drive), JSON (Chat)
```

### Shared Drive Management

```bash
# List all Shared Drives
gam print shareddrives

# Create Shared Drive
gam create shareddrive "Project Alpha"

# Add member
gam add drivefileacl shareddriveid:SHAREDDRIVE_ID user jdoe@example.com role contentmanager

# Audit Shared Drive permissions
gam print shareddriveacls
```

### DKIM Configuration

Admin Console > Apps > Google Workspace > Gmail > Authenticate email:
1. Select domain
2. Click "Generate new record" (2048-bit recommended)
3. Add the TXT record to DNS
4. Click "Start authentication"

```bash
# Verify the published record
dig +short TXT google._domainkey.example.com
```

## Licensing

Storage is pooled across the organization, not fixed per user.

| Plan | Pooled storage/user | Vault | Advanced DLP | Data Regions |
|---|---|---|---|---|
| Business Starter | 30 GB | No | No | No |
| Business Standard | 2 TB | No | No | At rest, one organization-wide policy |
| Business Plus | 5 TB | Yes | No | At rest, one organization-wide policy |
| Enterprise Standard | 5 TB | Yes | Yes | At rest, one organization-wide policy |
| Enterprise Plus | 5 TB | Yes | Yes | At rest and processing, per OU or group |

- Gemini is included in every Business and Enterprise plan: Business Starter gets the Gemini app and Gmail; the higher plans add Docs, Sheets, Slides, Meet, Chat and Calendar.
- List prices per user per month: Starter $7, Standard $14, Plus $22; Enterprise is by quote. Confirm the billing basis and current promotions before quoting.
- Sources (fetched 2026-12-25): https://knowledge.workspace.google.com/admin/getting-started/editions/compare-business-editions, https://knowledge.workspace.google.com/admin/getting-started/editions/compare-enterprise-editions, https://workspace.google.com/pricing

## Security

### 2-Step Verification

Admin Console > Security > 2-step verification:
- Enforce for all users with security keys or passkeys (phishing-resistant)
- Google now enforces 2SV for all Workspace admin accounts, in a gradual rollout with about 60 to 90 days of notice. Admins who do not enroll lose mobile app access after 15 days and web access after 30. Admins who sign in through SSO also need 2SV on the Google account
- Super admins: Enroll in Advanced Protection Program (APP)

### Context-Aware Access (Enterprise)

Access policies based on device, identity, IP, geography:
- Admin Console > Security > Access and data control > Context-Aware Access
- Apply to Drive, Gmail, Cloud Console, SAML apps

### DLP (Enterprise)

Admin Console > Security > Access and data control > Data protection:
- Gmail DLP: Quarantine, block, warn, BCC to audit
- Drive DLP: Block external sharing, warn, revoke shares
- Built-in detectors: Credit cards, SSNs, passport numbers, IBAN
- Custom detectors: Regex + keyword proximity

## Migration

### Google Workspace to M365

- Use the Google Workspace migration built into Exchange Online (see the `exchange` skill) or a third-party tool (BitTitan, CloudM). Google's own tools, including GWMME, only move data into Google Workspace
- Migrates: Email, calendar, contacts
- Does NOT migrate: Chat history, Meet recordings, Google Sites

### M365 to Google Workspace

- Use Google's data import service in the Admin console: data import for about 1 to 1,000 users, advanced data import for larger moves
- GWMME still supports Exchange Online, on-premises Exchange, IMAP and PST sources
- Do not plan on Google Workspace Migrate for Microsoft 365 sources: from the end of 2026 it no longer supports Exchange Online, SharePoint Online or OneDrive. It still covers on-premises Exchange 2010 to 2019, SharePoint 2010 to 2016, file shares and Box
- Source: https://knowledge.workspace.google.com/admin/migrate/google-workspace-migration-product-matrix (page dated 2026-12-17, fetched 2026-12-25)
- GCDS for directory sync from AD
- Entra ID SCIM for cloud-to-cloud identity sync
- Coexistence: Configure dual delivery / split routing during migration

### IMAP Migration

- Use data import in the Admin console (formerly the data migration service) or GWMME
- Email-only; no calendar or contacts
- Useful for generic IMAP sources (Zimbra, Dovecot, etc.)

## Official Vendor Sources
Cite and fetch only these domains for Google Workspace; anything else needs owner vetting.
- Vendor: Google
- Domains: `support.google.com`, `knowledge.workspace.google.com`, `workspace.google.com`, `cloud.google.com`, `github.com/GAM-team` (GAM only)
- Key pages: https://knowledge.workspace.google.com/admin/domains/set-up-mx-records-for-google-workspace, https://knowledge.workspace.google.com/admin/users/google-cloud-directory-sync-release-notes, https://workspace.google.com/learn-more/security/security-whitepaper/page-4/, https://support.google.com/a/answer/14326936, https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap

## Post-Quantum Cryptography (PQC)

As of 2026-12, Google states that its googleapis.com endpoints negotiate hybrid ML-KEM, which covers the Admin SDK, Gmail API and Drive API calls that GAM, GCDS and scripts make; admins have no PQC setting, and Gmail's MX-to-MX STARTTLS behaviour was not confirmed [UNVERIFIED].

- Always run API clients on a PQ-capable runtime, or the client leg stays classical: Python/OpenSSL 3.5+ for GAM [UNVERIFIED for packaged GAM builds], GCDS ships its own Java 8 runtime (Azul Zulu 1.8.0, per the 5.0.45 release notes), so treat it as classical and do not expect a host JDK upgrade to change it, Node only on a release that bundles OpenSSL 3.5 [UNVERIFIED which], Go 1.24+ with `go.mod` `go` >= 1.24.
- Always test inbound mail yourself: `openssl s_client -starttls smtp -connect smtp.google.com:25 -groups X25519MLKEM768`.
- Treat hosted S/MIME and client-side encryption (CSE) as classical key wrapping; the CSE admin page (2026-12-05) states no key algorithm and no PQC, so long-retention encrypted mail and Drive files are harvest-now-decrypt-later exposed.
- Keep DKIM at RSA-2048; no PQ DKIM standard exists (see `email-security`).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

Sources: https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent); https://support.google.com/a/answer/14326936 (fetched 2026-12-05).

## Cross-References

| Topic | Skill | When |
|---|---|---|
| M365 admin | `m365` | Platform comparison, migration to/from M365 |
| Exchange | `exchange` | Exchange to Google migration, hybrid coexistence |
| Email security | `email-security` (`security` plugin) | SPF/DKIM/DMARC, phishing defense |
| Postfix | `postfix` | Postfix relay for Google Workspace outbound |

## Reference Files

- `references/architecture.md` -- Account model, OUs, licensing, core services (Gmail, Drive, Meet, Chat, Calendar, Vault, Groups), identity integration (GCDS, SCIM, SAML), Admin SDK, APIs, Apps Script. **Load when:** architecture questions, API usage, identity sync.
- `references/best-practices.md` -- Security hardening (2SV, APP, SSO, CAA), governance (sharing, DLP, trust rules), Vault configuration, backup strategy, endpoint management. **Load when:** security review, governance planning, Vault setup.
- `references/encryption.md` -- At-rest baseline, client-side encryption (editions, coverage, key service), Gmail TLS/MTA-STS, PQ status, actions, sources. **Load when:** encryption, CSE, TLS, PQC questions.
- `references/diagnostics.md` -- Email delivery issues (email log search, routing problems), GCDS sync failures, security alerts, API errors, Drive sharing issues, device management problems. **Load when:** troubleshooting delivery, sync errors, security incidents.

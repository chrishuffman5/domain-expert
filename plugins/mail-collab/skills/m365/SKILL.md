---
name: m365
description: "Expert skill for Microsoft 365 tenant administration — mail, collaboration, and compliance surfaces. Covers licensing, Conditional Access policy assignment, Microsoft Purview compliance, DLP, sensitivity labels, eDiscovery, admin centers, Microsoft Graph, Intune, and Teams/SharePoint governance. WHEN: \"Microsoft 365\", \"M365\", \"Office 365\", \"O365\", \"Conditional Access\", \"Purview\", \"sensitivity labels\", \"DLP\", \"eDiscovery\", \"M365 licensing\", \"E3\", \"E5\", \"Business Premium\", \"Intune\", \"Microsoft Graph\", \"Connect-MgGraph\", \"Teams admin\", \"SharePoint admin\", \"tenant setup\", \"Secure Score\", \"PIM\". Do NOT use for Entra ID conditional access policy internals, identity architecture, or hybrid identity sync depth — that's the `entra-id` skill in the `security` plugin."
license: MIT
---

# Microsoft 365 Administration

This skill covers Microsoft 365 tenant administration across the platform: licensing, security (Defender, Conditional Access), compliance (Purview), collaboration (Teams, SharePoint), endpoint management (Intune), and automation (Graph API, PowerShell). Read the reference files below for architecture, setup, and troubleshooting detail.

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for tenant model, service endpoints, identity integration, admin center map
   - **Best practices** -- Load `references/best-practices.md` for tenant setup, security hardening, compliance configuration, backup strategy
   - **Troubleshooting** -- Load `references/diagnostics.md` for sign-in failures, license errors, sync issues, service health
   - **Exchange-specific** -- Use the `exchange` skill for mailbox management, transport rules, hybrid, migration
   - **Email security** -- Use the `email-security` skill (`security` plugin) for SPF/DKIM/DMARC, Defender for O365 deep dive
   - **Entra ID identity depth** -- Use the `entra-id` skill (`security` plugin) for Conditional Access policy design, hybrid identity sync internals

2. **Identify the license tier** -- Many features depend on license level (E1/E3/E5, Business Basic/Standard/Premium). Check with `Get-MgSubscribedSku`.

3. **Load context** -- Read the relevant reference file before answering.

4. **Analyze** -- Apply M365-specific reasoning: license prerequisites, admin role requirements, Conditional Access policy interactions, compliance retention priority rules.

5. **Recommend** -- Provide concrete PowerShell commands (Graph SDK or Exchange Online module) and Admin Center navigation paths.

6. **Verify** -- Suggest validation steps: test sign-in, check Secure Score, verify policy application, audit log search.

## Core Architecture

### Tenant Model

A Microsoft 365 tenant is a dedicated Entra ID instance underpinning all M365 services. One tenant, multiple services.

**Key identifiers:**
- Tenant GUID (globally unique)
- Default domain: `tenant.onmicrosoft.com`
- Custom verified domains

### Identity Options

| Method | Infrastructure | SSO | Recommendation |
|---|---|---|---|
| Cloud-only | None | Entra ID native | New cloud-first orgs |
| Password Hash Sync | Entra Connect | Seamless SSO | Default for hybrid |
| Pass-through Auth | Entra Connect + PTA agents | Seamless SSO | Real-time on-prem auth validation |
| Federation (AD FS) | AD FS + WAP servers | Full AD FS SSO | Only if smart card/cert required |

### Admin Centers

| Portal | URL | Scope |
|---|---|---|
| M365 Admin Center | `admin.microsoft.com` | Users, groups, licenses, billing, health |
| Exchange Admin Center | `admin.exchange.microsoft.com` | Mailboxes, mail flow, migration |
| Security (Defender) | `security.microsoft.com` | Threat protection, email security |
| Purview Compliance | `purview.microsoft.com` | Retention, DLP, eDiscovery, audit |
| Entra ID | `entra.microsoft.com` | Identity, Conditional Access, PIM |
| SharePoint Admin | `<tenant>-admin.sharepoint.com` | Sites, sharing, storage |
| Teams Admin | `admin.teams.microsoft.com` | Teams policies, voice, devices |

## Licensing

### Enterprise Plans

| Feature | E1 | E3 | E5 |
|---|---|---|---|
| Desktop Office apps | No | Yes | Yes |
| Exchange mailbox | 50 GB | 100 GB | 100 GB |
| Archive mailbox | 50 GB | Auto-expanding to 1.5 TB | Auto-expanding to 1.5 TB |
| Entra ID tier | Free | P1 | P2 |
| Defender for O365 | No (time-of-click URL checks only) | Plan 1 (added 2026) | Plan 2 |
| Purview compliance | Basic | E3 level | Advanced (E5) |
| eDiscovery | Standard | Standard | Premium |

List prices per user per month with Teams, in effect since 2026-07-01 and applied at renewal: Office 365 E1 $10, E3 $26, E5 $41; Microsoft 365 E3 $39, E5 $60, F1 $3, F3 $10; Business Basic $7, Standard $14, Premium $22. Versions without Teams cost less. Microsoft 365 E7 ("Frontier Suite") sits above E5. Confirm the price before quoting it.

The same 2026 update added Intune Remote Help, Advanced Analytics and Plan 2 to Microsoft 365 E3; Security Copilot, Endpoint Privilege Management, Cloud PKI and Enterprise Application Management to E5; and 50 GB of mailbox to the Business plans (100 GB total).

Source: https://www.microsoft.com/en-us/licensing/news/2026-m365-packaging-pricing-updates (fetched 2026-12-25)

### License Management

```powershell
# Connect to Graph
Connect-MgGraph -Scopes "User.Read.All", "Directory.ReadWrite.All"

# View available licenses
Get-MgSubscribedSku | Select SkuPartNumber, ConsumedUnits, @{N='Available';E={$_.PrepaidUnits.Enabled - $_.ConsumedUnits}}

# Assign license to user
$skuId = (Get-MgSubscribedSku | Where {$_.SkuPartNumber -eq "ENTERPRISEPACK"}).SkuId
Set-MgUserLicense -UserId "user@contoso.com" -AddLicenses @(@{SkuId=$skuId}) -RemoveLicenses @()

# Group-based licensing (Entra P1 required)
$group = Get-MgGroup -Filter "displayName eq 'M365-E3-Users'"
Set-MgGroupLicense -GroupId $group.Id -AddLicenses @(@{SkuId=$skuId}) -RemoveLicenses @()
```

## Key Operations

### Conditional Access

```powershell
# Create MFA policy for all users
$policy = @{
    displayName = "Require MFA for All Users"
    state = "enabled"
    conditions = @{
        users = @{
            includeUsers = @("All")
            excludeUsers = @("break-glass-account-id")
        }
        applications = @{ includeApplications = @("All") }
    }
    grantControls = @{
        operator = "OR"
        builtInControls = @("mfa")
    }
}
New-MgIdentityConditionalAccessPolicy -BodyParameter $policy
```

**Break-glass accounts:** a Conditional Access exclusion does not exempt them from Microsoft's own mandatory MFA for the Azure, Entra, Intune and Microsoft 365 admin portals. Give them a FIDO2 passkey or certificate, never a password alone.

**Essential policies:**
1. Require MFA for all administrators
2. Require MFA for all users (or risk-based with P2)
3. Block legacy authentication (IMAP, POP3, SMTP AUTH)
4. Require compliant device for corporate apps
5. Block high-risk countries/regions

### Purview Compliance

```powershell
# Connect to Security & Compliance
Connect-IPPSSession -UserPrincipalName admin@contoso.com

# Create retention policy
New-RetentionCompliancePolicy -Name "7-Year Financial Records" -ExchangeLocation All -SharePointLocation All
New-RetentionComplianceRule -Name "7-Year Rule" -Policy "7-Year Financial Records" -RetentionDuration 2556 -RetentionComplianceAction Keep

# Create DLP policy
New-DlpCompliancePolicy -Name "PCI-DSS Protection" -ExchangeLocation All -SharePointLocation All -Mode Enable
New-DlpComplianceRule -Name "Credit Card Rule" -Policy "PCI-DSS Protection" `
    -ContentContainsSensitiveInformation @(@{Name="Credit Card Number"; minCount=1}) `
    -BlockAccess $true -NotifyUser "SiteAdmin"

# Create eDiscovery case (needs a search session and module 3.9.0+)
Connect-IPPSSession -UserPrincipalName admin@contoso.com -EnableSearchOnlySession
New-ComplianceCase -Name "Litigation-2026-001" -CaseType AdvancedEdiscovery
```

### User Management

```powershell
# Create user
$passwordProfile = @{Password="TempP@ss!"; ForceChangePasswordNextSignIn=$true}
New-MgUser -DisplayName "Jane Smith" -UserPrincipalName "jsmith@contoso.com" `
    -MailNickname "jsmith" -AccountEnabled $true -PasswordProfile $passwordProfile -UsageLocation "US"

# Disable account
Update-MgUser -UserId "user@contoso.com" -AccountEnabled $false

# Check sign-in logs
Get-MgAuditLogSignIn -Filter "userPrincipalName eq 'user@contoso.com'" -Top 50
```

### Service Health Monitoring

```powershell
Connect-MgGraph -Scopes "ServiceHealth.Read.All"
Get-MgServiceAnnouncementHealthOverview | Select Service, Status
Get-MgServiceAnnouncementIssue -Filter "status ne 'resolved'" | Select Title, Service, Status
```

## Official Vendor Sources
Cite and fetch only these domains for Microsoft 365; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `support.microsoft.com`, `www.microsoft.com`, `status.cloud.microsoft`
- Key pages: https://learn.microsoft.com/en-us/entra/identity/authentication/concept-mandatory-multifactor-authentication, https://learn.microsoft.com/en-us/powershell/exchange/exchange-online-powershell-v2, https://learn.microsoft.com/en-us/purview/customer-key-overview, https://learn.microsoft.com/en-us/purview/exchange-online-uses-tls-to-secure-email-connections, https://learn.microsoft.com/en-us/exchange/security-and-compliance/how-dane-secures-email

## Post-Quantum Cryptography (PQC)

As of 2026-12, PQC for M365 is decided by Microsoft's service endpoints, not tenant settings: the Exchange Online TLS documentation does not mention PQC or ML-KEM, and Microsoft's stated goal is to transition its products and services to PQC by 2029.

- Always test rather than assume: `openssl s_client -starttls smtp -connect <tenant>.mail.protection.outlook.com:25 -groups X25519MLKEM768` for inbound mail, and the browser DevTools Security panel for Outlook on the web and SharePoint.
- Always enforce TLS on partner connectors and publish MTA-STS. Purview Message Encryption and sensitivity-label encryption use RSA-based RMS key wrapping, so long-retention labelled content is harvest-now-decrypt-later exposed (see `purview-dlp`).
- Client leg: Windows clients using SChannel offer hybrid groups only after they are enabled (off by default); Edge and Chrome offer them by default.
- Mail-flow and DKIM detail: `defender-o365`; standards: `email-security`, `pki`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

Sources: https://learn.microsoft.com/en-us/purview/exchange-online-uses-tls-to-secure-email-connections (fetched 2026-12-05); https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04 by an earlier agent); https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-04 by an earlier agent).

## Cross-References

| Topic | Skill | When |
|---|---|---|
| Exchange mailboxes | `exchange` | Mailbox management, transport rules, hybrid, migration |
| Email security | `email-security` (`security` plugin) | SPF/DKIM/DMARC, Defender policies, phishing |
| Entra ID identity | `entra-id` (`security` plugin) | Conditional Access policy design, hybrid identity sync internals |
| Google Workspace | `google-workspace` | M365-to-Google migration, platform comparison |
| Postfix relay | `postfix` | On-prem relay for M365 application mail |

## Reference Files

- `references/architecture.md` -- Tenant model, Entra ID integration, service endpoints, Microsoft Graph API, data residency, admin center map, core services (Exchange Online, SharePoint, Teams, OneDrive). **Load when:** architecture questions, tenant planning, Graph API usage.
- `references/best-practices.md` -- Tenant setup checklist, security hardening (CA policies, PIM, break-glass accounts), compliance configuration, backup strategy, monitoring, change management. **Load when:** new tenant setup, security review, compliance planning.
- `references/encryption.md` -- At-rest baseline (BitLocker/DKM), Customer Key DEPs, Exchange Online TLS/DANE/MTA-STS, PQ status, actions, sources. **Load when:** encryption, Customer Key, TLS, PQC questions.
- `references/diagnostics.md` -- Sign-in failures, license assignment errors, sync issues, service health troubleshooting, Conditional Access debugging, audit log search. **Load when:** troubleshooting user issues, diagnosing policy problems, investigating incidents.

## Diagnostic Scripts

Ready-made Exchange Online PowerShell audit (read-only Get-* cmdlets) in `scripts/`.

- `scripts/01-mailflow-and-auth-audit.ps1` -- Connectors, risky transport rules, DKIM/domain posture

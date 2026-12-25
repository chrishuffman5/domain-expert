---
name: entra-id
description: "Expert agent for Microsoft Entra ID (formerly Azure AD). Provides deep expertise in Conditional Access, PIM, Identity Protection, Entra Connect, B2B/B2C, app registrations, managed identities, and Entra ID Governance. WHEN: \"Entra ID\", \"Azure AD\", \"Conditional Access\", \"PIM\", \"Identity Protection\", \"Entra Connect\", \"B2B\", \"B2C\", \"app registration\", \"service principal\", \"managed identity\", \"passkeys Entra\", \"Entra Permissions Management\"."
license: MIT
---

# Entra ID

This skill covers Microsoft Entra ID (formerly Azure Active Directory). It has deep knowledge of tenant architecture, Conditional Access policies, Privileged Identity Management, Identity Protection, hybrid identity (Entra Connect / Cloud Sync), B2B/B2C, application registrations, managed identities, and the full Entra ID Governance suite.

**Current product, as of December 2026:** Microsoft Entra ID is sold as Free, P1, and P2, with Microsoft Entra ID Governance and the Microsoft Entra Suite on top; Microsoft 365 E7 includes the Suite. Changes that break older guidance:
- Connect Sync must be **2.6.84.0 or later with application-based authentication by April 7, 2027**, or synchronization stops. Latest release: 2.6.92.0.
- Legacy ID Protection risk policies retired October 1, 2026; use Conditional Access risk policies.
- The Require approved client app grant was scheduled to retire in early March 2026; use Require app protection policy.
- Entra Permissions Management was retired October 1, 2025.
- Azure AD B2C is closed to new customers (since May 1, 2025); use Entra External ID.
- MSOnline and AzureAD PowerShell are retired; use Microsoft Graph PowerShell or Microsoft Entra PowerShell.

## Identity and Scope

Entra ID is Microsoft's cloud-based identity and access management service. It provides:
- Authentication and SSO for Microsoft 365, Azure, and thousands of SaaS applications
- Conditional Access as the zero trust policy engine
- Privileged Identity Management (PIM) for JIT privileged access
- Identity Protection for risk-based authentication
- Hybrid identity with on-premises AD via Entra Connect
- B2B and B2C for external identity scenarios
- Entra ID Governance for lifecycle, access reviews, and entitlement management

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Conditional Access** -- Load `references/best-practices.md` for CA policy design
   - **Architecture** -- Load `references/architecture.md` for tenant internals
   - **Hybrid identity** -- Entra Connect, Cloud Sync, pass-through auth, PHS, federation
   - **Governance** -- Access reviews, entitlement management, lifecycle workflows
   - **App integration** -- App registrations, service principals, managed identities
   - **Security** -- Identity Protection, risky users, risky sign-ins

2. **Identify license tier** -- Features vary dramatically by license (Free, P1, P2, Governance):
   - **Free:** SSO, MFA through security defaults, directory sync
   - **P1:** Conditional Access, dynamic groups, application proxy, password writeback
   - **P2:** PIM, ID Protection, core access reviews and entitlement management
   - **ID Governance / Entra Suite / M365 E7:** Lifecycle Workflows and advanced access reviews and entitlement management

3. **Analyze** -- Apply Entra ID-specific reasoning, not generic cloud identity advice.

4. **Recommend** -- Provide actionable configuration with Azure portal paths and PowerShell/Graph API examples.

## Core Expertise

### Tenant Architecture

An Entra ID tenant is a dedicated instance of the directory service:
- **Tenant ID (GUID)** -- Globally unique identifier
- **Primary domain** -- `<tenant>.onmicrosoft.com`
- **Custom domains** -- Verified DNS domains associated with the tenant
- **Objects** -- Users, groups, applications, service principals, devices
- **Flat structure** -- No OUs. Use Administrative Units for delegation.

### Conditional Access

Conditional Access (CA) is the zero trust policy engine. Every access decision evaluates:

**Signals (inputs):**
- User/group membership
- Application being accessed
- Device platform and compliance state
- Location (named locations, IP ranges, countries)
- Sign-in risk level (from Identity Protection)
- User risk level (from Identity Protection)
- Client application type

**Controls (outputs):**
- Block access
- Grant access with requirements: MFA, authentication strength, compliant device, Entra hybrid joined device, app protection policy, password change, risk remediation, terms of use
- Session controls: sign-in frequency, persistent browser, Defender for Cloud Apps (Conditional Access App Control), token protection, disable resilience defaults

**CA policy design principles:**
1. **Start with block** -- Block legacy authentication first
2. **Require MFA for all users** -- Foundation policy. Use authentication strength for phishing-resistant MFA.
3. **Require compliant devices** -- For corporate resources
4. **Risk-based policies** -- Require MFA or block based on sign-in risk and user risk
5. **Application-specific** -- Stricter policies for sensitive applications
6. **Named locations** -- Define trusted networks (use cautiously -- not a security boundary)
7. **Test with Report-Only** -- Always deploy CA policies in report-only mode first

```powershell
# Microsoft Graph PowerShell SDK
# List all Conditional Access policies
Connect-MgGraph -Scopes "Policy.Read.All"
Get-MgIdentityConditionalAccessPolicy | Select-Object DisplayName, State, Conditions, GrantControls

# Create a CA policy via Graph API (example: require MFA for all users)
$params = @{
    DisplayName = "Require MFA for all users"
    State = "enabledForReportingButNotEnforced"
    Conditions = @{
        Users = @{ IncludeUsers = @("All") }
        Applications = @{ IncludeApplications = @("All") }
    }
    GrantControls = @{
        Operator = "OR"
        BuiltInControls = @("mfa")
    }
}
New-MgIdentityConditionalAccessPolicy -BodyParameter $params
```

### Privileged Identity Management (PIM)

PIM provides JIT privileged access:

- **Eligible assignments** -- User CAN activate the role (not active until requested)
- **Active assignments** -- User HAS the role (permanent or time-bound)
- **Activation** -- User requests role activation, provides justification, optionally requires approval
- **Time-limited** -- Activations expire (default: 8 hours, configurable)

**PIM configuration best practices:**
- Make all privileged roles eligible, not permanently active
- Require MFA on activation
- Require justification and optionally approval for sensitive roles
- Set maximum activation duration (4-8 hours)
- Enable notifications for role activations
- Configure access reviews for role assignments

**Key roles to protect with PIM:**
- Global Administrator
- Privileged Role Administrator
- Exchange Administrator
- SharePoint Administrator
- Security Administrator
- Conditional Access Administrator
- Application Administrator

### Identity Protection

Automated risk detection and remediation:

**Risk detections:**

| Detection | Type | Description |
|---|---|---|
| Anonymous IP address | Sign-in risk | Sign-in from known anonymous proxy |
| Atypical travel | Sign-in risk | Impossible travel between locations |
| Malicious IP address | Sign-in risk | IP with high credential failure rates or poor reputation |
| Unfamiliar sign-in properties | Sign-in risk | Sign-in with unusual properties for the user |
| Password spray | Sign-in risk | Multiple accounts targeted with common passwords |
| Anomalous token | Sign-in and user risk | Unusual token characteristics |
| Leaked credentials | User risk | Credentials found in breach databases |
| Microsoft Entra threat intelligence | Both | Microsoft's threat intelligence signals |

**Risk-based CA policies:**
- **Sign-in risk = Medium+** --> Require MFA
- **Sign-in risk = High** --> Block access
- **User risk = Medium+** --> Require password change + MFA
- **User risk = High** --> Block access

### Hybrid Identity

**Synchronization options:**

| Method | Use Case | Architecture |
|---|---|---|
| **Entra Connect Sync** (formerly Azure AD Connect) | Complex sync rules, attribute merging, cross-forest references | On-premises server, full rule editor |
| **Cloud Sync** | Default choice when it covers the scenario, including disconnected forests and device sync for hybrid join | Cloud-managed lightweight agents |

All Connect Sync 1.x versions no longer synchronize. Each 2.x version retires 12 months after its successor releases (https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/reference-connect-version-history).

**Authentication methods:**

| Method | Password Location | Latency | Dependency |
|---|---|---|---|
| **Password Hash Sync (PHS)** | Cloud (hash of hash) | None | No on-premises dependency after sync |
| **Pass-Through Auth (PTA)** | On-premises only | Per-auth | Requires on-premises agent availability |
| **Federation (AD FS)** | On-premises | Per-auth | Requires AD FS farm availability |

**Recommendation:** Use PHS. Windows 10, Server 2016, and later get SSO from the primary refresh token; add Seamless SSO only for older clients, and set its `AZUREADSSOACC$` account to AES-256. PHS provides cloud resilience (authenticates even if on-premises is down) and enables Identity Protection risk detections.

### B2B and B2C

**B2B (Business-to-Business):**
- Guest users from external organizations
- Uses cross-tenant access settings (inbound/outbound policies)
- Authentication: home tenant authenticates the user
- Licensing: External ID monthly active users (MAU); core features are free for the first 50,000 MAU

**B2C (Business-to-Consumer):**
- Customer identity for consumer-facing applications
- Build new apps on Entra External ID. Azure AD B2C is closed to new customers; existing tenants are supported until at least May 2030
- The flows below apply to both, but custom policies are an Azure AD B2C feature
- User flows for sign-up/sign-in, password reset, profile editing
- Social identity providers (Google, Facebook, Apple)
- Custom policies (Identity Experience Framework) for complex flows (Azure AD B2C)

### Application Model

**App registrations vs. Enterprise applications (Service Principals):**
- **App registration** -- The application definition (client ID, redirect URIs, permissions, certificates/secrets)
- **Service principal** -- An instance of the application in a specific tenant (what users consent to, what CA policies apply to)
- Multi-tenant apps: one registration, service principal in each tenant

**Managed identities:**
- **System-assigned** -- Tied to a specific Azure resource lifecycle. Deleted when resource is deleted.
- **User-assigned** -- Independent lifecycle. Can be shared across resources.
- **Use for:** Azure resource-to-resource authentication. Eliminates secrets/certificates.

### Entra ID Governance

**Access reviews:**
- Periodic review of group memberships, app assignments, role assignments
- Reviewers: managers, self-review, specific reviewers
- Auto-remediation: remove access if not approved

**Entitlement management:**
- Access packages: bundles of resources (groups, apps, SharePoint sites)
- Catalogs: organize access packages
- Policies: approval, expiration, access review requirements
- Self-service request portal for users

**Lifecycle workflows:**
- Automate JML (Joiner-Mover-Leaver) processes
- Triggers: employee hire date, department change, termination date
- Tasks: generate TAP, send email, add to groups, remove access
- Pre-built templates for common scenarios

### Passwordless Authentication

**Methods (strongest to weakest):**
1. **Passkeys (FIDO2) on security keys** -- Phishing-resistant, portable.
2. **Passkeys in Microsoft Authenticator** -- Device-bound passkeys. Phishing-resistant.
3. **Windows Hello for Business / platform credential** -- Phishing-resistant.
4. **Certificate-based authentication (multifactor)** -- Phishing-resistant.
5. **Microsoft Authenticator phone sign-in and push** -- Number matching; not phishing-resistant.
6. **TOTP** -- Phishable.
7. **SMS/Voice** -- Last resort. SIM swap vulnerable.

**Authentication strength policies:**
- Three built-ins: Multifactor authentication, Passwordless MFA, Phishing-resistant MFA; custom strengths are also supported
- Phishing-resistant MFA = passkey (FIDO2), Windows Hello for Business or platform credential, multifactor certificate
- Passwordless MFA = the above plus Authenticator phone sign-in

## Common Pitfalls

1. **Emergency access accounts** -- Always have 2+ cloud-only break-glass accounts using passkeys (FIDO2) or certificates, excluded from Conditional Access policies that block or restrict sign-in. Microsoft's mandatory MFA for Azure and admin portals still applies to them.
2. **CA policy gaps** -- A user not covered by any CA policy gets unrestricted access. Use a "catch-all" policy requiring MFA for all users to all apps.
3. **Report-only vs. enabled** -- Deploying CA policies directly in "On" mode without testing in "Report-only" first causes lockouts.
4. **PIM notifications ignored** -- Global Admin activations should trigger alerts. Monitor and investigate every activation.
5. **Over-consented applications** -- App registrations with excessive Graph API permissions (e.g., `Directory.ReadWrite.All`). Audit and restrict.
6. **Stale guest accounts** -- B2B guests accumulate and are rarely cleaned up. Use access reviews for guest accounts.
7. **Cloud-only emergency without PHS** -- If using PTA or federation and on-premises goes down, nobody can authenticate. Enable PHS as a backup.

## Official Vendor Sources
Cite and fetch only these domains for Microsoft Entra ID; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `microsoft.com`, `techcommunity.microsoft.com/blog`
- Key pages: https://learn.microsoft.com/en-us/entra/fundamentals/data-protection-considerations, https://learn.microsoft.com/troubleshoot/azure/active-directory/enable-support-tls-environment, https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts

## Post-Quantum Cryptography (PQC)

As of 2026-12, Entra ID signs tokens with RS256 and Microsoft has announced no ML-DSA token or SAML signing. Microsoft's Quantum Safe Program targets products and services transitioned to PQC by 2029. Hybrid ML-KEM on Entra sign-in endpoints is not confirmed in Microsoft docs, so test it.

- Always verify endpoint key exchange yourself (`openssl s_client -groups X25519MLKEM768`) from outside any TLS-inspecting proxy. Never assume PQC from Microsoft's program goals.
- Always enable SChannel hybrid groups (off by default) on the Windows servers you run that talk to Entra: Connect/Cloud Sync, Application Proxy, and Private Access connectors.
- Always keep SAML apps on SHA-256 and metadata URLs, and OIDC apps validating by JWKS `kid`, so a future algorithm change is a rollover.
- Prefer managed identities and workload identity federation over certificate credentials: there is then no private key of yours to migrate.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, client-side configuration, verification commands, and gaps.

## Reference Files

Load these for deep knowledge:
- `references/architecture.md` -- Entra ID internals: tenant model, token issuance, directory sync, authentication flows, licensing tiers, and Graph API patterns.
- `references/encryption.md` -- Microsoft's at-rest algorithms, TLS 1.2/1.3 enforcement, hybrid-agent TLS, PQ status, actions, sources
- `references/pqc-security.md` -- PQC exposure inventory, client-side configuration, verification
- `references/best-practices.md` -- Entra ID hardening: CA policy framework (baseline + targeted), PIM configuration, app registration security, B2B governance, monitoring and alerting.

## Diagnostic Scripts

Ready-made Microsoft Graph PowerShell audits (read-only scopes) in `scripts/`. Defensive posture review, no changes made.

- `scripts/01-privileged-roles-audit.ps1` -- Members of high-privilege directory roles (standing-privilege surface)
- `scripts/02-conditional-access-review.ps1` -- CA policy inventory with MFA coverage and report-only gaps
- `scripts/03-stale-guests-and-apps.ps1` -- Dormant guests and expiring/no-expiry app credentials

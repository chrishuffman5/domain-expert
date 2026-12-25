---
name: macos-platform-sso
description: "macOS Platform SSO (PSSO): enterprise IdP integration (Okta, Microsoft Entra ID), authentication policies, ADE simplified setup, Tap to Login, device registration prompts and failures, and token management. Covers macOS 13 Ventura through macOS 27 Golden Gate. Use when: \"Platform SSO\", \"PSSO\", \"Okta macOS\", \"Entra ID macOS\", \"macOS SSO\", \"login window SSO\", \"FileVaultPolicy\", \"LoginPolicy\", \"UnlockPolicy\", \"Tap to Login\", \"Registration Required\", \"IdP macOS\". Do NOT use for Entra ID/Okta tenant-side IdP configuration — use the security plugin's IAM skills; this covers the macOS client-side PSSO extension only. Do NOT use for general MDM enrollment — use the `macos-mdm-deployment` skill."
license: MIT
---

# Platform SSO (macOS)

This skill covers macOS Platform SSO across macOS 13 Ventura, 14 Sonoma, 15 Sequoia, 26 Tahoe and 27 Golden Gate (current 27.3.1, checked 2026-12-25). It provides deep knowledge of:

- PSSO architecture: SSO app extension, `com.apple.extensiblesso` payload, `com.apple.configuration.extensible-sso` declaration (27+)
- IdP integration: Microsoft Entra ID (Enterprise SSO plug-in), Okta Verify
- Authentication methods: Password, Secure Enclave key, SmartCard, OpenID (27+)
- Authentication policies (15+): `FileVaultPolicy`, `LoginPolicy`, `UnlockPolicy`, offline and authentication grace periods
- Registration: after profile delivery, or during Setup Assistant with Automated Device Enrollment (26+)
- Shared Macs: on-demand account creation, Authenticated Guest Mode, Tap to Login (26+)
- Diagnostics: `app-sso platform -s`, AppSSO logs, installed profiles

When a question is version-specific, note the relevant differences. When the version is unknown, provide general guidance and flag where behavior varies. For general macOS administration, see the `macos` skill. For broader MDM enrollment, see the `macos-mdm-deployment` skill.

## How to Approach Tasks

Route by request type: **troubleshooting** → `app-sso` diagnostics, log predicates, and the common-issue table; **architecture** → `references/architecture.md`; **macOS 26/27 features** → `references/architecture.md`; **best practices/setup** → `references/best-practices.md`; **health check** → the diagnostic scripts; **policy configuration** → `references/best-practices.md`.

**Identify the macOS version first** — PSSO needs macOS 13+, the `PlatformSSO` dictionary 14+, policies 15+, Setup Assistant registration and Tap to Login 26+, OpenID and the declaration 27+. Then check the IdP, enrollment type, profile, registration state and IdP extension app version. Validate with `app-sso platform -s`, the installed profile and AppSSO logs.

## Core Expertise

### Platform SSO Protocol

PSSO, introduced in macOS 13, extends Extensible SSO so users authenticate with their organizational identity at the login window, not only inside apps and browsers. It needs an SSO extension from the IdP and a device management service that delivers the Extensible SSO configuration.

- **Configuration:** `Type` must be `Redirect` for Platform SSO; PSSO settings live in the `PlatformSSO` dictionary (macOS 14+).
- **Extension:** ships inside the IdP's Mac app, which must be installed first.
- **Keys and tokens:** device signing and encryption keys are created at device registration; the IdP returns tokens (Entra: a Primary Refresh Token, plus Kerberos TGTs if configured).

| `AuthenticationMethod` | Meaning |
|---|---|
| `Password` | IdP password, synced to the local account |
| `UserSecureEnclaveKey` | Secure Enclave-backed user key; local password unchanged |
| `SmartCard` | Smart card |
| `OpenID` | Web-based (OpenID) authentication; macOS 27+, requires `UseSharedDeviceKeys` |

Set it inside `PlatformSSO`. The top-level `AuthenticationMethod` key is deprecated since macOS 14.

### Authentication Policies (Sequoia+)

macOS 15 added `FileVaultPolicy` (Apple silicon), `LoginPolicy` and `UnlockPolicy`. Each is an **array of strings** inside `PlatformSSO`, not a dictionary.

| Value | Effect |
|---|---|
| `AttemptAuthentication` | Try IdP authentication; offline, continue if the local password matches |
| `RequireAuthentication` | IdP authentication required |
| `AllowOfflineGracePeriod` | Allow offline use for `OfflineGracePeriod` seconds after the last successful PSSO login; without it offline access is denied |
| `AllowAuthenticationGracePeriod` | Let not-yet-registered local accounts in for `AuthenticationGracePeriod` seconds after a policy change |
| `RequireTouchID`, `RequireTouchIDOrWatch` | Biometric requirement; `Password` or `UserSecureEnclaveKey` with shared device keys |
| `AllowTouchIDOrWatchForUnlock` | Unlock policy only |
| `AllowOpenIDForTouchIDFallback` | Web login if Touch ID fails |

`AttemptAuthentication` and `RequireAuthentication` apply only to the `Password` method. Always list break-glass accounts in `NonPlatformSSOAccounts`. Full rules and XML: `references/best-practices.md`.

### Supported IdPs

| IdP | Extension identifier | Team ID | App |
|---|---|---|---|
| Microsoft Entra ID | `com.microsoft.CompanyPortalMac.ssoextension` | `UBF8T346G9` | Company Portal 5.2404.0+ |
| Okta | `com.okta.mobile.auth-service-extension` | `B7F62B65BN` | Okta Verify |

For other IdPs, take the identifiers from that vendor's documentation.

### macOS 26 and 27

- **26:** Platform SSO during Automated Device Enrollment, Authenticated Guest Mode, Tap to Login (access key in Apple Wallet).
- **27:** OpenID authentication (including QR code), FileVault support for Authenticated Guest Mode, `WebLoginURLAllowList`, `AllowWebLoginPasswordSync`, the `com.apple.configuration.extensible-sso` declaration.
- **27.2:** `AlwaysUseLoginUI`, `AdditionalHTTPHeaders`.

Details: `references/architecture.md`.

## Troubleshooting Quick Reference

| Symptom | Likely Cause | Resolution |
|---|---|---|
| Registration prompt keeps returning | Registration damaged | macOS 14+: System Settings > Users & Groups > Network Account Server > Edit > Repair |
| Apps still prompt for sign-in | `URLs` missing an IdP login host | Compare `URLs` with the IdP's list |
| Local password still accepted at login | No `LoginPolicy`, grace period, or account excluded | Check the policy array and `NonPlatformSSOAccounts`; macOS 15+ |
| IdP unreachable at FileVault unlock | VPN, relay or 802.1X needed | Make the IdP reachable without them (27 can join another network or captive portal) |
| Extension missing in Setup Assistant | App package still installing | Retry after the app arrives |
| Extension inactive after an update (Entra) | Associated domains stale | `sudo killall swcd`, then `sudo swcutil reset` |

## Common Pitfalls

**1. Installing PSSO manually instead of via MDM**
Deliver PSSO from device management: the `com.apple.extensiblesso` profile (manual install is not allowed) or, on macOS 27+, the `com.apple.configuration.extensible-sso` declaration.

**2. Missing IdP extension app**
The SSO extension app (Company Portal, Okta Verify) must be installed before the PSSO configuration takes effect.

**3. Requiring authentication with no offline plan**
`RequireAuthentication` without `AllowOfflineGracePeriod` and `OfflineGracePeriod` denies offline access.

**4. Expecting FileVaultPolicy on pre-Sequoia macOS**
FileVaultPolicy, LoginPolicy, and UnlockPolicy require macOS 15 Sequoia. On earlier versions, PSSO provides post-login SSO only.

**5. Confusing PSSO with Managed Apple Accounts**
They are separate mechanisms. PSSO authenticates against your IdP; Managed Apple Accounts (formerly Managed Apple IDs) come from Apple Business or Apple School Manager. A user can have PSSO without one.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Components, registration flows, Setup Assistant, guest mode, Tap to Login, the 27 declaration. Read for "how does X work" and macOS 26/27 questions.
- `references/best-practices.md` -- Profile example, policies, grace periods, Entra and Okta setup. Read for configuration and deployment planning.
- `references/encryption.md` -- Storage and transport encryption, post-quantum status, actions and vendor sources. Read for encryption, TLS or PQC questions.

## Diagnostic Scripts

Run these for rapid PSSO assessment:

| Script | Purpose |
|---|---|
| `scripts/01-psso-status.sh` | Profile, IdP app, registration state, IdP reachability, logs |
| `scripts/02-auth-policy-audit.sh` | FileVault/Login/Unlock policies, grace periods, access key and OpenID settings |

## Key Commands Quick Reference

```bash
# Platform SSO state: device configuration, registration, tokens
app-sso platform -s

# Installed profiles (root needed for device profiles)
sudo profiles show -type configuration

# Logs
log stream --predicate 'subsystem == "com.apple.AppSSO"' --level debug
log show --predicate 'subsystem == "com.apple.AppSSO"' --last 2h --info

# Persist debug logs while reproducing, then reset
sudo log config --mode "level:debug,persist:debug" --subsystem "com.apple.AppSSO"
sudo log config --reset --subsystem "com.apple.AppSSO"

# recoveryOS: bypass login policies (12 hours, or until a successful IdP sign-in)
security platformsso bypass-login-policy
```

## macOS PSSO Feature Timeline

| Feature | First Available |
|---|---|
| Platform SSO | macOS 13 Ventura |
| `PlatformSSO` dictionary, on-demand accounts, groups | macOS 14 Sonoma |
| Login, unlock and FileVault policies | macOS 15 Sequoia |
| Device identifiers in attestations | macOS 15.4 |
| Setup Assistant registration, Authenticated Guest Mode, Tap to Login | macOS 26 Tahoe |
| OpenID and QR code, declarative configuration | macOS 27 Golden Gate |
| Platform SSO login UI option, extra HTTP headers | macOS 27.2 |

## Official Vendor Sources
Cite and fetch only these domains for Platform SSO; anything else needs owner vetting.
- Vendor: Apple (platform); Microsoft (Entra ID) and Okta for their IdP extensions
- Domains: `support.apple.com`, `developer.apple.com`, `security.apple.com`, `learn.microsoft.com`, `help.okta.com`, `github.com/apple/device-management`, `github.com/MicrosoftDocs/entra-docs`
- Key pages: https://support.apple.com/guide/deployment/platform-sso-for-mac-dep7bbb05313/web, https://learn.microsoft.com/en-us/entra/identity/devices/macos-platform-sso-architecture, https://learn.microsoft.com/en-us/entra/identity/devices/macos-psso

## Post-Quantum Cryptography (PQC)

As of 2026-12, Platform SSO has no PQC option: device and user keys are Secure Enclave-backed classical keys, and Kerberos tickets and IdP tokens use classical cryptography; no PQC support is documented by Apple for PSSO. Only transport is covered: on macOS 26 the IdP connection via URLSession uses hybrid `X25519MLKEM768` if the IdP supports it.

- Always verify the IdP endpoints (Entra ID, Okta, Jamf) negotiate hybrid TLS with `nscurl --tls-diagnostics https://<idp-host>`; PQC for token traffic is decided by the IdP, not the Mac.
- Never treat PSSO tokens or Kerberos tickets as quantum-safe; their signatures and key agreement are classical.
- See the `macos` skill's PQC reference and the security plugin's IAM skills for IdP-side status.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

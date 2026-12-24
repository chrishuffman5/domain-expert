# Microsoft Entra ID Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant and the hosts you run. Entra ID is Microsoft-operated SaaS: storage and server-side TLS are Microsoft's; your levers are clients, connectors, credentials and federation.

## Storage encryption

Microsoft's "Data protection considerations" page (algorithm table):

| Data | Protection |
|---|---|
| Disk-level encryption | XTS-AES 128 |
| Certificates, keys, credentials, hashes used by the service | Encrypted with "Microsoft proprietary technology" in per-service secret stores; no standing access, request/approval-based, audited |
| Password hash sync and cloud account passwords | PBKDF2 with HMAC-SHA256, 1,000 iterations |
| SSPR security question answers | SHA256 |
| Managed identities for Azure resources | AES-GCM 256-bit |
| Seamless SSO service account password | AES-CBC 128-bit |
| Microsoft Authenticator backup/restore of enterprise account metadata; Entra Backup and Recovery snapshots | AES-256 |

- **No customer-managed key (BYOK/HYOK) option** for directory data is mentioned on the page.
- Microsoft states it reassesses the cryptography over time; no dates are given.

## Transport encryption

- **Customer-facing endpoints**: TLS. TLS 1.0, 1.1 and 3DES (`TLS_RSA_WITH_3DES_EDE_CBC_SHA`) retired for public cloud on 2022-01-31 (US Gov 2021-03-31; 21Vianet in progress from 2025-01-31). Microsoft is "rolling out support for TLS 1.3" so endpoints support TLS 1.2 and 1.3.
- **Between datacenters in a scale unit**: directory data signed and encrypted (AES-256-CTS-HMAC-SHA1-96; `TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384`).
- **Hybrid agents** (all outbound TLS 1.2+ from your Windows hosts, using SChannel): Entra Connect (latest version), Pass-through Authentication agent 1.5.643.0+ (RSA 2048 key pair), Application Proxy connector 1.5.1526.0+ (enforces TLS 1.2), SSPR password writeback (RSA 2048 plus AES-GCM 256), NPS extension, Password Protection proxy.
- .NET Framework hosts: .NET 4.6.2+ supports TLS 1.2; set `SchUseStrongCrypto=1` and `SystemDefaultTlsVersions=1` under `HKLM\SOFTWARE\Microsoft\.NETFramework\v4.0.30319` (and `v2.0.50727`, plus `Wow6432Node` for 32-bit apps).
- Windows SChannel defaults and hybrid groups: see the `windows-server` skill.

## Post-quantum status

- Tokens are RS256; no ML-DSA token or SAML signing announced. Hybrid ML-KEM on Entra endpoints is not stated in Microsoft docs (the TLS page mentions only TLS 1.2/1.3). Microsoft's Quantum Safe Program goal is 2029.
- Windows SChannel hybrid groups exist from 2026 updates but are off by default, so Connect/connector hosts stay classical until you enable them.
- Full inventory, client configuration and verification: `references/pqc-security.md`.

## Actions

1. Run current Entra Connect, PTA and Application Proxy/Private Access connector versions, and set the .NET `SchUseStrongCrypto` / `SystemDefaultTlsVersions` keys on those hosts.
2. Enable SChannel hybrid groups on those hosts after patching, and test with an OpenSSL 3.5+ client from outside any TLS-inspecting proxy.
3. Remove client secrets; prefer managed identities (AES-GCM 256 at rest on Microsoft's side) and workload identity federation.
4. Keep SAML signing on SHA-256 with metadata-URL trust so algorithm changes are rollovers.
5. Track Microsoft's Quantum Safe Program for Entra-specific dates; do not assume hybrid key exchange on `login.microsoftonline.com` without testing.

## Verification gaps

- No CMK option, Entra-side TLS 1.3 completion date, or PQ key exchange statement found on the pages read (2026-12-05).
- Secret-store algorithms are described only as "Microsoft proprietary technology".

## Sources

- https://learn.microsoft.com/en-us/entra/fundamentals/data-protection-considerations (fetched 2026-12-05)
- https://learn.microsoft.com/troubleshoot/azure/active-directory/enable-support-tls-environment (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/reference-connect-tls-enforcement (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-04, wave-1 research)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04, wave-1 research)

# Microsoft Entra ID: Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Entra ID is a Microsoft-operated SaaS identity provider: key exchange on its endpoints and the token-signing algorithm are Microsoft's decisions. Your levers are the clients and apps you run, the certificates you upload (app credentials, SAML, CBA), and federation partners. Standards primer: `pki` and `overview` skills.

## Quantum exposure inventory

| Surface | Crypto | Quantum threat | Priority |
|---|---|---|---|
| Sign-in and token endpoints (`login.microsoftonline.com`, Graph, device code, MSAL traffic) | TLS terminated by Microsoft | Harvest-now-decrypt-later (HNDL): captured traffic reveals passwords, refresh tokens, auth codes | Urgent (Microsoft-side; verify) |
| ID/access tokens (OIDC/OAuth JWTs) | RS256 signatures with Microsoft-managed keys published at the `/discovery/v2.0/keys` JWKS | Forgery later; keys rotate, so exposure is per key lifetime | Medium |
| SAML tokens for enterprise apps | RSA SAML signing certificates per app (default 3-year lifetime), SHA-256 or SHA-1 | Forgery later; long-lived certs and RPs pinned to them | High |
| SAML token encryption (enterprise apps) | RSA key transport to the app's certificate | HNDL on encrypted assertions | High |
| App registration credentials (certificate client assertions) | RSA/ECDSA keys you hold; JWT client assertions | Forgery later | Medium |
| Certificate-based authentication (CBA), smart cards | Your CA chain (RSA/ECC) uploaded to Entra | Forgery later; long-lived roots | Medium |
| Federated domains (AD FS, Ping, Okta as IdP), workload identity federation | Partner's signing keys; external OIDC issuer JWKS | Inherits partner's PQC posture | Medium |
| Entra Connect / Cloud Sync, Application Proxy / Private Access connectors | Outbound TLS from your Windows servers to Microsoft | HNDL; client side uses your OS TLS stack | High |
| Primary Refresh Token, Windows Hello for Business | Device/TPM RSA keys | Forgery later | Medium |

## Vendor PQC status (Microsoft, as of 2026-12-04)

- **Microsoft program**: Quantum Safe Program goal is to transition products and services to PQC by 2029 (June 30, 2026 update). No Entra-specific dated milestone found in the sources reviewed [UNVERIFIED].
- **Token signing**: Entra issues RS256 tokens. No Entra documentation found announcing ML-DSA (RFC 9964) token signing or ML-DSA SAML signing [UNVERIFIED: absence only].
- **Endpoint TLS**: whether Entra sign-in endpoints negotiate hybrid ML-KEM was not confirmed in a Microsoft source [UNVERIFIED]. Azure Front Door Standard/Premium offers hybrid ML-KEM by default on the client leg, but do not assume Entra endpoints sit behind it; test (Verification below).
- **Windows clients and connectors**: Windows SChannel hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) exist from 2026 updates (Windows Server 2025 KB5099536; Windows 11 24H2/25H2 KB5089573) but are **off by default**. Entra Connect, Application Proxy connectors, and browsers on Windows using SChannel offer them only after you enable them. Edge/Chrome use BoringSSL and offer X25519MLKEM768 by default.
- **CBA with ML-DSA certificates**: AD CS can issue ML-DSA certificates (Windows Server 2025 + KB5087539), but no Entra documentation found stating CBA accepts ML-DSA user certificates or CA chains [UNVERIFIED]. Microsoft's 2026-10-08 security blog urges testing post-quantum certificate ecosystems for authentication (not reviewed in detail).
- **Key Vault** (where many app credentials live) has no PQC key types (wave-1 research).

## Configuration

You cannot configure Entra's server-side key exchange or token algorithm. Control what you own:

```powershell
# Client side: Windows hosts running Entra Connect, App Proxy / Private Access connectors (Windows Server 2025, patched)
Enable-TlsEccCurve -Name "X25519_MLKEM768" -Position 0   # spelling as Get-TlsEccCurve shows
Get-TlsEccCurve
```

- MSAL apps inherit the runtime TLS stack: .NET 10 on Windows uses SChannel (enable groups as above), on Linux OpenSSL 3.5+; Java needs JDK 27+ or 25.0.5+ (JEP 527); Go 1.24+ with go.mod `go` >= 1.24; Node 22.20+/24.9+; Python uses the linked OpenSSL (3.5+).
- SAML apps: set signing to SHA-256, shorten SAML signing certificate lifetime when you create or roll a new one, and point the app at the Entra federation metadata URL instead of a pinned certificate so a future algorithm change is a rollover.
- App credentials: prefer managed identities and workload identity federation over certificate or secret credentials; there is then no long-lived private key of yours to migrate.

## Verification

```bash
# Is Entra offering a hybrid group? (OpenSSL 3.5+ client; run from outside any TLS-inspecting proxy)
openssl s_client -connect login.microsoftonline.com:443 -servername login.microsoftonline.com \
  -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
# "Negotiated TLS1.3 group: X25519MLKEM768" = hybrid; handshake failure = classical only

# Token signing algorithm in use
curl -s https://login.microsoftonline.com/common/v2.0/.well-known/openid-configuration | jq .id_token_signing_alg_values_supported
curl -s https://login.microsoftonline.com/common/discovery/v2.0/keys | jq '.keys[] | {kid, kty}'
```

A corporate TLS-inspection proxy (Zscaler, Netskope, Defender for Cloud Apps session proxy) re-terminates TLS; the result then reflects the proxy, not Entra.

## Interim hardening

- Short access token lifetimes (default) and Continuous Access Evaluation; revoke refresh tokens on risk. HNDL value of a captured token falls as lifetimes shrink.
- Phishing-resistant MFA (passkeys/FIDO2, CBA) still matters more than quantum risk today; keep it.
- SAML: SHA-256 only, metadata-based trust, no pinned thumbprints, rotate signing certs ahead of expiry.
- Remove client secrets; use managed identities or federated credentials.
- Inventory federated domains and IdP partners; their signing keys are part of your trust chain (see `ad-fs`, `okta`, `ping-identity`).
- Enable hybrid groups on Windows hosts you control that talk to Entra, and run browsers that already default to hybrid ML-KEM.

## Gaps and roadmap

- No published Entra date for hybrid ML-KEM on sign-in endpoints, ML-DSA token signing, or ML-DSA CBA [UNVERIFIED].
- JOSE: RFC 9964 defines ML-DSA for JWS, but relying-party library support is immature; even when Entra adds it, every app's token validation library must also support it.
- SAML/XML-DSig has no standardized ML-DSA algorithm URI as of 2026-12-04 [UNVERIFIED].

## Sources

- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04, wave-1 research)
- https://microsoft.com/en-us/security/blog/2026/10/08/post-quantum-authentication-why-organizations-should-start-testing-certificate-ecosystems-now (located via search 2026-12-04, not fetched; fetch budget exhausted)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-04, wave-1 research)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-04, wave-1 research)
- https://learn.microsoft.com/windows-server/identity/ad-cs/ml-dsa-overview (fetched 2026-12-04, wave-1 research)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (secondary: runtime PQ TLS minimums for .NET/Node/Java; fetched 2026-12-04, wave-1 research)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- https://www.rfc-editor.org/rfc/rfc9964 (ML-DSA for JOSE and COSE; confirmed by wave-1 research, not re-fetched)

# Okta (Workforce Identity Cloud): Post-Quantum Cryptography

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Okta is a SaaS identity provider: endpoint TLS and token-signing algorithms are Okta's decisions. Your levers are your clients, agents, apps, and federation partners. Standards primer: `pki` and `overview` skills. Auth0 (Okta Customer Identity) is covered in the `auth0` skill.

## Quantum exposure inventory

| Surface | Crypto | Quantum threat | Priority |
|---|---|---|---|
| Org and custom-domain endpoints (`*.okta.com`, custom URL domain), Okta Verify, FastPass | TLS terminated by Okta | Harvest-now-decrypt-later (HNDL): passwords, session cookies, auth codes, refresh tokens | Urgent (Okta-side) |
| OIDC/OAuth tokens from org and custom authorization servers | RS256 signatures; keys in each server's JWKS (`/oauth2/<server>/v1/keys`) | Forgery later; rotate by default, so risk is per key lifetime | Medium |
| SAML apps (Okta as IdP) | RSA SAML signing certificates per app (rsa-sha256), optional assertion encryption with the SP's RSA key | Signatures: forgery later; encrypted assertions: HNDL | High |
| Inbound federation (Okta as SP: external IdPs, Entra/AD FS) | Partner signing keys | Inherits partner posture | Medium |
| Okta AD/LDAP agents, RADIUS agent, Okta Provisioning Agent, on-prem MFA agent | Outbound TLS from your servers (Windows SChannel or bundled JVM) | HNDL on directory credentials (delegated authentication) | High |
| API tokens, OAuth for Okta APIs (`private_key_jwt`, DPoP) | Your RSA/EC client keys | Forgery later | Medium |
| Device trust / FastPass device keys | Device-bound RSA/EC keys (TPM/Secure Enclave) | Forgery later | Medium |
| SCIM provisioning to apps, event hooks, inline hooks | Outbound TLS from Okta to your endpoints | HNDL; Okta's client must offer hybrids and your endpoint must accept them | Medium |

## Vendor PQC status (as of 2026-12-04)

- **Roadmap (Okta blog, 2026-08-06)**: Okta "defined a two-phase roadmap to prepare our customers for a PQC world."
  - Phase 1, hybrid key exchange at the edge and in federation: "We are implementing Hybrid Key Exchange (HKE)", pairing classical with NIST-standardized PQC algorithms, to protect against HNDL. No algorithm name (e.g. X25519MLKEM768) and no date given.
  - Phase 2, ecosystem enablement: preparing the Okta Integration Network and admin tooling, including "administrative controls to update tenants to PQC-ready standards as they become the new default."
  - The post carries a forward-looking disclaimer; features "may not be delivered or obtained on time or at all."
- **Token signing**: no Okta documentation found for ML-DSA (RFC 9964) JWT signing or PQC SAML signing [UNVERIFIED: absence only].
- **FIPS**: Okta's blog makes no FIPS validation claim for PQC.
- **Current endpoint behavior**: whether `*.okta.com` already negotiates hybrid ML-KEM was not confirmed in Okta documentation [UNVERIFIED]; test it (Verification).

## Configuration

Nothing to enable on the Okta side today. Control what you own:

- Clients: browsers (Chrome/Edge/Firefox) offer X25519MLKEM768 by default. SDK apps inherit their runtime: Go 1.24+ (go.mod `go` >= 1.24), Node 22.20+/24.9+, Python/Ruby/PHP linked against OpenSSL 3.5+, Java once JEP 527 ships (Candidate, no target release as of 2026-12), .NET 10 on Linux with OpenSSL 3.5+ or on Windows with SChannel hybrid groups enabled.
- Okta agents on Windows (AD agent, RADIUS, IWA): enable SChannel hybrids on Windows Server 2025 (patched, KB5099536+), since they are off by default:

```powershell
Enable-TlsEccCurve -Name "X25519_MLKEM768" -Position 0   # spelling as Get-TlsEccCurve shows
Get-TlsEccCurve
```

- Java-based agents (e.g. LDAP agent, provisioning agent) use their bundled or system JRE; hybrid TLS waits on a JRE that ships JEP 527 (Candidate, no target release as of 2026-12) [UNVERIFIED which JRE each agent bundles].
- Hooks/SCIM endpoints you host: put them behind a PQC-capable TLS terminator so you are ready when Okta's outbound client offers hybrids.
- SAML apps: SHA-256, metadata-URL-based trust, shorter signing-cert lifetimes on renewal.
- OIDC apps: validate with JWKS by `kid`; never pin a key.

## Verification

```bash
openssl s_client -connect example.okta.com:443 -servername example.okta.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
# "Negotiated TLS1.3 group: X25519MLKEM768" = hybrid live; handshake failure = classical only
curl -s https://example.okta.com/oauth2/default/.well-known/openid-configuration | jq .id_token_signing_alg_values_supported
curl -s https://example.okta.com/oauth2/default/v1/keys | jq '.keys[] | {kid, kty, alg}'
```

Run from a network without TLS inspection, or you test the inspecting proxy instead of Okta.

## Interim hardening

- Short access-token lifetimes and refresh-token rotation in authorization server policies; HNDL value of captured tokens drops.
- Prefer phishing-resistant authenticators (FastPass, FIDO2) over passwords so captured sessions do not reveal reusable secrets.
- Minimize delegated authentication through AD agents (password passes through agent TLS); prefer password sync with Okta-side verification only where acceptable, or move to passwordless.
- Remove API tokens in favour of OAuth for Okta with `private_key_jwt`; rotate keys.
- Inventory SAML apps that pin signing certs; move them to metadata.
- Track Okta's Phase 2 admin controls; plan a test tenant to flip "PQC-ready standards" when offered.

## Gaps and roadmap

- No dates for HKE (Phase 1) or tenant controls (Phase 2).
- No ML-DSA JWT/SAML signing announced [UNVERIFIED].
- Outbound (hooks, SCIM, inbound federation metadata fetch) PQ TLS not described [UNVERIFIED].

## Sources

- https://www.okta.com/blog/product-innovation/quantum-computing-identity-security-risks/ (Okta blog, 2026-08-06; fetched 2026-12-04)
- https://www.okta.com/sites/default/files/2026-05/okta-secure-identity-commitment-whitepaper-2026-05.PDF (located via search 2026-12-04, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (Windows agents; fetched 2026-12-04, wave-1 research)
- https://openjdk.org/jeps/527 (fetched 2026-12-04, wave-1 research)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (secondary: runtime PQ TLS minimums; fetched 2026-12-04, wave-1 research)
- https://www.rfc-editor.org/rfc/rfc9964 (ML-DSA for JOSE and COSE; confirmed by wave-1 research, not re-fetched)

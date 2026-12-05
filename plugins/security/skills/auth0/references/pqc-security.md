# Auth0 (Okta Customer Identity): Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Auth0 is a SaaS (or Okta-operated Private Cloud) identity provider. Endpoint TLS and token-signing algorithms are decided by Auth0, except where you front a custom domain with your own proxy/CDN. Standards primer: `pki` and `overview` skills.

## Quantum exposure inventory

| Surface | Crypto | Quantum threat | Priority |
|---|---|---|---|
| Tenant endpoints (`<tenant>.auth0.com`, regional domains) and Auth0-managed custom domains | TLS terminated by Auth0 | Harvest-now-decrypt-later (HNDL): passwords, auth codes, refresh tokens, session cookies | Urgent (Auth0-side) |
| Self-managed custom domain (your reverse proxy/CDN in front of Auth0) | Your proxy's TLS on the client leg; proxy-to-Auth0 TLS | HNDL; **you** control the client leg | Urgent (your side) |
| ID and access tokens | RS256 (default) or HS256 per application/API; keys in `/.well-known/jwks.json` | RS256: forgery later; HS256: symmetric, not Shor-exposed but shares a secret with every validator | Medium |
| SAML apps (Auth0 as IdP) and SAML/enterprise connections (Auth0 as SP) | RSA signatures; optional assertion encryption (RSA key transport) | Signatures: forgery later; encryption: HNDL | High |
| Enterprise connections (Entra ID, ADFS, Okta, OIDC IdPs) and AD/LDAP Connector | Partner keys; connector outbound TLS from your server | Inherits partner/agent posture | Medium |
| Actions, custom DB scripts, log streams, outbound webhooks | Outbound TLS from Auth0's Node.js runtime to your endpoints | HNDL on data you send out | Medium |
| Management API M2M credentials, `private_key_jwt` client auth | Client secrets (symmetric) or your RSA keys | Secrets: not Shor-exposed; RSA: forgery later | Medium |

## Vendor PQC status (as of 2026-12-04)

- **Auth0 product documentation**: no PQC statement, hybrid ML-KEM support, or ML-DSA (RFC 9964) token signing found in Auth0 docs (TLS versions/ciphers page, Customer Managed Keys page) as of 2026-12-05.
- **Parent company roadmap**: Okta's blog (2026-08-06) describes a two-phase roadmap: Phase 1 "Hybrid Key Exchange (HKE)" at the edge and in federation against HNDL, Phase 2 admin controls to move tenants to "PQC-ready standards". The post speaks of Okta; whether it covers the Auth0 platform is not stated [UNVERIFIED]. No dates; forward-looking disclaimer applies.
- **Actions runtime**: outbound TLS from Actions depends on the Node.js version Auth0 runs; Node 22.20+/24.9+ bundle OpenSSL 3.5 (hybrid X25519MLKEM768 by default). Which exact Node minor Auth0 runs is not documented in sources reviewed [UNVERIFIED].

## Configuration

Self-managed custom domain is the one place you can turn on PQ key exchange for end users today:

- Front `login.example.com` with a PQC-capable CDN/proxy (Cloudflare and AWS CloudFront offer hybrid ML-KEM to viewers; Azure Front Door Standard/Premium offers it by default), forwarding to the Auth0 edge with the `cname-api-key` header per Auth0's self-managed certificate instructions.
- Keep TLS 1.3 on the proxy; classical fallback groups remain for old clients.

Tokens (classical today, prepare for agility):

- Prefer RS256 over HS256 for APIs with many validators: a rotation then touches only Auth0, not every API holding the shared secret.
- Rotate signing keys from Dashboard > Settings > Signing Keys (or Management API) and keep the previous key published until tokens expire. Validators must select keys from JWKS by `kid`.
- SAML: SHA-256 signatures; give SPs the metadata URL, not a pasted certificate.

Clients and hosted code:

- SPAs/native apps: browsers already offer X25519MLKEM768. Native SDKs inherit platform TLS (Android BoringSSL/Conscrypt, Apple Network.framework, Windows SChannel with hybrids enabled).
- Backend SDKs: Node 22.20+/24.9+, Go 1.24+ (go.mod `go` >= 1.24), Python/Ruby/PHP with OpenSSL 3.5+, .NET 10; Java once JEP 527 ships (Candidate, no target release as of 2026-12).

## Verification

```bash
openssl s_client -connect example.us.auth0.com:443 -servername example.us.auth0.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
openssl s_client -connect login.example.com:443 -servername login.example.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group   # self-managed domain via your CDN
curl -s https://example.us.auth0.com/.well-known/openid-configuration | jq .id_token_signing_alg_values_supported
curl -s https://example.us.auth0.com/.well-known/jwks.json | jq '.keys[] | {kid, kty, alg}'
```

"Negotiated TLS1.3 group: X25519MLKEM768" means hybrid; a handshake failure means classical only. Test from a network without TLS inspection.

## Interim hardening

- Short access-token lifetimes, refresh-token rotation with reuse detection; HNDL value of captured tokens drops.
- Passkeys / WebAuthn instead of passwords so captured traffic yields no reusable secret.
- Self-managed custom domain behind a PQC-capable CDN where business rules allow.
- Minimize sensitive data sent from Actions to third parties; require TLS 1.3 on your webhook and log-stream endpoints.
- Inventory APIs using HS256 and apps pinning SAML certs; move them to JWKS/metadata.

## Gaps and roadmap

- No Auth0-specific PQC roadmap or dates found in Auth0 docs as of 2026-12-05.
- No ML-DSA JWT or SAML signing found in Auth0 docs as of 2026-12-05.
- Auth0 Private Cloud PQ TLS options not documented [UNVERIFIED].

## Sources

- https://www.okta.com/blog/product-innovation/quantum-computing-identity-security-risks/ (Okta blog, 2026-08-06; fetched 2026-12-04)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (secondary: Node/OpenSSL and runtime PQ TLS minimums; fetched 2026-12-04, wave-1 research)
- https://www.rfc-editor.org/rfc/rfc9964 (ML-DSA for JOSE and COSE; confirmed by wave-1 research, not re-fetched)
- https://openjdk.org/jeps/527 (fetched 2026-12-04, wave-1 research)
- Azure Front Door and CloudFront hybrid ML-KEM defaults: wave-1 research in the networking/cloud skills (fetched 2026-12-04)

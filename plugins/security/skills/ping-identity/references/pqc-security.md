# Ping Identity: Post-Quantum Cryptography

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Ping has two deployment models with different PQC levers. **PingOne** (SaaS) is Ping's decision. **PingFederate, PingAccess, PingDirectory** (self-managed, Java) inherit TLS from the JVM (or a configured crypto provider/HSM) you run them on. Standards primer: `pki` and `overview` skills.

## Quantum exposure inventory

| Surface | Crypto | Quantum threat | Priority |
|---|---|---|---|
| PingFederate runtime (9031) and admin console/API (9999) | JSSE TLS (or provider/HSM-backed) | Harvest-now-decrypt-later (HNDL): credentials, auth codes, refresh tokens, admin sessions | Urgent |
| PingAccess gateway (client leg and back-end leg) | JSSE TLS | HNDL on all proxied application traffic | Urgent |
| PingOne endpoints (`auth.pingone.*`, DaVinci, MFA) | TLS terminated by Ping | HNDL | Urgent (Ping-side) |
| OIDC/OAuth token signing (PingFederate access token managers, ID tokens, PingOne) | RSA/EC keys (RS256, ES256, PS256 families) from signing keystores | Forgery later | Medium |
| SAML signing and assertion encryption; WS-Fed | RSA XML-DSig; RSA key transport | Signatures: forgery later; encryption: HNDL | High |
| Partner connections (SP/IdP certs, metadata), cluster replication between PingFederate nodes | Partner keys; cluster channel TLS/encryption | Inherits partner/cluster config | Medium |
| PingDirectory LDAPS / replication | JSSE TLS | HNDL on directory data and binds | High |
| Data stores (LDAP to AD DS, JDBC) | Outbound JSSE TLS | HNDL on credentials | High |

## Vendor PQC status (as of 2026-12-04)

- **Ping statement (blog, 2026-06-30)**: "Ping continues to evaluate the integration of NIST's PQC standards into its identity platform" and "plans to adopt them as industry standards, protocols, and customer requirements mature." No product named, no dates, no algorithms.
- **Product documentation**: no PingFederate/PingAccess/PingOne setting for hybrid ML-KEM TLS or ML-DSA token/SAML signing found [UNVERIFIED: absence only].
- **Inherited from the JDK** (self-managed products):
  - JEP 527 adds TLS 1.3 hybrid groups `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`, `X25519MLKEM768` first by default. It shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027).
  - Ping certifies specific Java versions per product release; running on JDK 27+ or 25.0.5+ (JEP 527) is only an option when Ping lists it as supported.
  - PingFederate can use third-party crypto providers (e.g. Bouncy Castle FIPS, HSMs); in those modes the provider's TLS/PQC capabilities apply, not SunJSSE's [UNVERIFIED PQC capabilities of those providers in PingFederate].

## Configuration

Fastest path to PQ key exchange: terminate client TLS on a PQC-capable load balancer or proxy in front of PingFederate/PingAccess (F5 BIG-IP, NGINX/HAProxy with OpenSSL 3.5+, AWS ALB/NLB `ELBSecurityPolicy-TLS13-*-PQ-2025-09`, Azure Front Door, Cloudflare). Re-encrypt to the engines on a private network.

On a Ping-supported JDK 27+ or 25.0.5+ (JEP 527), the JVM offers hybrids by default. Only set the property if you inherited a classical-only list:

```bash
# Add to the JVM options of each PingFederate/PingAccess node (location depends on install method: service wrapper, run.sh, container env)
JAVA_OPTS="$JAVA_OPTS -Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1,secp384r1"
```

- Never leave a classical-only `jdk.tls.namedGroups` from older hardening guides; it disables JEP 527 hybrids.
- Restrict protocols to TLS 1.3 where clients allow (PingFederate `run.properties` / admin "Server Settings" protocol options, PingAccess listener settings).

Token and SAML signing agility (classical today):

- Keep multiple signing certificates and use PingFederate's active/secondary signing certificate rollover so partners can import the next key before it goes active.
- Publish JWKS from PingFederate (`/pf/JWKS` or the OAuth JWKS endpoint for the access token manager) and require partners to select by `kid`.
- Give SAML partners the metadata URL with signing-key rollover, not a pasted certificate.

## Verification

```bash
openssl s_client -connect sso.example.com:9031 -servername sso.example.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
openssl s_client -connect auth.pingone.com:443 -servername auth.pingone.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
# "Negotiated TLS1.3 group: X25519MLKEM768" = hybrid; handshake failure = classical only
curl -s https://sso.example.com/.well-known/openid-configuration | jq .id_token_signing_alg_values_supported
java -version    # on each PingFederate/PingAccess node: native hybrid TLS needs a JEP 527 JDK
```

## Interim hardening

- Front PingFederate/PingAccess with a PQC-capable TLS terminator now.
- TLS 1.3 only on runtime, admin, and PingDirectory listeners; AES-256-GCM suites.
- Short token lifetimes and refresh-token rolling; short SSO sessions.
- Use ES256/PS256 or RSA 3072+ for new signing keys, rotate on a schedule, and keep keys in an HSM so the algorithm can change centrally.
- Inventory partner connections that pin certificates; migrate them to metadata with rollover.
- PingOne customers: track Ping release notes; there is nothing to configure server-side.

## Gaps and roadmap

- No dated Ping PQC roadmap; only a commitment to "adopt" NIST PQC standards as they mature.
- No ML-DSA (RFC 9964) JWT or SAML signing [UNVERIFIED].
- JDK hybrid TLS needs JDK 27+ or 25.0.5+ (JEP 527); current Ping container images use Java 25, so confirm the patch level and supported JDK list per product [UNVERIFIED].

## Sources

- https://www.pingidentity.com/en/resources/blog/post/identity-foundation-secure-quantum-innovation.html (Ping blog, 2026-06-30; fetched 2026-12-04)
- https://www.pingidentity.com/en/resources/blog/post/quantum-threat-us-fed-gov.html (located via search 2026-12-04, not fetched)
- https://docs.pingidentity.com/pingfederate/13.0/getting_started_with_pingfederate/pf_third_party_cryptogra_solut.html (third-party crypto solutions; located via search 2026-12-04, not fetched)
- https://openjdk.org/jeps/527 (fetched 2026-12-04, wave-1 research)
- https://www.rfc-editor.org/rfc/rfc9964 (ML-DSA for JOSE and COSE; confirmed by wave-1 research, not re-fetched)

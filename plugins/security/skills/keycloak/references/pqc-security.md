# Keycloak: Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Keycloak runs on Quarkus on the JVM. Its TLS (inbound HTTPS, outbound LDAP/brokering/JDBC/SMTP, cluster mTLS) uses the JDK's JSSE, and its token signatures use JCA providers. The JDK version is therefore the main PQC lever. Standards primer: `pki` and `overview` skills.

## Quantum exposure inventory

| Surface | Crypto | Quantum threat | Priority |
|---|---|---|---|
| HTTPS listener (8443) or reverse proxy in front | JSSE TLS (or the proxy's TLS stack) | Harvest-now-decrypt-later (HNDL): passwords, auth codes, refresh tokens | Urgent |
| Management interface (9000), admin console | JSSE TLS | HNDL on admin sessions | High |
| Realm token signing (ID/access/refresh/logout tokens) | Realm keys: RSA (RS256 default), ECDSA, plus HMAC for some internal tokens | RSA/ECDSA: forgery later; HMAC/AES keys: not Shor-exposed | Medium |
| SAML clients | RSA signatures (XML-DSig), optional assertion encryption (RSA key transport) | Signature forgery later; encrypted assertions HNDL | High |
| Client authentication (`private_key_jwt`, mTLS client certs), token encryption (JWE RSA-OAEP / ECDH-ES) | Client-held RSA/EC keys | JWE key transport/agreement: HNDL; signatures: forgery later | Medium |
| User federation (LDAP/AD over LDAPS), identity brokering (OIDC/SAML to upstream IdPs) | Outbound JSSE TLS | HNDL on credentials passing through LDAP binds | High |
| Database connection (JDBC TLS), Infinispan/JGroups cluster traffic (mTLS) | JSSE TLS | HNDL on sessions, tokens, user data | Medium |
| X.509 client certificate authenticator | Your CA chain | Forgery later | Medium |

## Vendor PQC status (as of 2026-12-04)

- **Keycloak 26.8 (current)**: no PQC settings in the server guides or 26.8 release notes. Token signing stays RSA/ECDSA (and EdDSA).
- **Keycloak 27.0 (unreleased)**: the main-branch guide "Using post-quantum cryptography" adds two experimental features, disabled by default: `tls-hybrid-key-exchange` (prefers `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024` on the HTTPS, management and all outgoing TLS connections; needs a JDK with hybrid support such as 25.0.5+) and `webauthn-ml-dsa` (ML-DSA-44/65/87 for WebAuthn). No ML-DSA realm token signing is described.
- **TLS key exchange comes from the JDK**:
  - JDK 24 added ML-KEM (JEP 496) and ML-DSA (JEP 497) as JCA primitives; they do not change TLS.
  - JEP 527 adds TLS 1.3 hybrid groups `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`, with `X25519MLKEM768` first in the default list. It shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027).
  - JDK 25 has it from 25.0.5. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027).
  - So a Keycloak server negotiates hybrid PQ TLS only when it runs on JDK 27+ or 25.0.5+ (JEP 527) **and** Keycloak supports that JDK. Check the supported Java versions in the Keycloak release notes before running on a non-default JDK.
- **FIPS mode** (`--features=fips`, `--fips-mode=strict`) uses Bouncy Castle FIPS (`bc-fips`, `bctls-fips`) instead of SunJSSE; JEP 527 does not apply there, and the Keycloak FIPS guide (fetched 2026-12-05) documents no PQC TLS. It is tested with OpenJDK 25, but OpenJDK 21 is the recommendation for FIPS 140-2 compliance.
- **Red Hat build of Keycloak**: inherits the same JDK dependency; Red Hat's RHEL 10.1+ crypto policies enable PQ for OpenSSL/GnuTLS, not for Java SunJSSE [UNVERIFIED for the Java policy back end].

## Configuration

Fastest path to PQ key exchange for browsers and apps: terminate TLS at a PQC-capable proxy and run Keycloak with `proxy-headers`:

```bash
# Reverse proxy (nginx with OpenSSL 3.5+, HAProxy, Envoy, cloud LB with -PQ- policy) terminates TLS
bin/kc.sh start --hostname=https://sso.example.com --proxy-headers=xforwarded --http-enabled=true
# nginx:  ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1;
# keep re-encryption to Keycloak on a private network, or enable HTTPS on Keycloak too
```

Keycloak terminating TLS itself, on JDK 27+ or 25.0.5+ (JEP 527):

```bash
export JAVA_OPTS_APPEND="-Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1,secp384r1"
bin/kc.sh start --https-certificate-file=/etc/tls/cert.pem --https-certificate-key-file=/etc/tls/key.pem \
  --https-protocols=TLSv1.3
```

- The same JVM setting covers outbound LDAPS, brokering, and JDBC TLS; the far end must also offer hybrids.
- Never set `jdk.tls.namedGroups` to a classical-only list; it silently disables JEP 527 hybrids.
- Container images: confirm the JDK in the image (`podman run --rm --entrypoint java quay.io/keycloak/keycloak:<tag> -version`). Building a custom image on a newer JDK base is a supportability decision; test it.

Token signing agility (classical today):

- Realm settings > Keys > Providers: keep active and passive keys so you can add a new provider (e.g. a larger RSA or ECDSA key), make it active, and leave the old one passive until issued tokens expire.
- Make every client validate tokens through the realm JWKS (`/realms/<realm>/protocol/openid-connect/certs`) and select by `kid`, never by a pinned key.

## Verification

```bash
openssl s_client -connect sso.example.com:443 -servername sso.example.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
# Expect "Negotiated TLS1.3 group: X25519MLKEM768"
curl -s https://sso.example.com/realms/myrealm/protocol/openid-connect/certs | jq '.keys[] | {kid, kty, alg, use}'
# JVM-side handshake detail
JAVA_OPTS_APPEND="-Djavax.net.debug=ssl:handshake" bin/kc.sh start ...   # look for the named group in ServerHello (lab only; verbose)
```

## Interim hardening

- TLS 1.3 only on Keycloak's listener (`--https-protocols=TLSv1.3`) and on the proxy.
- Front Keycloak with a PQC-capable proxy now; do not wait for the JDK upgrade.
- Short access-token and SSO session lifetimes; rotate realm keys on a schedule using active/passive providers.
- Prefer signed-only SAML over TLS 1.3; treat encrypted SAML assertions and RSA-OAEP JWE as HNDL-exposed.
- LDAP federation: use LDAPS to DCs that have SChannel hybrid groups enabled (see `ad-ds`), and run a Keycloak release that supports JDK 27+ or 25.0.5+ (JEP 527) on that JDK, to offer them.
- Inventory clients that pin realm public keys instead of using JWKS.

## Gaps and roadmap

- No ML-DSA realm key provider or RFC 9964 JWS algorithm in Keycloak 26.8 [UNVERIFIED: absence only]. Even with JDK 24+ ML-DSA primitives available, a Keycloak key provider and client library support are both needed.
- No hybrid TLS on JDK 21/25 LTS [UNVERIFIED for backports]; FIPS guide documents no PQC TLS (checked 2026-12-05).
- SAML ML-DSA: no standard XML-DSig algorithm URI as of 2026-12-04 [UNVERIFIED].

## Sources

- https://www.keycloak.org/server/enabletls (Keycloak TLS options; fetched 2026-12-05)
- https://github.com/keycloak/keycloak/blob/main/docs/guides/server/post-quantum-cryptography.adoc (27.0 development docs; checked 2026-12)
- https://www.keycloak.org/server/fips (FIPS mode; fetched 2026-12-05)
- https://www.keycloak.org/server/reverseproxy (proxy-headers; referenced, not fetched)
- https://openjdk.org/jeps/527 (fetched 2026-12-04, wave-1 research)
- https://openjdk.org/jeps/496 , https://openjdk.org/jeps/497 (located via search 2026-12-04, wave-1 research)
- https://www.rfc-editor.org/rfc/rfc9964 (ML-DSA for JOSE and COSE; confirmed by wave-1 research, not re-fetched)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (secondary: runtime PQ TLS minimums; fetched 2026-12-04, wave-1 research)

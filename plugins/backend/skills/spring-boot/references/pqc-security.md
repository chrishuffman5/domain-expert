# Spring Boot: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Spring Boot does not implement TLS. Embedded Tomcat/Jetty/Undertow/Netty and `RestClient`/`WebClient` use **JSSE (SunJSSE) from the JDK** by default, or OpenSSL when Tomcat Native/Netty `netty-tcnative`/`OpenSsl` is configured, or **BouncyCastle BCJSSE** if installed as provider. PQC is decided by the **JDK version** (or the alternate provider), not the Spring Boot version.

## Quantum exposure inventory

| Use | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| Embedded server HTTPS (`server.ssl.*`, SSL bundles) | TLS key exchange | Harvest-now-decrypt-later | High |
| Outbound `RestClient`/`WebClient`/JDBC/Kafka/Redis TLS | TLS key exchange | Harvest-now-decrypt-later | High |
| mTLS (`server.ssl.client-auth=need`) | RSA/ECDSA certs | Forgery later | Medium |
| Spring Security OAuth2 resource server / Authorization Server JWT (Nimbus JOSE+JWT) | RS256/ES256/PS256 | Token forgery later; short-lived | Medium |
| Spring Cloud Config/Vault encryption, `spring-security-crypto` | RSA key wrapping (config server `{cipher}` with RSA keystore), AES | RSA wrap is harvestable | Medium |
| Signed JARs / container images | RSA/ECDSA | Long-lived supply-chain trust | Medium |

## Vendor PQC status

- **JDK 24**: JEP 496 adds ML-KEM (`KeyPairGenerator`/`KEM` algorithm `ML-KEM`, parameter sets ML-KEM-512/768/1024) and JEP 497 adds ML-DSA (`KeyPairGenerator`/`Signature` algorithm `ML-DSA`, ML-DSA-44/65/87). These are primitives only; they did not change TLS. Source: OpenJDK JEP 496, JEP 497.
- **JEP 527** "Post-Quantum Hybrid Key Exchange for TLS 1.3" is a Candidate with no target release as of 2026-12. It proposes named groups `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`; **`X25519MLKEM768` is first in the default list** (default order: X25519MLKEM768, x25519, secp256r1, secp384r1, secp521r1, x448, ffdhe2048...ffdhe8192). Configure with `jdk.tls.namedGroups` or `SSLParameters.setNamedGroups` once it ships. Source: JEP 527.
- **Backports** of JEP 527 to LTS lines (21, 25) were not announced in the sources read [UNVERIFIED]. JDK 25 LTS has ML-KEM/ML-DSA APIs but no hybrid TLS key exchange in SunJSSE.
- **AWS**: the AWS SDK for Java v2 `AwsCrtHttpClient` (v2.35.11+) does PQ TLS on any JDK. JDK-native PQ TLS still waits on JEP 527 (Candidate, no target release as of 2026-12). Source: AWS SDK PQ TLS guide; JEP 527.
- **BouncyCastle Java 1.79** added NIST PQC standards (ML-KEM, ML-DSA, SLH-DSA); 1.80/1.81 continued PQC work. Hybrid ML-KEM groups in BCJSSE [UNVERIFIED version]. Source: bouncycastle.org release posts (search listing only).
- **JWT:** ML-DSA for JOSE/COSE is published as RFC 9964. Connect2id published a "Nimbus JOSE+JWT roadmap for 2026 and Beyond"; ML-DSA JWS support status in Nimbus (and therefore Spring Security) not confirmed [UNVERIFIED].

## Configuration

No released JDK offers hybrid PQ TLS in SunJSSE; track JEP 527 (Candidate, no target release as of 2026-12). Until it ships, terminate TLS at a PQC-capable proxy or use the AWS CRT client / Bouncy Castle where the vendor documents it. Once a JDK ships it, nothing changes in Spring Boot; verify the base image and `java -version` in the container.

Pin or audit named groups on a JDK that ships JEP 527 (do not drop the hybrid):

```bash
# JAVA_TOOL_OPTIONS or the bootRun jvmArgs
-Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1,secp384r1
```

TLS 1.3 only on the embedded server:

```yaml
server:
  ssl:
    bundle: web
    enabled-protocols: TLSv1.3
```

- Never set `jdk.tls.namedGroups` to a classical-only list copied from older hardening guides; it silently disables JEP 527 hybrids.
- If Tomcat uses the OpenSSL implementation (Tomcat Native / FFM `OpenSSLImplementation`), PQ depends on the linked OpenSSL (3.5+ for `X25519MLKEM768`), not the JDK.
- ML-KEM / ML-DSA primitives on JDK 24+:

```java
KeyPairGenerator g = KeyPairGenerator.getInstance("ML-DSA");
g.initialize(NamedParameterSpec.ML_DSA_65);
KeyPair kp = g.generateKeyPair();
Signature s = Signature.getInstance("ML-DSA"); s.initSign(kp.getPrivate());
```

## Verification

```bash
java -XshowSettings:security:tls -version 2>&1 | grep -i -A3 'named groups'   # [UNVERIFIED output section name]
java -Djavax.net.debug=ssl:handshake -jar app.jar 2>&1 | grep -i 'named group\|key_share'
openssl s_client -connect host:8443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>/dev/null | grep -i 'group\|Temp Key'
```

## Interim hardening (until JEP 527 ships)

- Terminate TLS at a PQC-capable proxy/ingress (OpenSSL 3.5+ nginx/Envoy, cloud LB with PQ policy) in front of Spring Boot.
- Use the AWS CRT HTTP client or another PQ-capable client for high-value outbound calls until a JDK ships JEP 527.
- TLS 1.3 only; AES-256-GCM suites preferred where policy allows.
- Keep JWT signing keys in KMS/HSM, rotate through JWKS, keep access tokens short-lived.
- Track JEP 527 (Candidate, no target release as of 2026-12) and plan the upgrade to the first JDK that ships it as the PQ TLS migration step.

## Gaps and roadmap

- No hybrid TLS in any released SunJSSE; JEP 527 is a Candidate with no target release as of 2026-12.
- ML-DSA TLS certificates in SunJSSE not covered by JEP 527 (key exchange only).
- Spring Security / Nimbus ML-DSA JWS support not confirmed [UNVERIFIED].

## Sources

- https://openjdk.org/jeps/496 (fetched 2026-12-04, search listing only)
- https://openjdk.org/jeps/497 (fetched 2026-12-04, search listing only)
- https://openjdk.org/jeps/527 (fetched 2026-12-04)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04)
- https://bouncycastle.org/resources/latest-nist-pqc-standards-and-more-bouncy-castle-java-1-79/ (fetched 2026-12-04, search listing only)
- https://connect2id.com/blog/nimbus-jose-jwt-roadmap-2026 (fetched 2026-12-04, search listing only)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04)

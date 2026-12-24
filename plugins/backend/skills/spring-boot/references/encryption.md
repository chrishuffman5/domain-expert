# Spring Boot Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (Spring Boot reference: SSL, Externalized Configuration; Spring Security password storage). Documentation baseline, not a runtime audit: verify against the running JDK (`java -version`).

Read this for: SSL bundles, property encryption, password encoding, embedded server/client TLS, PQ status inherited from the JDK.

## Storage encryption

- **Configuration properties:** "Spring Boot does not provide any built-in support for encrypting property values." Use the `EnvironmentPostProcessor` hook for custom decryption, or Spring Cloud Vault (HashiCorp Vault) for credentials. Spring Cloud Config `{cipher}` values are a separate project.
- **Passwords:** Spring Security's `DelegatingPasswordEncoder` stores `{id}`-prefixed hashes; the default id is `bcrypt` (`BCryptPasswordEncoder`, default strength 10). Argon2, scrypt and PBKDF2 encoders are available; `noop`/`sha256` are legacy only.
- **Key material:** SSL bundles load JKS/PKCS12 keystores (`spring.ssl.bundle.jks.*`) or PEM files (`spring.ssl.bundle.pem.*`, also `base64:` or inline PEM). Keystore passwords sit in properties: source them from Vault/env, not committed `application.yml`.
- **Sessions:** servlet `HttpSession` lives in server memory by default; Spring Session stores (JDBC, Redis) persist it in the datastore; no Spring Boot-level session encryption is described in the pages read.
- Database, cache and volume at-rest encryption is the datastore's job (see the database plugin skills).

## Transport encryption

- Embedded Tomcat/Jetty/Netty and `RestClient`/`WebClient` use JSSE from the JDK by default (or OpenSSL when Tomcat/Netty native is configured).
- **SSL bundles** are referenced by name, e.g. `server.ssl.bundle: "webserver"`, and by data-store and REST-client connection properties. `SslBundles.getBundle(name).createSslContext()` for programmatic clients.
- `reload-on-update: true` on PEM bundles hot-reloads certs (Tomcat and Netty only); Spring Boot does not request or renew certificates (point bundles at Certbot files).
- TLS versions, ciphers and named groups are not set by the SSL page; they come from the JDK (`jdk.tls.*`) or bundle options (see `JksSslBundleProperties`/`PemSslBundleProperties`).
- mTLS: `server.ssl.client-auth=need` with a truststore in the bundle.

## Post-quantum status

- Spring Boot inherits PQ from the TLS provider. JDK 24 added ML-KEM/ML-DSA APIs (JEP 496/497); hybrid TLS 1.3 key exchange is on by default in JDK 27+ and 25.0.5+ (JEP 527), and older SunJSSE releases stay classical.
- With Tomcat/Netty on OpenSSL, PQ comes from the linked OpenSSL 3.5+. Otherwise terminate TLS at a PQC-capable proxy.
- Never set `jdk.tls.namedGroups` to a classical-only list. bcrypt and AES are not materially weakened; RS256/ES256 JWTs (Nimbus) are exposed.
- Details: `pqc-security.md`.

## Actions

1. Terminate public TLS at an OpenSSL 3.5+ proxy/LB until the app runs on JDK 27+ or 25.0.5+ (JEP 527); verify the negotiated group there.
2. Move keystores and passwords into SSL bundles fed from Vault/env; enable `reload-on-update` for PEM certs.
3. Use `DelegatingPasswordEncoder` (bcrypt or argon2) and upgrade legacy hashes on login.
4. Do not rely on Spring Boot to encrypt properties; use Spring Cloud Vault or a secret manager.
5. Require TLS with verification on JDBC, Redis, Kafka and REST clients via bundles.

## Verification gaps

- Default enabled protocols/ciphers per embedded server not stated on the SSL page (2026-12-05).
- No Spring statement on PQC or on Nimbus ML-DSA JWS support.

## Sources

- https://docs.spring.io/spring-boot/reference/features/ssl.html (fetched 2026-12-05)
- https://docs.spring.io/spring-boot/reference/features/external-config.html (fetched 2026-12-05)
- https://docs.spring.io/spring-security/reference/features/authentication/password-storage.html (fetched 2026-12-05)
- https://openjdk.org/jeps/527 (fetched 2026-12-04)
- https://openjdk.org/jeps/496 (fetched 2026-12-04, search listing only)
- https://openjdk.org/jeps/497 (fetched 2026-12-04, search listing only)

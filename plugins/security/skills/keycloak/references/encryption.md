# Keycloak Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Keycloak keeps realms, users, credentials, sessions (persistent) and realm keys in its relational database. Keycloak itself does not encrypt the database: use the database engine's or volume encryption (see the `database` plugin skill for your engine).
- Passwords are hashed, not encrypted: Argon2 is the default since Keycloak 25; FIPS mode uses PBKDF2 (`pbkdf2-sha512` suggested), because Argon2 is not FIPS 140-2 approved.
- Realm signing/encryption keys (RSA, ECDSA, HMAC, AES providers) are stored in the database; protect DB backups like key material.
- Cluster mTLS keys: when Keycloak auto-generates them, the keys and certificate are stored in the database so all nodes can read them.
- Secrets in config (DB password, LDAP bind, client secrets via `${vault.*}`): use a vault provider rather than plaintext options. Keystores: PKCS12 default; BCFKS in strict FIPS mode, where JKS and PKCS12 are not supported.

## Transport encryption

- HTTPS listener (8443): `https-protocols` default `TLSv1.3,TLSv1.2`; `https-cipher-suites` unset means a "reasonable default"; unsupported values are silently ignored by the JRE. PEM (`https-certificate-file`, `https-certificate-key-file`) takes precedence over keystores; certificates reload every `1h` by default.
- Management interface (9000): `https-management-*` options, defaulting to the main HTTPS settings, protocols `TLSv1.3,TLSv1.2`.
- Insecure defaults: `https-key-store-password` and `https-management-key-store-password` default to `password`. Set them explicitly. `http-enabled=true` is for TLS-terminating proxies on a private network only.
- Embedded cluster (Infinispan/JGroups, port 7800): `cache-embedded-mtls-enabled` defaults to `true` for TCP stacks (default `jdbc-ping`); TLS 1.3 with an auto-generated self-signed RSA 3072 certificate (26.8), valid 60 days, rotated every 30 (`cache-embedded-mtls-rotation-interval-days`). UDP or TCP_NIO2 stacks need it disabled and encryption configured by hand.
- External Infinispan: `cache-remote-tls-enabled` defaults to `true`.
- Outbound (LDAPS, identity brokering, JDBC, SMTP): JDK JSSE; configure Keycloak's truststore (trusted certificates guide, not re-fetched) and use LDAPS/StartTLS and your JDBC driver's TLS options.
- TLS library: JDK JSSE (SunJSSE); in FIPS mode Bouncy Castle FIPS (`bc-fips`, `bctls-fips`), tested on OpenJDK 25, OpenJDK 21 recommended for FIPS 140-2.

## Post-quantum status

- Keycloak 26.8 has no PQC settings and no ML-DSA realm key provider. 27.0 (unreleased) adds experimental `tls-hybrid-key-exchange` and `webauthn-ml-dsa` features (https://github.com/keycloak/keycloak/blob/main/docs/guides/server/post-quantum-cryptography.adoc).
- Hybrid `X25519MLKEM768` on Keycloak's own listener needs JDK 27+ or 25.0.5+ (JEP 527); JDK 21 and older 25 updates do not offer it. FIPS mode (BCFIPS) gets nothing from JEP 527.
- Fastest route today is a PQC-capable reverse proxy with `--proxy-headers`. Details: `references/pqc-security.md`.

## Actions

1. Front Keycloak with a hybrid ML-KEM proxy (OpenSSL 3.5+ nginx/HAProxy or a cloud LB PQ policy) and keep re-encryption to Keycloak on a private network.
2. Set `https-protocols=TLSv1.3` where clients allow, and replace the default `password` keystore passwords.
3. Keep `cache-embedded-mtls-enabled=true` (or a service mesh) and enable TLS on JDBC and LDAP connections.
4. Encrypt the Keycloak database and its backups at the engine or volume level; they hold realm private keys.
5. Move config secrets into a vault provider; in FIPS strict mode use BCFKS keystores.

## Verification gaps

- Database-level field encryption of realm keys or credentials: not stated in the guides read (2026-12-05).
- Exact default cipher suite list: the guide says only "a reasonable default".
- Vault provider options were not re-fetched for this baseline.

## Sources

- https://www.keycloak.org/server/enabletls (fetched 2026-12-05)
- https://www.keycloak.org/server/fips (fetched 2026-12-05)
- https://www.keycloak.org/server/caching (fetched 2026-12-05)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java

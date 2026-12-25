# EJBCA Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (EJBCA 9.x, newest 9.9 as of December 2026, on WildFly/JBoss EAP, or the container/Helm deployment).

Read this for: CA key and database protection, TLS on EJBCA ports and the DB connection, and P-256/PQC CA key choices.

## Storage encryption

- **CA keys** live in crypto tokens: soft tokens (keystore protected by a token password) or HSMs via PKCS#11. Keep production CA keys in HSMs; `ca.keystorepass` applies only to default soft CA tokens (deprecated since 8.3).
- **Database:** EJBCA does not document encryption at rest for its database; use the DB engine's or volume encryption. EJBCA offers **integrity** protection: a `rowProtection` column on protected tables, configured in `conf/databaseprotection.properties` before first install. With an HSM only signature protection is available (no HMAC). `databaseprotection.tokenpin` activates that token at startup.
- **Stored passwords:** `password.encryption.key` encrypts passwords stored in the database; set a long random value. Auto-activation PINs can be stored encrypted. Keyfactor states cleartext passwords in `$EJBCA_HOME/conf` are acceptable if only the app-server user can read those files: lock permissions down.
- **Datasource passwords:** WildFly Credential Store masks them (Keyfactor: masking, not strong encryption). Generated PKCS#12 files under `p12/` must be protected like the conf files.
- **Key recovery:** escrowed end-entity keys are encrypted with a key recovery encryption key, which must still be RSA (see `pqc-security.md`): harvest-now-decrypt-later exposure.

## Transport encryption

- Ports: 8442 public HTTPS; 8443 HTTPS requiring a client certificate (Admin Web, restricted protocols). 3-port setup sets `need-client-auth=true` on `httpspriv`; 2-port setup uses `want-client-auth=true` (optional client auth).
- WildFly reference config: `protocols=["TLSv1.3","TLSv1.2"]`, TLS 1.3 suites `TLS_AES_256_GCM_SHA384:TLS_AES_128_GCM_SHA256:TLS_CHACHA20_POLY1305_SHA256`, `-Djdk.tls.ephemeralDHKeySize=2048` (Java 8 otherwise uses 1024-bit DH). TLS keystore can be PKCS12, JKS or PKCS11 (HSM). Optional OCSP checking of client certs on the `httpsTM` trust manager.
- TLS library is the JDK (JSSE); key-exchange groups follow the JDK, not EJBCA.
- **Database over TLS (container/Helm):** not default. Import the DB CA via `ejbca.importJvmTruststore`/`jvmTruststoreSecret` and use a JDBC URL with `ssl=true&sslmode=verify-full` (or mTLS with a PKCS#12 client key, alias `user`).
- **Container HTTP:** enforce HTTPS-only by emptying `services.proxyHttp.httpPort` (and `nginx.service.httpPort` for LoadBalancer) plus a force-SSL-redirect ingress annotation.

## Post-quantum status

- ML-DSA and ML-KEM (client certs) from 9.1, SLH-DSA from 9.3, LMS/HSS, XMSS and composite keys; SCEP has no PQC. Detail: `pqc-security.md`.
- Endpoint TLS is classical unless the JDK offers hybrid groups (needs JDK 27+ or 25.0.5+, JEP 527) or a PQ-capable proxy terminates TLS.
- Chrome intends to distrust CA keys using ECDSA P-256 from 2027-03-15 (Google, 2026-12-03); use secp384r1 or RSA for publicly trusted classical CAs.

## Actions

1. Move CA and database-protection keys to HSMs; never run production CAs on soft tokens.
2. Enable database protection before first install, encrypt the DB volume/engine, and set a strong `password.encryption.key`.
3. Use the 3-port layout with mandatory client auth on 8443, TLS 1.2/1.3 only, and DH 2048+.
4. Require TLS (`verify-full`) to the database and HTTPS-only ingress in container deployments.
5. Do not create browser-trusted CAs on P-256; front endpoints with a hybrid-ML-KEM proxy until the JDK supports it.

## Verification gaps

- Native database encryption at rest: not stated in EJBCA Security docs (9.5) as of 2026-12-05.
- Named TLS groups/PQ key exchange on WildFly config: not stated in the WildFly 32 page as of 2026-12-05.
- Container `TLSSETUP_ENABLED` behavior: not covered in the HTTPS-restriction page fetched 2026-12-05.

## Sources

- https://docs.keyfactor.com/ejbca/9.5/ejbca-security (fetched 2026-12-05)
- https://docs.keyfactor.com/ejbca/latest/wildfly-32 (fetched 2026-12-05)
- https://docs.keyfactor.com/container/latest/ejbca/connect-ejbca-to-a-database-over-tls (fetched 2026-12-05)
- https://docs.keyfactor.com/container/latest/ejbca/restrict-ejbca-access-to-https-tls (fetched 2026-12-05)
- https://docs.keyfactor.com/ejbca/9.6/post-quantum-cryptography-keys-and-signatures (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome; fetched 2026-12-05)

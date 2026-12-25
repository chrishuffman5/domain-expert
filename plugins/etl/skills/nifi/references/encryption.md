# Apache NiFi Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (NiFi 2.x System Administrator's Guide; the page is ~120k characters and the sensitive-properties section was not reached). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Sensitive properties key** (`nifi.sensitive.props.key` in `nifi.properties`): encrypts sensitive processor/controller-service properties and sensitive parameters in `flow.json.gz`; OpenID Connect also encrypts serialized state with it. Always set it explicitly; the guide lists it as a minimum step. `nifi.sensitive.props.algorithm` defaults to `NIFI_PBKDF2_AES_GCM_256` (`NIFI_ARGON2_AES_GCM_256` also supported); the key must be at least 12 characters (2.13.0 guide).
- The key itself sits in plaintext in `nifi.properties` unless that file is protected; treat `nifi.properties` and `bootstrap.conf` as secrets.
- **Keystore/truststore passwords** (`nifi.security.keystorePasswd`, `nifi.security.keyPasswd`, `nifi.security.truststorePasswd`) are also in `nifi.properties`. Store types: `BCFKS`, `JKS`, `PEM`, `PKCS12`.
- **Repositories** (FlowFile, content, provenance) hold staged flow data on local disk. Built-in repository encryption was removed in 2.0.0; use volume encryption.
- Data-level encryption in flows: `EncryptContentPGP` and cipher processors, or the destination's SSE (e.g. S3 encryption services).

## Transport encryption

- HTTPS UI/API via `nifi.web.https.host`/`nifi.web.https.port` with keystore/truststore properties above; restrict ciphers with `nifi.web.https.ciphersuites.include` / `.exclude`.
- `nifi.remote.input.secure=true` makes site-to-site and inter-cluster communication require two-way TLS.
- Processor TLS (`SSLContextService`), LDAP (`TLS - Protocol`, `TLS - Client Auth`: `REQUIRED`/`WANT`/`NONE`), and listeners (`ListenHTTP`, `HandleHttpRequest`) are configured per component.
- All TLS runs on the JVM's JSSE. NiFi 2.x **requires Java 21 or later**.

## Post-quantum status

- No Apache NiFi PQC statement on the pages read (fetched 2026-12-05).
- Java 21 JSSE has no hybrid TLS; hybrid `X25519MLKEM768` (configurable via `jdk.tls.namedGroups`) is on by default in JDK 27+ and 25.0.5+ (JEP 527).
- Site-to-site and cross-site flows carry bulk content: the main harvest-now-decrypt-later exposure. The sensitive properties key is symmetric and not Shor-exposed.

## Actions

1. Set a strong `nifi.sensitive.props.key` before first start and protect `nifi.properties`/`bootstrap.conf` (file permissions, secrets manager).
2. Run HTTPS only, with `nifi.remote.input.secure=true` for site-to-site and clusters; restrict cipher suites.
3. Encrypt the FlowFile, content and provenance repository volumes.
4. Require TLS (`SSLContextService`) on every processor connection to sources and sinks.
5. Front untrusted-facing UI/API and listening processors with a PQC-capable reverse proxy (OpenSSL 3.5+) until the service runs on a tested JDK 25.0.5+ or 27+ (JEP 527).

## Verification gaps

- Default TLS protocol versions and property-protection providers (Vault/KMS) were not checked.

## Sources

- https://github.com/apache/nifi/blob/rel/nifi-2.13.0/nifi-docs/src/main/asciidoc/administration-guide.adoc (sensitive properties, read 2026-12-25)
- https://cwiki.apache.org/confluence/display/NIFI/Release+Notes (2.0.0 removals, fetched 2026-12-25)
- https://nifi.apache.org/nifi-docs/administration-guide.html (fetched 2026-12-05, partial)
- https://nifi.apache.org/docs/nifi-docs/html/toolkit-guide.html (located via search 2026-12-05, not fetched)
- https://nifi.apache.org/components/org.apache.nifi.processors.pgp.EncryptContentPGP/ (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java

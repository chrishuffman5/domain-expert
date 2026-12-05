# Apache Cassandra Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Transparent data encryption covers **commit logs and hints only** (5.0). **SSTables are not encrypted.** Use volume encryption for data directories, snapshots and backups.
- Cipher: AES/CBC/PKCS5Padding. Keys via `JKSKeyProvider` with a JCEKS keystore.

## Transport encryption

- `client_encryption_options` and `server_encryption_options`; JKS, PKCS12 and PEM keystores; hot reload of certificates.
- **`internode_encryption` defaults to `none`.** Set `all`.
- TLS versions and suites follow JVM defaults unless set. Never use static-RSA or CBC suites such as `TLS_RSA_WITH_AES_256_CBC_SHA` (no forward secrecy).

```yaml
server_encryption_options:
  internode_encryption: all
  accepted_protocols: [TLSv1.3, TLSv1.2]
  cipher_suites: [TLS_AES_256_GCM_SHA384, TLS_AES_128_GCM_SHA256,
                  TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384, TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384]
client_encryption_options:
  enabled: true
  optional: false
  accepted_protocols: [TLSv1.3, TLSv1.2]
```

## Post-quantum status

- JVM engine: key exchange comes from the JDK. OpenJDK JEP 527 (hybrid X25519MLKEM768 as preferred default group) is still Candidate with no delivery release. One third-party test reported Amazon Corretto 27 negotiating X25519MLKEM768; treat JVM PQ support as unconfirmed until your JDK vendor documents it.

## Actions

1. Turn on internode encryption (`all`); it is off by default.
2. Encrypt the volumes for data directories; TDE does not cover SSTables.
3. Remove static-RSA/CBC suites from `cipher_suites`.
4. Track your JDK vendor for hybrid key exchange.

## Sources

- https://cassandra.apache.org/doc/latest/cassandra/managing/operating/security.html
- https://cassandra.apache.org/doc/latest/cassandra/managing/configuration/cass_yaml_file.html
- https://openjdk.org/jeps/527

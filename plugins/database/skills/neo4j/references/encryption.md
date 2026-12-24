# Neo4j Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- **None.** The security checklist says to use volume encryption. Apply it to data, transaction logs and backup locations.
- Aura (managed) encrypts storage by the provider.

## Transport encryption

- SSL framework covers Bolt, HTTPS, cluster and backup. TLS 1.2 and 1.3 by default.
- Java TLS, or an OpenSSL-derived provider through netty-tcnative.
- CBC suites dropped from 2025.01.
- Client certificates: optional for Bolt and HTTPS, **required** for cluster and backup.

```properties
dbms.ssl.policy.bolt.enabled=true
dbms.ssl.policy.bolt.tls_versions=TLSv1.3
server.bolt.tls_level=REQUIRED
dbms.ssl.policy.cluster.enabled=true
```

## Post-quantum status

- JVM engine: key exchange comes from the JDK. OpenJDK JEP 527 (hybrid `X25519MLKEM768` as the preferred default group) shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027). With netty-tcnative, it follows that native library instead.

## Actions

1. Set `server.bolt.tls_level=REQUIRED` and enable the cluster and backup policies.
2. Encrypt volumes; Neo4j will not.

## Sources

- https://neo4j.com/docs/operations-manual/current/security/ssl-framework/
- https://neo4j.com/docs/operations-manual/current/security/checklist/
- https://openjdk.org/jeps/527

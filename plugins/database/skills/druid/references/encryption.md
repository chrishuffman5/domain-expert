# Apache Druid Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- **None.** "Druid does not encrypt files for deep storage"; it relies on the storage system. Turn on S3/GCS/Azure/HDFS encryption for deep storage, and volume encryption for segment caches.

## Transport encryption

- Jetty with JVM defaults. `druid.server.https.*` include/exclude lists for protocols and suites.
- **TLS port off and plaintext port on by default.** Set `druid.enableTlsPort=true` and `druid.enablePlaintextPort=false` on every service.

```properties
druid.enablePlaintextPort=false
druid.enableTlsPort=true
druid.server.https.includeProtocols=["TLSv1.3","TLSv1.2"]
druid.client.https.protocol=TLSv1.3
```

## Post-quantum status

- JVM engine: key exchange comes from the JDK. OpenJDK JEP 527 (hybrid `X25519MLKEM768` as the preferred default group) shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027).

## Actions

1. Disable the plaintext port cluster-wide; this matters more than any key-exchange upgrade.
2. Encrypt deep storage and metadata store connections.

## Sources

- https://druid.apache.org/docs/latest/operations/tls-support
- https://druid.apache.org/docs/latest/operations/security-overview
- https://openjdk.org/jeps/527

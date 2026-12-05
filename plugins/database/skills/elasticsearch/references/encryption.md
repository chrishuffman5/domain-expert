# Elasticsearch Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- **Self-managed: none.** Docs suggest dm-crypt, outside Elastic support. Snapshot repositories need their own encryption (S3 SSE, etc.).
- Elastic Cloud: encrypted; Elastic Cloud Hosted supports bring-your-own-key. Cipher not stated.

## Transport encryption

- JDK TLS. HTTP and transport layers, auto-configured on first start (8.0+). TLS 1.2 and 1.3 enabled by default.
- `xpack.security.http.ssl.supported_protocols` and `xpack.security.transport.ssl.supported_protocols` restrict versions.

## Post-quantum status

- JVM engine: key exchange comes from the JDK. OpenJDK JEP 527 (hybrid X25519MLKEM768 as preferred default group) is still Candidate with no delivery release. One third-party test reported Amazon Corretto 27 negotiating X25519MLKEM768; treat JVM PQ support as unconfirmed until your JDK vendor documents it.

## Actions

1. Keep the auto-configured TLS; never disable `xpack.security`.
2. Encrypt data and snapshot storage on self-managed clusters.
3. Track the bundled JDK for hybrid key exchange.

## Sources

- https://www.elastic.co/docs/deploy-manage/security
- https://www.elastic.co/docs/deploy-manage/security/supported-ssltls-versions-by-jdk-version
- https://openjdk.org/jeps/527

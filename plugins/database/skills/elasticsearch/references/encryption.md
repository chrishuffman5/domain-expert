# Elasticsearch Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- **Self-managed: none.** Docs suggest dm-crypt, outside Elastic support. Snapshot repositories need their own encryption (S3 SSE, etc.).
- Elastic Cloud: encrypted; Elastic Cloud Hosted supports bring-your-own-key. Cipher not stated.

## Transport encryption

- JDK TLS. HTTP and transport layers, auto-configured on first start (8.0+). TLS 1.2 and 1.3 enabled by default.
- `xpack.security.http.ssl.supported_protocols` and `xpack.security.transport.ssl.supported_protocols` restrict versions.

## Post-quantum status

- JVM engine: key exchange comes from the JDK. OpenJDK JEP 527 (hybrid `X25519MLKEM768` as the preferred default group) shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027).

## Actions

1. Keep the auto-configured TLS; never disable `xpack.security`.
2. Encrypt data and snapshot storage on self-managed clusters.
3. For hybrid key exchange, upgrade to a release that bundles JDK 27 (9.5.5+, 9.6, 9.4.10 or 8.19.27, checked in the Elastic source 2026-12-24) and verify the negotiated group.

## Sources

- https://www.elastic.co/docs/deploy-manage/security
- https://www.elastic.co/docs/deploy-manage/security/supported-ssltls-versions-by-jdk-version
- https://openjdk.org/jeps/527

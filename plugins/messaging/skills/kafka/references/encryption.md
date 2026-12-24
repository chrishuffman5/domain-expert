# Apache Kafka Encryption and Post-Quantum Status

> Baseline compiled 2026-12-05. The Apache Kafka security page could not be fetched in this pass (the documentation URL returned a redirect stub); config names below are the ones this skill already documents. Documentation baseline, not a runtime audit: verify against the running broker version and `server.properties`.

## Storage encryption

- **None built in.** Apache Kafka writes log segments, KRaft metadata logs and consumer offsets to local disk unencrypted; at-rest protection comes from the volume/filesystem (LUKS, cloud disk encryption) ("Apache Kafka does not encrypt data at rest", https://kafka.apache.org/44/security/security-model/, fetched 2026-12-05).
- **Tiered storage** (remote log segments in S3/GCS/Azure Blob): encrypted by the object store's own SSE/CMK settings, not by Kafka.
- **Secrets in config**: `server.properties`, Connect worker and connector configs hold keystore passwords and SASL/JAAS credentials; use a config provider (file/directory/env) or externalized secrets rather than plaintext files.
- **SCRAM credentials** are stored as salted hashes in the metadata log; protect the controller quorum like a credential store.
- Payload confidentiality from the broker needs application-level (envelope) encryption before producing.
- **Confluent Platform / Confluent Cloud**: Confluent-operated storage encryption and BYOK options are a Confluent product feature; not re-checked in this pass [UNVERIFIED].

## Transport encryption

- Listeners default to `PLAINTEXT`; TLS is opt-in per listener via `listener.security.protocol.map` (`SSL`, `SASL_SSL`). Every leg is configured separately: client listeners, inter-broker (`inter.broker.listener.name`), KRaft controllers (`controller.listener.names`), MirrorMaker 2, Connect/REST endpoints.
- TLS comes from the JVM's JSSE (or a pluggable `ssl.engine.factory.class`); protocols via `ssl.enabled.protocols` / `ssl.protocol`. Bulk cipher via `ssl.cipher.suites`; key-exchange groups only via the JVM property `jdk.tls.namedGroups`.
- Authentication: mTLS (`ssl.client.auth=required`) or SASL (`GSSAPI`, `PLAIN`, `SCRAM-SHA-256/512`, `OAUTHBEARER`). Never run `SASL_PLAINTEXT` with `PLAIN` outside a lab: passwords cross the wire in clear.
- librdkafka clients use the OpenSSL they are linked against; Go clients use `crypto/tls`.

## Post-quantum status

- No Apache Kafka or Confluent PQC statement confirmed. Brokers and Java clients get hybrid `X25519MLKEM768` on JDK 27+ or 25.0.5+ (JEP 527); JDK 17 and 21, and 25 before 25.0.5, stay classical.
- librdkafka on OpenSSL 3.5+ and Go clients on Go 1.24+ (with `go 1.24`+ in `go.mod`) can offer the hybrid now, but a JSSE broker on an older JDK negotiates classical.
- Read `pqc-security.md` for the exposure inventory, JVM configuration, verification and interim hardening.

## Actions

1. Map every listener to `SSL` or `SASL_SSL`, including inter-broker and controller listeners; remove `PLAINTEXT` and `SASL_PLAINTEXT`.
2. Require client authentication (mTLS or SCRAM/OAUTHBEARER over TLS); restrict ACLs.
3. Encrypt broker data volumes and tiered-storage buckets with customer-managed keys.
4. Set `ssl.enabled.protocols=TLSv1.3` once all clients support it; never pin a classical-only `jdk.tls.namedGroups`.
5. Envelope-encrypt long-retention sensitive payloads at the producer.

## Verification gaps

- Kafka security documentation not fetched on 2026-12-05 (redirect stub); defaults for `ssl.enabled.protocols` and the no-at-rest-encryption statement are carried from this skill, not re-read.
- Confluent Cloud/Platform encryption and BYOK specifics not re-checked.

## Sources

- https://kafka.apache.org/documentation/#security_ssl (fetch attempted 2026-12-05, returned redirect stub)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent; `tlsmlkem` and `go.mod` semantics)

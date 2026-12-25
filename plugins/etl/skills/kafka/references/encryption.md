# Apache Kafka (ETL: Connect, CDC, pipelines) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (Kafka 4.4 docs). Documentation baseline, not a runtime audit: verify against the running version. Broker-level detail lives in the messaging plugin's `kafka` skill (`references/encryption.md`, `references/pqc-security.md`); this file keeps the ETL angle.

## Storage encryption

- **None built in.** "Apache Kafka does not encrypt log segments, indexes, snapshots, or controller metadata on disk." Options per the security model: filesystem/block-device encryption, producer-side message encryption, or tiered storage on a remote store that encrypts its own data.
- **Secrets in config**: Connect worker and connector configs carry source/sink database passwords, cloud keys and keystore passwords. Use `ConfigProvider` indirection rather than cleartext; for file-based providers set `allowed.paths` to the secret directories.
- **Dynamic broker configs**: do not rely on `password.encoder.secret` on 4.x. The `password.encoder.*` configs were removed with ZooKeeper mode (the 4.4 security model page still mentions them; the ZooKeeper-to-KRaft notes list them as removed). Treat the metadata log as sensitive and protect it with volume encryption.
- **Connect internal topics** (`config.storage.topic`, `offset.storage.topic`, `status.storage.topic`) sit unencrypted on brokers like any topic; connector configs in them can expose secrets that were not externalized.
- **Staging**: sink connectors that buffer to local disk or object storage (S3/GCS/ADLS sinks) inherit that store's encryption.

## Transport encryption

- "Security is off by default": a fresh cluster accepts unauthenticated `PLAINTEXT` on every listener, and `security.inter.broker.protocol` defaults to `PLAINTEXT`. TLS is opt-in per listener.
- Hostname verification is on by default for clients and inter-broker links since Kafka 2.0.0 (`ssl.endpoint.identification.algorithm`).
- `ssl.client.auth`: `none`, `required`, `requested`; "requested" is discouraged as a false sense of security. Use `required` for mTLS.
- TLS comes from the JVM default security provider (`ssl.provider`); key-exchange groups only via the JVM property `jdk.tls.namedGroups`.
- **ETL legs, each with its own TLS**: Connect worker to brokers (worker `ssl.*`/`sasl.*`, plus `producer.`/`consumer.`/`admin.` prefixes), connector to source/sink (JDBC URL options, cloud SDKs), Connect REST API (its own listener; see the Connect security model page), MirrorMaker 2 links, Schema Registry. "Securing the broker is necessary but not sufficient."

## Post-quantum status

- No Apache Kafka PQC statement; the SSL page does not mention named groups or quantum (fetched 2026-12-05).
- Brokers, Connect workers and Java connectors get hybrid `X25519MLKEM768` on JDK 27+ or 25.0.5+ (JEP 527). Connectors using a native or SDK TLS stack may differ: check each.
- CDC topics and long-retention sink buffers are the harvest-now-decrypt-later exposure. See the messaging `kafka` skill's `pqc-security.md` for the broker inventory and JVM configuration.

## Actions

1. Move every listener, including inter-broker and controller, to `SSL` or `SASL_SSL`; require client auth for Connect workers.
2. Externalize connector secrets via `ConfigProvider` with `allowed.paths`; audit `config.storage.topic` for cleartext secrets.
3. Secure the Connect REST API (TLS + authentication) and restrict who can create connectors.
4. Require TLS in every source/sink connection string (JDBC `ssl`/`sslmode` options, cloud endpoints).
5. Encrypt broker and Connect worker volumes; envelope-encrypt sensitive CDC payloads with long retention.
6. Never pin a classical-only `jdk.tls.namedGroups`; front external legs with a PQC-capable proxy until the service runs on JDK 27+ or 25.0.5+ (JEP 527).

## Verification gaps

- Default for `ssl.enabled.protocols` and TLS 1.3 support are not stated on the 4.4 SSL page (its examples still list TLSv1.2/1.1/1); confirm with the broker config reference.
- Connect REST API security model page not read in this pass.

## Sources

- https://kafka.apache.org/44/security/security-model/ (fetched 2026-12-05)
- https://kafka.apache.org/44/security/encryption-and-authentication-using-ssl/ (fetched 2026-12-05)
- https://kafka.apache.org/43/configuration/kafka-connect-configs/ (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java

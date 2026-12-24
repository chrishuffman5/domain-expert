# Apache Spark Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (Spark 4.3.0 security page). Documentation baseline, not a runtime audit: verify against the running version. Managed platforms decide much of this: see the database plugin's `databricks` skill for Databricks (inter-worker encryption, customer-managed keys).

## Storage encryption

- **Local storage encryption** `spark.io.encryption.enabled` (default `false`, since 2.1.0): covers shuffle files, shuffle spills and on-disk blocks (cache, broadcast). Key size `spark.io.encryption.keySizeBits` default `128` (`128`/`192`/`256`); key generator `spark.io.encryption.keygen.algorithm` default `HmacSHA1`. Enable RPC encryption with it.
- **Not covered**: output from `saveAsTable`/`saveAsHadoopFile` and user-created temp files. Table and file output follows the sink's encryption (S3/ADLS/GCS SSE, HDFS encryption zones, Delta/Iceberg on encrypted storage).
- **Secrets**: `spark.authenticate.secret` is per-application on YARN (secure only if YARN RPC encryption is on) and on Kubernetes is passed to executors as environment variables, visible to anyone who can list pods in the namespace. Prefer `spark.authenticate.secret.file` / `.driver.file` / `.executor.file` (3.0.0+) and lock down namespace RBAC. SSL passwords can come from Hadoop Credential Providers (`hadoop.security.credential.provider.path`).

## Transport encryption

- "Security features like authentication are not enabled by default"; `spark.authenticate` default `false`.
- **TLS for RPC (preferred)**: `spark.ssl.rpc.enabled` must be set explicitly (not inherited from `spark.ssl.enabled`); Netty TLS. Takes precedence over AES RPC encryption if both are on.
- **AES RPC encryption (legacy)**: `spark.network.crypto.enabled` (default `false`, needs `spark.authenticate`). Default cipher `spark.network.crypto.cipher=AES/CTR/NoPadding` is **not authenticated**; set `AES/GCM/NoPadding`. Set `spark.network.crypto.authEngineVersion=2` (KDF applied; versions 1 and 2 are incompatible). SASL encryption is deprecated.
- **UI / History Server / standalone**: `spark.ssl.ui`, `spark.ssl.historyServer`, `spark.ssl.standalone` namespaces; `${ns}.protocol` has no default and is required when enabled; `${ns}.needClientAuth` default `false`; ciphers fall back to the JRE default.
- **Source/sink connectors** (JDBC, S3A/ABFS/GCS, Kafka) each negotiate their own TLS, mostly through the JVM's JSSE.

## Post-quantum status

- No Apache Spark PQC statement; the security page does not mention quantum and does not name the RPC key-exchange algorithm (fetched 2026-12-05).
- JSSE-based TLS (RPC, UI, JDBC) gets hybrid `X25519MLKEM768` on JDK 27+ or 25.0.5+ (JEP 527). SDKs with their own TLS stack may negotiate hybrid groups earlier; check per connector.
- Local storage encryption and AES RPC are symmetric; shuffle/spill keys are not Shor-exposed, but treat the undocumented AES RPC key exchange as classical.

## Actions

1. Enable `spark.authenticate`, then `spark.ssl.rpc.enabled` (or AES RPC with `AES/GCM/NoPadding` and auth engine version 2).
2. Enable `spark.io.encryption.enabled` with `keySizeBits=256` for sensitive jobs.
3. Enable TLS with an explicit `protocol` for UI and History Server; restrict who can list pods or read YARN secrets.
4. Require TLS on every JDBC/object-store connection and encrypt sink storage with customer-managed keys.
5. On managed platforms, follow the platform's inter-node encryption and runtime JDK; never swap the JDK for PQC.

## Verification gaps

- Minimum Java version and TLS default protocol not stated on the security page; the version that added `spark.ssl.rpc.enabled` is not stated.

## Sources

- https://spark.apache.org/docs/latest/security.html (fetched 2026-12-05; Spark 4.3.0)
- https://spark.apache.org/security.html (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java

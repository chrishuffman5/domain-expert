# Iceberg Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption
> Source: https://iceberg.apache.org/docs/latest/encryption/ ; https://iceberg.apache.org/docs/latest/configuration/ ; https://iceberg.apache.org/gcm-stream-spec/

Two independent layers. Neither is turned on by Iceberg itself.

### Table encryption (client side)

- **Off by default.** Covers data, delete, manifest and manifest-list files, with tamper detection.
- **`metadata.json` is not encrypted.** Schema, partition specs, properties and snapshot summaries stay readable.
- Needs a Hive or REST catalog, and Parquet or Avro data files. ORC is not listed.
- Column statistics are protected, because manifests are encrypted.

```properties
# catalog
spark.sql.catalog.cat.encryption.kms-type=aws
```
```sql
CREATE TABLE cat.db.pii (id BIGINT, name STRING) USING iceberg
TBLPROPERTIES ('format-version'='3',
               'encryption.key-id'='<kms-master-key-id>',
               'encryption.data-key-length'='32');
```

| Setting | Values |
|---|---|
| `encryption.kms-type` | `aws`, `azure`, `gcp`, `aliyun`, `snowflake` |
| `encryption.kms-impl` | Your own `KeyManagementClient` (wrap and unwrap) |
| `encryption.key-id` | Master key in the KMS. A table property |
| `encryption.data-key-length` | 16 (**default, AES-128**), 24 or 32 bytes |

Key hierarchy: per-file data key, held in the manifest; manifest keys, held in the manifest list; manifest-list key metadata, encrypted by a key-encryption key (KEK) in the table's `encryption-keys`; the KEK, wrapped by the KMS master key. KEKs rotate on a NIST SP 800-57 period and old ones are kept. **Losing the KMS master key loses the table.**

Ciphers: manifests and lists use AES-GCM Stream, with a random 12-byte nonce and 16-byte tag per block. Parquet uses modular encryption, either AES-GCM or GCM+CTR; the CTR parts are not authenticated (https://parquet.apache.org/docs/file-format/data-pages/encryption/).

Limits to plan for:
- The catalog must stop anyone changing or removing `encryption.key-id`, and must not trust an unprotected `metadata.json`. Keep it in a trusted store or on tamper-proof storage, or check it against external checksums.
- With a REST catalog and a client-side KMS, catalog start-up fails if access delegation is also requested, unless `rest.encryption.access-delegation-enabled=true`.
- Support: Java reads and writes. Trino only reads (AWS, Azure, GCP). PyIceberg, Rust, Go and C++ do not (https://iceberg.apache.org/status/).
- **Use Iceberg 1.12.0 or later.** Before that, Spark `rewrite_manifests` wrote manifests unencrypted (https://iceberg.apache.org/releases/).
- In Trino, keep `iceberg.encryption.plaintext-files-allowed-for-encrypted-tables` at `false`.

Verify with a downloaded file. Encrypted Parquet starts with `PARE`, manifests and lists with `AGS1`:

```bash
head -c 4 data-file.parquet | hexdump -C
```

### Storage-side encryption
> Source: https://iceberg.apache.org/docs/latest/aws/ ; https://py.iceberg.apache.org/configuration/

- Java S3FileIO: `s3.sse.type` is `none` by default, or `s3`, `kms`, `dsse-kms`, `custom`. `s3.sse.key` defaults to `aws/s3` for KMS. With `none`, the bucket's own default encryption still applies.
- PyIceberg honours its S3 SSE settings **only with FsspecFileIO**. PyArrowFileIO ignores them with a warning. Enforce SSE in the bucket policy, not in client config.
- This layer does not protect against a principal who can read the bucket.
- The catalog's own store (HMS, JDBC, Polaris or Nessie database) needs separate at-rest encryption. Iceberg docs do not cover it.

## Transport encryption
> Source: https://iceberg.apache.org/docs/latest/rest-catalog/ ; https://iceberg.apache.org/docs/latest/jdbc/ ; https://py.iceberg.apache.org/configuration/

Iceberg is a library. TLS comes from the JVM or Python runtime and from the server.

| Channel | Default | To secure it |
|---|---|---|
| Engine to REST catalog | Whatever the `uri` says. Doc examples include `http://` | Use `https://`. For custom trust, protocols or ciphers, set `rest.client.tls.configurer-impl` |
| PyIceberg to REST catalog | Same | `ssl.cabundle`; mutual TLS with `ssl.client.cert` and `ssl.client.key` |
| Engine to JDBC catalog | The driver's default | Pass driver options, such as `jdbc.useSSL=true` and `jdbc.verifyServerCertificate=true` |
| Engine to Hive Metastore | Thrift; TLS not stated in Iceberg docs | Use the metastore's own docs |
| Engine to object storage | The storage SDK's | See the storage skill, such as `storage:aws-s3` |

- A TLS configurer that returns a hostname verifier **replaces** the JVM's hostname check. A permissive one turns verification off.
- No minimum TLS version is stated.

## Post-quantum status
> Source: https://iceberg.apache.org/docs/latest/encryption/

- The Iceberg docs, spec and release notes read contain no mention of post-quantum cryptography (text search, 2026-12-24).
- Bulk encryption is symmetric AES-GCM. The 128-bit default is the setting to change: use 32-byte keys.
- Wrapping of the KEK is done by the KMS. Ask that provider which algorithm its key uses.
- Hybrid key exchange in transit depends on the JVM, Python's TLS library, the catalog's load balancer and the storage endpoint. Measure each hop.

## Actions

1. Set default encryption on the bucket and block direct reads by users.
2. Use `https://` for every catalog URI, and turn authentication on.
3. For sensitive tables on storage you do not fully trust, enable table encryption with 32-byte keys on Iceberg 1.12.0 or later. First confirm that every reader supports it.
4. Protect the KMS master key from deletion, and lock `encryption.key-id` in the catalog.
5. Encrypt and back up the catalog database.
6. After enabling, check the magic bytes of a data file and a manifest.

## Verification gaps

- Wrapping algorithm used by each KMS client: not stated.
- `aliyun` and `snowflake` KMS client configuration: not captured.
- Server-side TLS for Polaris, Nessie and Hive Metastore: not captured.
- Whether enabling encryption re-encrypts files already in a table: not captured. Assume it does not, and rewrite.

## Sources
- https://iceberg.apache.org/docs/latest/encryption/ (fetched 2026-12-24)
- https://iceberg.apache.org/docs/latest/configuration/ (fetched 2026-12-24)
- https://iceberg.apache.org/gcm-stream-spec/ (fetched 2026-12-24)
- https://parquet.apache.org/docs/file-format/data-pages/encryption/ (fetched 2026-12-24)
- https://iceberg.apache.org/docs/latest/aws/ (fetched 2026-12-24)
- https://iceberg.apache.org/docs/latest/jdbc/ (fetched 2026-12-24)
- https://iceberg.apache.org/docs/latest/rest-catalog/ (fetched 2026-12-24)
- https://iceberg.apache.org/status/ (fetched 2026-12-24)
- https://iceberg.apache.org/releases/ (fetched 2026-12-24)
- https://py.iceberg.apache.org/configuration/ (fetched 2026-12-24)
- https://trino.io/docs/current/connector/iceberg.html (fetched 2026-12-24)

Fetched: 2026-12-24

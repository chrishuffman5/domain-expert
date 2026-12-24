# Database Encryption Briefing: Storage and Network Transport

**Prepared:** December 4, 2026
**Scope:** the 29 engines covered by the `database` domain plugin
**Purpose:** baseline of currently supported encryption, for post-quantum cryptography (PQC) migration planning

> Per-engine detail and action items live in each engine skill at `skills/<engine>/references/encryption.md`. This file is the cross-engine baseline and the source those files were seeded from. Read it for "which databases support X", PQC migration planning, or encryption comparisons across engines.

## How to read this briefing

- **Scope taken.** Each engine is described as its vendor documents it today. The self-managed product comes first. The managed service is described where the engine exists only as a service, or where it behaves differently.
- **Evidence.** Every statement comes from vendor documentation fetched on December 4, 2026 (links at the end). "Not stated" means the page read did not say. It does not mean the feature is absent. Items that could not be confirmed are listed under *Verification gaps*.
- **This is a documentation baseline, not a runtime audit.** Nothing here was tested against a running instance.
- **Quantum exposure.** AES and SHA-2 are not being replaced. The exposure sits in three places: TLS key exchange (recorded traffic can be decrypted later), TLS certificates and signatures, and any asymmetric key that wraps a storage key.

## Headline findings

1. **Storage encryption is AES everywhere. Mode and key length vary.** Two documented defaults are below AES-256: ScyllaDB (AES-128, CBC) and ClickHouse encrypted disks (AES-128, CTR). DuckDB is the only engine here whose documented default for file encryption is an authenticated mode (AES-256-GCM). MongoDB offers GCM on Linux only.
2. **In the documentation read, nine engines have no native storage encryption:** PostgreSQL core, self-hosted TimescaleDB, Redis, Neo4j, self-managed Elasticsearch, self-managed OpenSearch, Druid, InfluxDB (OSS v2 and InfluxDB 3), and the SQLite core. Memcached is in-memory. Cassandra's transparent data encryption covers only commit logs and hints, not SSTables. All of these depend on volume or cloud-storage encryption.
3. **Asymmetric keys sit in the storage path mainly in the Microsoft stack.** SQL Server protects the TDE database encryption key with a certificate or asymmetric key. Always Encrypted wraps column keys with RSA-OAEP. Cosmos DB and Synapse customer-managed keys are RSA keys in Azure Key Vault. Elsewhere, the key hierarchies that state a key type are symmetric (MySQL, MariaDB, Oracle, and the AWS services that name one).
4. **TLS 1.2 is the common floor. TLS 1.3 is widely available but is rarely the enforced minimum.** Several engines still ship with encryption off for some traffic: Druid (TLS port off, plaintext port on), Cassandra (internode encryption `none`), Redshift (`require_SSL` false), Databricks (worker-to-worker traffic), and DuckDB Quack on local URIs.
5. **Post-quantum key exchange is documented today for a short list:** MySQL 26.7, Oracle AI Database 26ai, and DynamoDB endpoints. PostgreSQL 18+ and MariaDB 12.3.3+ are listed by AWS as PQ-capable on RDS. Google documents ML-KEM inside its internal service-to-service layer. No vendor statement was found for the other engines.
6. **The TLS stack decides each engine's upgrade path.** OpenSSL-based engines (PostgreSQL, MySQL, MariaDB, MongoDB on Linux, Redis, Memcached, ClickHouse, DuckDB httpfs) can pick up hybrid key exchange once built against OpenSSL 3.5+, subject to each engine's own group settings. JVM-based engines (Cassandra, Elasticsearch, OpenSearch, Druid, Neo4j) depend on the JDK: hybrid key exchange (JEP 527) is on by default in JDK 27+ and 25.0.5+. The rest are provider-managed.

## Table 1: Storage encryption

| Engine (docs version read) | Native storage encryption | Cipher and mode | Key protection | Notes |
|---|---|---|---|---|
| **PostgreSQL** (19) | None described in core | n/a | n/a | Docs point to file-system or block encryption (dm-crypt + LUKS), `pgcrypto` for columns, or client-side encryption |
| **TimescaleDB** | Self-hosted: inherits PostgreSQL. Tiger Cloud: yes | Tiger Cloud: AES-256 | AWS KMS | Active databases and backups encrypted on Tiger Cloud |
| **SQL Server** (2017+ page) | TDE; Always Encrypted | TDE: AES_128, AES_192, AES_256 (TRIPLE_DES_3KEY deprecated since 2016). Always Encrypted: AES-256-CBC + HMAC-SHA-256 | TDE key protected by a server certificate, or an asymmetric key in an EKM provider (private key up to 3072 bits). Always Encrypted column keys wrapped with RSA-OAEP | TDE covers data files, log, `tempdb`, backups. Not FILESTREAM or system databases |
| **MySQL** (9.7 manual) | InnoDB data-at-rest encryption | AES. ECB wraps tablespace keys; CBC encrypts data. Key size not stated | Master key in keyring encrypts per-tablespace keys | Redo and undo log encryption off by default. File keyring in all editions; KMIP, AWS KMS, HashiCorp are Enterprise |
| **MariaDB** | TDE via key-management plugins | AES_CBC default; AES_CTR optional (File Key Management only). 256-bit keys in examples | Symmetric keys from File, HashiCorp Vault, or AWS KMS plugin | Covers InnoDB, Aria, binary and relay logs, temp files. Not `.frm` metadata or error, general, slow logs. Galera GCache encryption is Enterprise only |
| **Oracle** (23ai/26ai) | TDE, column and tablespace | AES (default AES256), ARIA, 3DES168. GOST and SEED removed | Master key in keystore encrypts table and tablespace keys | Keystore: TDE wallet (PKCS#12), Oracle Key Vault, OCI Vault. TDE PKI keys desupported in 23ai |
| **SQLite** | Core: none. SEE (licensed extension): yes | SEE: AES-256 OFB (recommended), AES-128 OFB, AES-128 CCM, AES-256 GCM, RC4 (legacy) | Key supplied by application (PRAGMA, URI, C API) | SQLCipher (third party): AES-256-CBC, HMAC-SHA512, PBKDF2-HMAC-SHA512 at 256,000 iterations |
| **DuckDB** (2.0 LTS) | Yes, `ATTACH ... ENCRYPTION_KEY` | AES-256 GCM default; CBC or CTR selectable | Key supplied at attach; derivation not documented | Covers main file, WAL, temp files. Built-in mbedTLS, or OpenSSL through `httpfs` (faster) |
| **MongoDB** (9.0 current) | Encrypted Storage Engine, Enterprise only | AES256-CBC default; AES256-GCM on Linux only | External master key (KMIP recommended, or local keyfile) encrypts per-database keys | Audit log encrypted only with KMIP (6.0+). Queryable Encryption from 7.0 |
| **Couchbase** (8.0) | Native, Enterprise only | Not stated on pages read | Data keys encrypted by key-encryption keys; sources: Couchbase secret management (master password), AWS KMS, KMIP | Bucket data per bucket; config, logs, audit optional. Master password is empty until set |
| **Cosmos DB** | Always on | AES-256 | Service-managed keys; optional customer-managed RSA key in Key Vault as a second layer (3072-bit minimum recommended) | Customer-managed keys must be set at account creation |
| **DynamoDB** | Always on | AES-256 | Envelope encryption; a KMS key encrypts the root of the hierarchy. AWS owned, AWS managed, or customer managed | Tables, indexes, streams, backups, global tables, DAX |
| **Redis** | None in docs read | n/a | n/a | Redis Software recommends Linux file-system encryption; private keys can be PEM-encrypted |
| **Memcached** | Not applicable (in-memory) | n/a | n/a | Docs do not address storage |
| **ElastiCache** | Valkey 7.2+, Redis OSS 4.0.10+; Memcached serverless only | Not stated in general; XTS-AES-256 named for i8ge NVMe | AWS-owned key or customer-managed symmetric KMS key | Node-based: set at creation only. Always on for serverless |
| **Cassandra** (5.0) | Commit log and hints only | AES/CBC/PKCS5Padding | `JKSKeyProvider` with a JCEKS keystore | SSTables are not covered |
| **ScyllaDB** (2026.4) | Yes | AES/CBC/PKCS5Padding, **128-bit default** (192 and 256 available); AES/ECB; Blowfish/CBC | Local file (default), KMIP, AWS KMS, GCP KMS, Azure Key Vault | SSTables per table, commit logs, hints, some system tables |
| **Neo4j** | None | n/a | n/a | Security checklist says to use volume encryption |
| **Neptune** | Yes, at creation only | Not stated on page | AWS KMS (`aws/rds` default, or your key) | Covers storage, logs, backups, snapshots. Not logs exported to CloudWatch |
| **Elasticsearch** (9.0+) | Self-managed: none. Elastic Cloud: yes | Not stated | Elastic Cloud Hosted supports bring-your-own-key | Docs suggest dm-crypt for self-managed, outside Elastic support |
| **OpenSearch** | Self-managed: not covered in pages read. Amazon OpenSearch Service: yes | AES-256 | AWS KMS, symmetric keys only | Service covers indexes, logs, swap, automated snapshots. Not manual snapshots |
| **ClickHouse** | `encrypted` disk type. Cloud: provider default plus optional TDE | Disk: **AES_128_CTR default**; AES_192_CTR, AES_256_CTR. Cloud TDE: AES_256_CTR | Disk keys in server config. Cloud: customer KMS key (AWS, GCP, Azure) wraps the data key | Cloud TDE is Enterprise and creation-time only |
| **Druid** | None | n/a | n/a | "Druid does not encrypt files for deep storage"; relies on the storage system |
| **InfluxDB** | OSS v2 and InfluxDB 3: no option found. Cloud Dedicated: yes | Cloud Dedicated: AES-256 | Cloud provider managed; customer-managed keys not supported | |
| **Snowflake** | Always on | AES, hierarchical key model (key size not stated on page) | Root key in cloud HSM, then account, table, and file keys. Tri-Secret Secure adds a customer key from AWS KMS, Azure Key Vault, or Google Cloud KMS | Keys rotate at 30 days. Annual rekeying needs Enterprise Edition |
| **BigQuery** | Always on | AES (key size not stated on page) | Google-managed key-encryption keys, or customer-managed keys in Cloud KMS | |
| **Redshift** | On by default for new clusters | Not stated on page | Four tiers: root key, cluster key, database key, data keys. AWS KMS; HSM only via CloudHSM Classic | A default-encrypted cluster can be changed to unencrypted |
| **Synapse** | Yes | Dedicated SQL pool TDE: AES-256. Serverless SQL and Spark: Azure Storage AES-256 | TDE key protected by a built-in server certificate, or a Key Vault key. Workspace customer-managed key: RSA 2048 or 3072 | Double encryption must be chosen at workspace creation |
| **Databricks** (AWS) | Customer-managed keys, Enterprise tier | Not stated | AWS KMS keys for managed services (control-plane data) and workspace storage (S3, optionally EBS) | |

## Table 2: Network transport encryption

| Engine | TLS versions | TLS stack and controls | Off or optional by default | PQ key exchange status |
|---|---|---|---|---|
| **PostgreSQL** | Minimum defaults to TLS 1.2; 1.3 available | OpenSSL. `ssl_groups` (18+) defaults to `X25519:prime256v1` | GSSAPI encryption is an alternative | Docs silent. Hybrid group settable through `ssl_groups` on 18+. AWS lists RDS and Aurora PostgreSQL 18+ as opt-in |
| **TimescaleDB** | Tiger Cloud: TLS only, version not stated | Self-hosted inherits PostgreSQL | None on Tiger Cloud | Follows PostgreSQL |
| **SQL Server** | TLS 1.2; TLS 1.3 on 2022+ with TDS 8.0 | Windows TLS stack. 2025 extends TLS 1.3 to Agent, availability groups, replication, linked servers, log shipping | TLS 1.2 still needed for setup and satellite services | None found. Windows has hybrid groups in its TLS stack, but no Microsoft doc confirms SQL Server negotiates them |
| **MySQL** | TLS 1.2 and 1.3 only | OpenSSL. `tls_version`, `tls_ciphersuites`, per-channel settings | | **Documented (26.7 manual).** With OpenSSL 3.5+, PQ groups preferred by default with classical fallback. `force_pqc` off by default. ML-DSA handshake signatures are advertise-only |
| **MariaDB** | Default TLS 1.2 and 1.3 (since 10.6.16, 10.11.6, 11.0.4) | OpenSSL, wolfSSL, GnuTLS, or Schannel | Automatic TLS on by default from 11.4 | MariaDB docs read are silent. AWS lists RDS for MariaDB 12.3.3+ as opt-in |
| **Oracle** | 26ai: TLS 1.2 and 1.3, 1.3 default | `TLS_VERSION`, `TLS_CIPHER_SUITES`; default suite TLS_AES_256_GCM_SHA384 | | **Documented.** ML-KEM and ML-DSA on TLS 1.3. `TLS_KEY_EXCHANGE_GROUPS` defaults to `hybrid` |
| **SQLite** | Not applicable (in-process) | | | Not applicable |
| **DuckDB** | Quack runs over HTTP | Non-local URIs default to HTTPS with a self-signed certificate. Docs recommend a TLS-terminating reverse proxy. Token authentication | Local URIs use plain HTTP | Not documented; depends on the proxy and client TLS library |
| **MongoDB** | TLS 1.0 and 1.1 disabled where 1.2+ exists; 1.3 not mentioned on pages read | OpenSSL (Linux), Schannel (Windows), Secure Transport (macOS). 128-bit minimum ciphers | | None found |
| **Couchbase** | Minimum 1.2 by default, or 1.3. 1.0 and 1.1 gone since 7.6 | Per-service cipher lists | Node-to-node levels: `control`, `all`, `strict` | None found |
| **Cosmos DB** | Minimum TLS 1.2; TLS 1.3 enabled since March 31, 2025 | `minimalTlsVersion` accepts only `Tls12` | | None found |
| **DynamoDB** | TLS 1.2 required, 1.3 recommended | Forward-secret suites required | | **Live** on non-FIPS endpoints (clients must be updated). FIPS endpoints and DAX "coming soon" |
| **Redis** | Not stated; TLS since Redis 6 | OpenSSL, compile-time option. `tls-groups` from 8.12 sets key-exchange groups | Mutual TLS is on by default once TLS is enabled | Not documented. `tls-groups` is the control point |
| **Memcached** | Not stated; TLS since 1.5.13 | OpenSSL 1.1.1+, `--enable-tls` build. `ssl_ciphers` | Client certificate check off by default | None found |
| **ElastiCache** | Valkey and Redis OSS: minimum 1.2 from April 28, 2026. Memcached 1.6.12+: 1.2 and 1.3. Public endpoints: 1.3 only | No mutual TLS | Node-based: must be enabled; always on for serverless | Control plane only |
| **Cassandra** | JVM defaults | `client_encryption_options`, `server_encryption_options`. JKS, PKCS12, PEM. Hot reload | `internode_encryption` defaults to `none` | Follows the JDK |
| **ScyllaDB** | TLS 1.2 and 1.3 named | `priority_string` in GnuTLS syntax. PEM | Client encryption disabled by default | None found |
| **Neo4j** | TLS 1.2 and 1.3 by default | Java TLS, or OpenSSL-derived provider through netty-tcnative. Covers Bolt, HTTPS, cluster, backup. CBC suites dropped from 2025.01 | Client certificates optional for Bolt and HTTPS, required for cluster and backup | Follows the JDK or provider |
| **Neptune** | Minimum 1.2; 1.3 from engine 1.3.2.0 | HTTPS only on engine 1.0.4.0+. AES-GCM suites | | Not listed by AWS |
| **Elasticsearch** | TLS 1.2 and 1.3 enabled by default | JDK TLS. HTTP and transport layers, auto-configured | | Follows the JDK |
| **OpenSearch** | Built-in list 1.3, 1.2, 1.1 (bundled JDK disables 1.1). Amazon service node-to-node: TLS 1.2 | JDK TLS. PEM, JKS, PKCS12 | Transport TLS mandatory; REST TLS optional | Follows the JDK. Amazon service not listed by AWS |
| **ClickHouse** | Not stated; examples disable SSLv2 and SSLv3 | OpenSSL config. Ports 8443, 9440, 9010 (interserver), 9281 (Keeper) | | None found |
| **Druid** | Jetty and JVM defaults | `druid.server.https.*` include and exclude lists | **TLS port off and plaintext port on by default** | Follows the JDK |
| **InfluxDB** | InfluxDB 3: minimum `tls-1.2` (default) or `tls-1.3`. Cloud Dedicated: minimum 1.2 | `--tls-cert`, `--tls-key` | TLS must be enabled on OSS | None found |
| **Snowflake** | TLS 1.2 (strong suites) and 1.3 | Drivers support 1.2 to 1.3 | | None found |
| **BigQuery** | Not stated on page read | Google edge uses BoringSSL. Internal traffic uses ALTS, AES-128-GCM by default | | Internal ALTS handshake uses a combined elliptic-curve and quantum-safe exchange, ML-KEM among the algorithms. Client-to-edge not stated on page |
| **Redshift** | Not stated | ACM certificates. ECDHE supported. FIPS mode via `use_fips_ssl` | **`require_SSL` is false by default** | Not listed by AWS |
| **Synapse** | Minimum TLS 1.2; 1.3 not mentioned | TDS over TLS | | None found |
| **Databricks** | Not stated | Optional init script: AES-256 over TLS 1.3 between workers. Listed instance families encrypt automatically | **Worker-to-worker traffic unencrypted by default** | None found |

## What this means for PQC planning

1. **Turn on what already exists.** MySQL 26.x on OpenSSL 3.5+ (check `Tls_key_exchange_algorithm`), Oracle 26ai (hybrid is the default), PostgreSQL 18+ through `ssl_groups`, and DynamoDB by updating client libraries. These protect against recorded-traffic decryption now.
2. **Fix the plaintext defaults first.** Druid, Cassandra internode, Redshift, Databricks worker traffic, and Quack on local URIs send data unencrypted unless configured. No key-exchange upgrade matters until these are closed.
3. **Inventory the asymmetric key wraps.** SQL Server TDE certificates, Always Encrypted column master keys, and Azure customer-managed keys are RSA or other asymmetric keys. An attacker who holds a backup, its wrapped key, and the matching public key could unwrap it once a capable quantum computer exists. No post-quantum replacement is documented for these yet.
4. **Raise the AES-128 defaults.** ScyllaDB and ClickHouse encrypted disks default to 128-bit keys. Both support 256.
5. **Add volume encryption where the engine has none.** PostgreSQL, Redis, Neo4j, Druid, InfluxDB OSS, self-managed Elasticsearch and OpenSearch, and Cassandra SSTables.
6. **Track the JDK for the JVM engines.** Cassandra, Elasticsearch, OpenSearch, Druid, and Neo4j inherit key exchange from Java. JEP 527 makes X25519MLKEM768 the preferred default group in JDK 27 (2026-09) and OpenJDK 25.0.5 (2026-10). Move these engines to a supported JDK that has it.

## Verification gaps

- **TLS library not confirmed from vendor pages:** SQL Server (Schannel on Windows is general knowledge, not stated on the page read), ScyllaDB (page uses GnuTLS syntax and also references OpenSSL), InfluxDB.
- **Algorithm or key size not stated on the page read:** MySQL AES key size, Couchbase at-rest cipher, Neptune, Redshift, BigQuery (AES, size not given), Snowflake (AES, size not given), ElastiCache general at-rest cipher.
- **TLS versions not stated on the page read:** MongoDB TLS 1.3, Redis, Memcached (docs marked incomplete), ClickHouse minimum, Redshift, Databricks control plane, Tiger Cloud, BigQuery client edge.
- **InfluxDB OSS v2:** `tls-min-version` and `tls-strict-ciphers` exist, but their defaults were past the portion of the page retrieved.
- **Oracle 19c:** TLS 1.3 and PQ key exchange are on Oracle's cryptographic roadmap for a future release update. This was seen in a search result from oracle.com, not fetched.
- **Self-hosted TimescaleDB:** treated as inheriting PostgreSQL. The Tiger Data pages read cover only the cloud service.
- **Databricks:** the encryption overview page says the worker init script uses AES-128; the dedicated page says AES-256. The dedicated page is used here.
- **Java:** one third-party test reported Amazon Corretto 27 negotiating X25519MLKEM768, while the JEP page lists no release. Treat JVM support as unconfirmed.
- **"None found" for PQ status** means no statement on the pages read. A dedicated vendor search was run only for AWS, Oracle, Snowflake, and DuckDB.

## Observations about the `database` plugin (at time of writing)

Resolved in the same change that added this file: ElastiCache in-transit claim, Cassandra static-RSA cipher example, InfluxDB 3 native TLS, and a per-engine `references/encryption.md` for every engine skill. DuckDB 1.4 LTS status is corrected by the DuckDB 2.0 refresh (PR #39).

Still open:
- **Version coverage trails current vendor docs** for PostgreSQL (plugin 14 to 18; docs now 19), MySQL (8.0, 8.4, 9.x; manual now 26.x), MongoDB (6.0 to 8.0; docs now 9.0), ScyllaDB (2025.1, 2026.1; docs now 2026.4), and Redis (up to 8.0; docs reference 8.12).

## Sources

**Relational and embedded**
- PostgreSQL: https://www.postgresql.org/docs/current/encryption-options.html · https://www.postgresql.org/docs/current/interactive/runtime-config-connection.html
- TimescaleDB / Tiger Cloud: https://www.tigerdata.com/docs/deploy/tiger-cloud/tiger-cloud-aws/security/overview
- SQL Server: https://learn.microsoft.com/en-us/sql/relational-databases/security/encryption/transparent-data-encryption · https://learn.microsoft.com/en-us/sql/t-sql/statements/create-database-encryption-key-transact-sql · https://learn.microsoft.com/en-us/sql/relational-databases/security/encryption/always-encrypted-cryptography · https://learn.microsoft.com/en-us/sql/relational-databases/security/networking/tls-1-3
- MySQL: https://dev.mysql.com/doc/refman/en/innodb-data-encryption.html · https://dev.mysql.com/doc/refman/en/encrypted-connection-protocols-ciphers.html · https://dev.mysql.com/doc/refman/en/post-quantum-crytpography-ssl.html
- MariaDB: https://mariadb.com/docs/server/security/encryption/data-at-rest-encryption/data-at-rest-encryption-tde-fundamentals · https://mariadb.com/docs/server/security/encryption/data-in-transit-encryption/ssltls-system-variables · https://mariadb.com/docs/server/security/encryption
- Oracle: https://docs.oracle.com/en/database/oracle/oracle-database/23/asoag/introduction-to-transparent-data-encryption.html · https://docs.oracle.com/en/database/oracle/oracle-database/23/dbseg/configuring-transport-layer-security-encryption.html
- SQLite: https://sqlite.org/see/doc/release/www/readme.wiki · https://www.zetetic.net/sqlcipher/design/
- DuckDB: https://duckdb.org/docs/2.0/sql/statements/attach.html · https://duckdb.org/docs/2.0/quack/security.html

**Document, key-value, wide-column, graph**
- MongoDB: https://www.mongodb.com/docs/manual/core/security-encryption-at-rest/ · https://www.mongodb.com/docs/manual/core/security-transport-encryption/ · https://www.mongodb.com/docs/manual/tutorial/configure-ssl/
- Couchbase: https://docs.couchbase.com/server/current/learn/security/native-encryption-at-rest-overview.html · https://docs.couchbase.com/server/current/learn/security/on-the-wire-security.html
- Cosmos DB: https://learn.microsoft.com/en-us/azure/cosmos-db/database-encryption-at-rest · https://learn.microsoft.com/en-us/azure/cosmos-db/self-serve-minimum-tls-enforcement · https://learn.microsoft.com/en-us/azure/cosmos-db/how-to-setup-cmk
- DynamoDB: https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/EncryptionAtRest.html · https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/encryption.howitworks.html · https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/inter-network-traffic-privacy.html
- Redis: https://redis.io/docs/latest/operate/oss_and_stack/management/security/encryption/ · https://redis.io/docs/latest/operate/rs/security/encryption/
- Memcached: https://docs.memcached.org/features/tls/
- ElastiCache: https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/at-rest-encryption.html · https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/in-transit-encryption.html
- Cassandra: https://cassandra.apache.org/doc/latest/cassandra/managing/operating/security.html · https://cassandra.apache.org/doc/latest/cassandra/managing/configuration/cass_yaml_file.html
- ScyllaDB: https://docs.scylladb.com/manual/stable/operating-scylla/security/encryption-at-rest.html · https://docs.scylladb.com/manual/stable/operating-scylla/security/client-node-encryption.html
- Neo4j: https://neo4j.com/docs/operations-manual/current/security/ssl-framework/ · https://neo4j.com/docs/operations-manual/current/security/checklist/
- Neptune: https://docs.aws.amazon.com/neptune/latest/userguide/encrypt.html · https://docs.aws.amazon.com/neptune/latest/userguide/security-ssl.html

**Search, time-series, analytics**
- Elasticsearch: https://www.elastic.co/docs/deploy-manage/security · https://www.elastic.co/docs/deploy-manage/security/supported-ssltls-versions-by-jdk-version
- OpenSearch: https://docs.opensearch.org/latest/security/configuration/tls/ · https://docs.aws.amazon.com/opensearch-service/latest/developerguide/encryption-at-rest.html · https://docs.aws.amazon.com/opensearch-service/latest/developerguide/ntn.html
- ClickHouse: https://clickhouse.com/docs/operations/storing-data · https://clickhouse.com/docs/guides/sre/configuring-ssl · https://clickhouse.com/docs/cloud/security/cmek
- Druid: https://druid.apache.org/docs/latest/operations/tls-support · https://druid.apache.org/docs/latest/operations/security-overview
- InfluxDB: https://docs.influxdata.com/influxdb3/enterprise/reference/config-options/ · https://docs.influxdata.com/influxdb/v2/admin/security/enable-tls/ · https://docs.influxdata.com/influxdb3/cloud-dedicated/reference/internals/security/
- Snowflake: https://docs.snowflake.com/en/user-guide/security-encryption-manage · https://docs.snowflake.com/en/user-guide/security-encryption-end-to-end · https://docs.snowflake.com/en/release-notes/bcr-bundles/un-bundled/bcr-1727 · https://docs.snowflake.com/en/developer-guide/drivers
- BigQuery: https://docs.cloud.google.com/bigquery/docs/encryption-at-rest · https://docs.cloud.google.com/docs/security/encryption-in-transit
- Redshift: https://docs.aws.amazon.com/redshift/latest/mgmt/working-with-db-encryption.html · https://docs.aws.amazon.com/redshift/latest/mgmt/security-encryption-in-transit.html · https://docs.aws.amazon.com/redshift/latest/mgmt/connecting-ssl-support.html
- Synapse: https://learn.microsoft.com/en-us/azure/synapse-analytics/guidance/security-white-paper-data-protection · https://learn.microsoft.com/en-us/azure/synapse-analytics/security/workspaces-encryption
- Databricks: https://docs.databricks.com/aws/en/security/keys/ · https://docs.databricks.com/aws/en/security/keys/encrypt-otw

**Cross-cutting**
- AWS post-quantum readiness by service (updated 2026-11-24): https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java

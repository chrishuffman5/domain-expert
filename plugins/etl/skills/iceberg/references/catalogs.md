# Catalogs, Credential Vending and Hardening

## Trust model
> Source: https://iceberg.apache.org/security/ ; https://github.com/apache/iceberg/blob/main/SECURITY-THREAT-MODEL.md

- Iceberg is a library that trusts its catalog, including endpoints and properties the server supplies. It is not an authorization framework: the catalog, engine and storage enforce access.
- Never point an engine at an untrusted catalog. Whoever can write a table's metadata or its bucket can redirect readers.
- Restrict direct bucket reads. Otherwise catalog grants, row filters and column masks can be bypassed by reading Parquet files.

## Spark catalog properties
> Source: https://iceberg.apache.org/docs/latest/spark-configuration/

- `type` is `hive`, `hadoop`, `rest`, `glue`, `jdbc` or `nessie`. Use `catalog-impl` for anything else.
- `table-default.<key>` sets a property on new tables. `table-override.<key>` enforces it. Use the override form for house rules such as delete mode or metadata cleanup.
- `cache-enabled` is true with a 30000 ms expiry.
- With `SparkSessionCatalog`, Iceberg catalog functions are unavailable before Spark 4.2.0.

## REST protocol
> Source: https://iceberg.apache.org/docs/latest/rest-protocol/

- `GET /v1/config?warehouse=` returns `defaults` (the client's value wins), `overrides` (the **server's** value wins) and the supported endpoints. If a client setting seems ignored, look for an override.
- A commit is a list of requirements plus updates. The server validates and writes the metadata.
- `POST /v1/{prefix}/transactions/commit` is multi-table, optional, and used through the Java API. Engines commit per table.
- Server-side scan planning is optional. `scan-planning-mode` defaults to `client`.

### Credential vending and remote signing

The client asks with `X-Iceberg-Access-Delegation`. The server decides.

| | Vended credentials | Remote signing |
|---|---|---|
| What the engine gets | Short-lived credentials scoped to the table | No credentials; the server signs each request |
| Refresh | `.../tables/{table}/credentials`, `client.refresh-credentials-endpoint` | Not applicable |
| Property | sent in `storage-credentials` | `s3.remote-signing-enabled` |
| Polaris | Yes: S3 and compatible, ADLS, GCS | **Not implemented** |

PyIceberg requests `vended-credentials` by default (https://py.iceberg.apache.org/configuration/). Trino needs `iceberg.rest-catalog.vended-credentials-enabled`, and since 484 also the native file system (https://trino.io/docs/current/release/release-484.html).

## REST client authentication
> Source: https://iceberg.apache.org/docs/latest/rest-catalog/

`rest.auth.type` is `none` (**default**), `basic`, `oauth2`, `sigv4` or `google`.

- **oauth2:** `credential` (`id:secret`) or `token`, plus `scope` (default `catalog`). Set `oauth2-server-uri` explicitly when the catalog is not its own auth server; the default is `v1/oauth/tokens` on the catalog. Refresh and exchange are on by default.
- **sigv4:** `rest.signing-region`, `rest.signing-name` (default `execute-api`), and `client.assume-role.arn`, `client.assume-role.region`, `client.assume-role.external-id`.
- `rest.client.max-retries` is 5. Proxy settings support Basic authentication only.
- Keep secrets in the platform's secret store. Spark shows catalog config in its UI and event logs, so check `spark.redaction.regex`.
- 1.10.1 fixed credentials leaking when one process used several catalogs (https://iceberg.apache.org/releases/). Do not run older versions in multi-catalog sessions.

## AWS Glue
> Source: https://iceberg.apache.org/docs/latest/aws/ ; https://docs.aws.amazon.com/glue/latest/dg/connect-glu-iceberg-rest.html

- **Native:** `type=glue`, `warehouse` required, `glue.id` for cross-account. Leave `glue.skip-archive` on: turning it off with a streaming writer creates a Glue table version per commit. Locking is covered in `commits-deletes.md`.
- **REST endpoint:** `https://glue.<region>.amazonaws.com/iceberg`, with the account ID as warehouse and signing name `glue`. Vended S3 credentials are bounded by the IAM role and Lake Formation grants.
- REST endpoint limits: single-level namespaces; new tables are v2 unless the request asks for v1.
- AWS samples use `rest.sigv4-enabled=true`. Current Iceberg docs use `rest.auth.type=sigv4`. Prefer the second on current Iceberg releases.

## Hive, JDBC, Nessie
> Source: https://iceberg.apache.org/docs/latest/configuration/ ; https://iceberg.apache.org/docs/latest/jdbc/ ; https://iceberg.apache.org/docs/latest/nessie/

- **Hive:** `uri=thrift://...`. Commits rely on HMS locks.
- **JDBC:** any `jdbc.<prop>` passes through to the driver, such as `jdbc.useSSL=true` and `jdbc.verifyServerCertificate=true`. The database now holds every table pointer: back it up and encrypt it.
- **Nessie:** `uri=https://host:19120/api/v2`, `ref` (branch or tag), `warehouse`. Each Iceberg commit is a Nessie commit.
- **Nessie server authentication is disabled by default,** so every request is anonymous. Set `nessie.server.authentication.enabled=true` with `quarkus.oidc.auth-server-url` and `quarkus.oidc.client-id` (https://github.com/projectnessie/nessie/blob/main/site/in-dev/authentication.md).
- Nessie 0.110.2 (2026-12-18) needs Java 21 for server artifacts and changes how the GC `--cutoff` pattern matches. Re-check GC cutoffs before upgrading (https://github.com/projectnessie/nessie/blob/main/site/docs/releases.md).

## Apache Polaris
> Source: https://polaris.apache.org/in-dev/unreleased/configuration/configuring-polaris-for-production/ ; https://polaris.apache.org/in-dev/unreleased/vended-credentials/

These pages are the unreleased docs. Match them to your version.

Production checklist:
1. Configure token signing keys (`polaris.authentication.token-broker.*`). The default RSA pair is random per process, so tokens fail across replicas.
2. Require the realm header (`require-header=true`).
3. Use a durable metastore (JDBC on PostgreSQL) and bootstrap the realms.
4. Disable local `FILE` storage.
5. Grant privileges to catalog roles, those to principal roles, and those to principals (https://polaris.apache.org/in-dev/unreleased/managing-security/access-control/).

S3 uses three identities. Keep them separate (https://polaris.apache.org/in-dev/unreleased/configuration/configuring-polaris-for-production/configuring-aws-s3-cloud-storage-specific/):

| Identity | Needs |
|---|---|
| Polaris service | Only `sts:AssumeRole` |
| Catalog access role | S3 get, put, delete, list, abort, plus KMS |
| Vended credentials, per table load | A scoped subset |

Storage config: `roleArn`, `externalId`, `region`, `endpoint`, `stsEndpoint`, `pathStyleAccess`. For SSE-KMS, `encryptionKeys` can encrypt and decrypt, `decryptionKeys` only decrypt. A 400 on table load with delegation means vending is unavailable, for example with `stsUnavailable`.

### Polaris advisories: run 1.9.0 or later
> Source: https://polaris.apache.org/community/security-advisories/

| Fixed in | CVEs | Effect |
|---|---|---|
| 1.9.0 (2026-11-14) | CVE-2026-130019 (Important; 0.9.0 to before 1.9.0) | Location came from writer-controlled metadata, so vended credentials could reach **another table** (read, write, delete) |
| 1.9.0 | CVE-2026-129921, -129962, -129974, -130015, -130017 | Location validation, overlap and cleanup flaws |
| 1.8.0 (2026-09-28) | CVE-2026-97395 (Important) | Table writers could set FileIO properties such as `s3.endpoint` and redirect the server's requests |
| 1.4.1 | CVE-2026-42809, -42810, -42811, -42812 | Vending at staged create, S3 IAM wildcard and GCS CEL injection, `write.metadata.path` escape |

- **Upgrading is not enough for old tables.** Tables last committed before 1.3.0 stay unprotected against CVE-2026-130019 until their next commit. Make a commit on each one (https://polaris.apache.org/community/security-advisories/cve-2026-130019/).
- 1.9.0 breaking changes: pagination on by default, JDBC schema v6 migration, 403 for locations outside the namespace, and startup failure on bad OPA TLS config (https://polaris.apache.org/downloads/1.9.0/).
- 1.8.0: concurrent stale-sequence commits return a retryable 409. The JDBC backend no longer creates its schema at bootstrap (https://polaris.apache.org/downloads/1.8.0/).

## Sources
- https://iceberg.apache.org/security/
- https://github.com/apache/iceberg/blob/main/SECURITY-THREAT-MODEL.md
- https://iceberg.apache.org/docs/latest/spark-configuration/
- https://iceberg.apache.org/docs/latest/rest-protocol/
- https://iceberg.apache.org/docs/latest/rest-catalog/
- https://iceberg.apache.org/docs/latest/aws/
- https://iceberg.apache.org/docs/latest/configuration/
- https://iceberg.apache.org/docs/latest/jdbc/
- https://iceberg.apache.org/docs/latest/nessie/
- https://iceberg.apache.org/releases/
- https://py.iceberg.apache.org/configuration/
- https://docs.aws.amazon.com/glue/latest/dg/connect-glu-iceberg-rest.html
- https://github.com/projectnessie/nessie/blob/main/site/in-dev/authentication.md
- https://github.com/projectnessie/nessie/blob/main/site/docs/releases.md
- https://polaris.apache.org/in-dev/unreleased/vended-credentials/
- https://polaris.apache.org/in-dev/unreleased/configuration/configuring-polaris-for-production/
- https://polaris.apache.org/in-dev/unreleased/configuration/configuring-polaris-for-production/configuring-aws-s3-cloud-storage-specific/
- https://polaris.apache.org/in-dev/unreleased/managing-security/access-control/
- https://polaris.apache.org/community/security-advisories/
- https://polaris.apache.org/community/security-advisories/cve-2026-97395/
- https://polaris.apache.org/community/security-advisories/cve-2026-130019/
- https://polaris.apache.org/downloads/1.8.0/
- https://polaris.apache.org/downloads/1.9.0/
- https://trino.io/docs/current/release/release-484.html

Fetched: 2026-12-24

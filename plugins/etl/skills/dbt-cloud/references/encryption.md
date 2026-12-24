# dbt Cloud (dbt platform) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. dbt Labs' docs now call the product "dbt platform". Documentation baseline, not a runtime audit: confirm with dbt Labs for your tenancy.

## Storage encryption

- **Vendor statement**: "All data at rest on dbt servers is protected using AES-256 encryption." Backend is PostgreSQL, S3-compatible object storage for logs and artifacts, and Kubernetes persistent volumes.
- **Warehouse data**: query results "never persist and will only exist in memory on the instance for the duration of the session". Logs and run artifacts (which can contain compiled SQL and sample rows) are stored; retention not stated.
- **Git repo contents** are synced to dbt servers for Studio IDE sessions; deletion after disabling sync needs a support request.
- **Environment variables**: all encrypted at rest. `DBT_ENV_SECRET_`-prefixed variables get extra controls: encrypted with a deployment encryption key (e.g. AWS KMS on AWS), decrypted only in flows that need them (job runs), scrubbed from logs and error messages, not exposed in UI or artifacts.
- **Customer-managed keys (BYOK)**: not mentioned on the pages read.
- Tenancy: multi-tenant or single-tenant (AWS, Azure, GCP).

## Transport encryption

- UI, APIs and IDE: HTTPS only (HTTP redirects to HTTPS); docs state **TLS 1.2**. The trust page claims an "A+ rating" and "strongest encryption protocols" without naming versions.
- Git sync over HTTPS with TLS 1.2 (not SSH).
- dbt platform to warehouse: the adapter's TLS to your data platform; **private connections** keep supported platforms off the public internet (plan-dependent). Snowflake/BigQuery OAuth is Enterprise-tier.

## Post-quantum status

- No dbt Labs PQC statement on the architecture or trust pages (2026-12-05). TLS on dbt-operated endpoints is under dbt Labs' control; you cannot configure it.
- The warehouse leg carries query results; its PQ posture is set by dbt's adapter runtime and the warehouse endpoint (see the warehouse's database-plugin skill).
- Stored data is AES-256 (symmetric, not Shor-exposed); KMS key types for secret env vars are not stated.

## Actions

1. Store every credential and token as a `DBT_ENV_SECRET_` variable; never in Git or plain env vars.
2. Use private connections to the warehouse where your plan allows; otherwise enforce TLS and IP allowlists on the warehouse.
3. Treat logs/artifacts as sensitive: avoid models that print data in logs; restrict access by RBAC.
4. In vendor reviews, ask dbt Labs for TLS 1.3, BYOK and PQC roadmap commitments and record the answers.

## Verification gaps

- TLS 1.3, BYOK/CMK, log and artifact retention, and how warehouse connection credentials (outside env vars) are encrypted: not stated in the pages read as of 2026-12-05.

## Sources

- https://docs.getdbt.com/docs/cloud/about-cloud/architecture (fetched 2026-12-05)
- https://docs.getdbt.com/docs/build/environment-variables (fetched 2026-12-05)
- https://www.getdbt.com/security (fetched 2026-12-05)

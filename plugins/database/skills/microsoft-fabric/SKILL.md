---
name: microsoft-fabric
description: "Microsoft Fabric as a data platform: workload choice, OneLake and shortcuts, mirroring, Fabric Data Warehouse T-SQL limits, snapshot isolation, statistics, capacity smoothing and throttling, OneLake security, CMK, Git/deployment pipelines, and the `fab` CLI. WHEN: \"Microsoft Fabric\", \"OneLake\", \"Fabric Warehouse\", \"SQL analytics endpoint\", \"SQL database in Fabric\", \"Eventhouse\", \"Fabric mirroring\", \"CapacityLimitExceeded\", \"error 24556\", \"error 24801\", \"F64\", \"Capacity Metrics app\", \"fab deploy\", \"migrate Synapse to Fabric\". Do NOT use for running existing Synapse pools (synapse), Databricks (databricks), box SQL Server (sql-server), Azure Cosmos DB (cosmosdb), DAX, semantic models or reports (analytics:power-bi), Azure Data Factory (etl:adf), Synapse Pipelines (etl:synapse-pipelines), or general Spark code (etl:spark)."
license: MIT
---

# Microsoft Fabric

Fabric is SaaS and changes continuously. Facts here are as of 2026-12-24; re-check anything marked preview. This skill owns engine behaviour, OneLake, capacity, security and automation. It assumes SQL Server fluency and covers where Fabric differs.

## Routing

| Request | Load |
|---|---|
| T-SQL support, data types, isolation, statistics, clustering, tuning, restore | `references/warehouse.md` |
| Shortcuts, URIs, mirroring limits, Iceberg interop, soft delete, DR | `references/onelake-mirroring.md` |
| Spark runtimes, lakehouse maintenance, SQL database, Eventhouse, Data Factory limits, Synapse/ADF migration | `references/engines-migration.md` |
| Roles, OneLake security, endpoint identity modes, private links, outbound protection, audit | `references/security.md` |
| `fab` auth and commands, REST throttling, Git integration, deployment pipelines | `references/cli-cicd.md` |
| At-rest encryption, CMK, TLS, post-quantum status | `references/encryption.md` |
| Scan existing DDL/T-SQL for Warehouse blockers | `scripts/lint_fabric_tsql.py` |
| Capacity, throttling, Spark queueing | This file, "Capacity behaviour" |

Establish four things before advising: the item type, the capacity SKU, who owns the item (delegated access runs as the owner), and whether the SQL analytics endpoint is in delegated or user identity mode.

## Choose the engine

| Need | Item | Decisive constraint |
|---|---|---|
| T-SQL writes, multi-table transactions, OLAP | Data Warehouse | Snapshot only; table-level write conflicts; keys not enforced |
| Spark engineering, ML, files and semi-structured data | Lakehouse | Its SQL analytics endpoint has no table DDL or DML |
| OLTP, enforced foreign keys, high concurrency | SQL database in Fabric | Azure SQL Database engine with features removed; auto-mirrored to OneLake |
| Streaming, time series, high-granularity interactive queries | Eventhouse (KQL) | OneLake copy is opt-in and freezes some schema and data operations |
| NoSQL | Cosmos DB in Fabric | |
| Vectors | SQL database or Cosmos DB | Warehouse has no vector type or vector search |

- Never put an OLTP or trickle-write workload on the Warehouse. Each single-row write creates a Parquet file, and two writers to one table conflict.
- Between Warehouse and Lakehouse, decide on T-SQL DML and multi-table transactions first, then team skills (T-SQL or PySpark). Both store open-format tables in OneLake, so read interoperability is not the differentiator.
- Use a SQL database for enforced constraints, then query its OneLake copy for analytics.

## Warehouse: what breaks SQL Server habits

### Surface limits

- Table DDL and DML work only in the Warehouse. The SQL analytics endpoint accepts views, functions, procedures and permissions.
- Not supported: triggers, synonyms, materialized views, recursive queries, `SET ROWCOUNT`, `FOR XML`, `PREDICT`, `CREATE USER`, vector search, and multi-column manual statistics. `FOR JSON` works only as the last operator.
- **An unsupported statement that appears to succeed is still unsupported.** The vendor warns about exactly this, so a clean deployment is not proof of compatibility.
- Supported: `MERGE`, session `#temp` tables, CTEs, `QUALIFY`, `GROUP BY ALL`, `ORDER BY ALL`, `IDENTITY`, `TRUNCATE`, and `sp_rename` for columns.
- `ALTER TABLE` is a subset: add a nullable column, drop a column, add or drop unenforced constraints. `ALTER COLUMN` is preview.
- These types cannot be persisted:

| Source type | Use |
|---|---|
| `nvarchar`, `nchar` | `varchar` (UTF-8); recheck lengths, because `n` counts bytes |
| `datetime`, `smalldatetime`, `datetime2(7)` | `datetime2(6)` |
| `money` / `smallmoney` | `decimal(19,4)` / `decimal(10,4)` |
| `tinyint` | `smallint` |
| `json` | `varchar` |
| `datetimeoffset`, `xml`, `geography`, `geometry`, CLR types, `vector` | Not persistable; choose a replacement per column |

### Keys are metadata

`PRIMARY KEY` and `UNIQUE` must be `NONCLUSTERED NOT ENFORCED`, and `FOREIGN KEY` must be `NOT ENFORCED`. Add them with `ALTER TABLE`, never inline. Default constraints are not supported.

```sql
CREATE TABLE dbo.FactSales
(
    SaleId     bigint         NOT NULL,
    CustomerId int            NOT NULL,
    SoldAt     datetime2(6)   NOT NULL,
    Amount     decimal(19,4)  NOT NULL
)
WITH (CLUSTER BY (SoldAt, CustomerId));

ALTER TABLE dbo.FactSales
    ADD CONSTRAINT PK_FactSales PRIMARY KEY NONCLUSTERED (SaleId) NOT ENFORCED;

-- Nothing prevents duplicates. Test for them after every load.
SELECT SaleId, COUNT_BIG(*) AS n
FROM dbo.FactSales
GROUP BY SaleId
HAVING COUNT_BIG(*) > 1;
```

### Isolation and conflicts

- Snapshot is the only isolation level. `SET TRANSACTION ISOLATION LEVEL` is ignored, so ported code that relied on `SERIALIZABLE` or a locking read loses that protection silently.
- Conflict detection is per **table**. Two transactions that update different rows of one table conflict, and the first to commit wins. The loser gets **24556** or **24706**, "Snapshot isolation transaction aborted due to update conflict".
- Plain `INSERT` adds files and rarely conflicts. `MERGE` can conflict even when it only appends.
- Consequence: two concurrent `INSERT ... WHERE NOT EXISTS` loads can both commit the same key. Snapshot hides each from the other, inserts do not conflict, and the key is not enforced. Serialize writers per table in the orchestrator.
- Retry the **whole transaction** with exponential backoff. Re-running only the failed statement loses the original snapshot's work.
- DDL is allowed inside a transaction but holds `Sch-M` until it ends. It blocks readers, including anyone selecting from `sys.tables` or `sys.objects`. Keep DDL transactions short.
- Transactions can span warehouses in one workspace. Distributed, named and marked transactions and savepoints are not supported.
- The service closes connections idle for 15 minutes and rolls back any open transaction. This limit is fixed.

```python
import random, time

CONFLICTS = ("24556", "24706")

def run_with_retry(connect, work, attempts=6):
    """connect() returns a DB-API connection with autocommit off; work(cur) does the full unit."""
    for n in range(attempts):
        conn = connect()
        try:
            work(conn.cursor())
            conn.commit()
            return
        except Exception as exc:
            try:
                conn.rollback()
            except Exception:
                pass  # connection already closed; preserve the original error
            if n == attempts - 1 or not any(c in str(exc) for c in CONFLICTS):
                raise
            time.sleep(min(60, 2 ** n) + random.random())
        finally:
            conn.close()
```

### Statistics

- Automatic statistics are created **synchronously at query time** (`_WA_Sys_*`), so the first query on a new predicate column pays for them. The engine also keeps `ACE-AverageColumnLength_*` and `ACE-Cardinality` objects.
- The refresh threshold matches SQL Server 2016. Incremental and proactive refresh exist and are configurable through `ALTER DATABASE`.
- Manual statistics are single-column histograms only. Create them with `FULLSCAN` on join and filter columns after a large load, so users do not pay the first-query cost.
- After you roll back a large `INSERT` that the same transaction had queried, run `UPDATE STATISTICS`. Automatic statistics can reflect the uncommitted rows.

```sql
CREATE STATISTICS st_CustomerId ON dbo.FactSales (CustomerId) WITH FULLSCAN;
UPDATE STATISTICS dbo.FactSales (st_CustomerId) WITH FULLSCAN;
DBCC SHOW_STATISTICS ("dbo.FactSales", "st_CustomerId") WITH HISTOGRAM;

SELECT s.name, s.auto_created, STATS_DATE(s.object_id, s.stats_id) AS updated_at
FROM sys.stats AS s
WHERE s.object_id = OBJECT_ID('dbo.FactSales');
```

### Tuning order

1. Rule out a cold cache. A nonzero `data_scanned_remote_storage_mb` in `queryinsights.exec_requests_history` means a remote read. Never benchmark the first run.
2. Rule out result set caching, which is on by default. Check `result_cache_hit` before you credit a rewrite.
3. Check statistics age, then join type mismatches and oversized `varchar`.
4. Consider `CLUSTER BY`: 1 to 4 mid- or high-cardinality columns used in `WHERE`. Column order does not matter, and equality joins do not benefit.
5. For a "non-scalable operation" warning, test `OPTION (FORCE DISTRIBUTED PLAN)`.
6. Check pool contention. `SELECT` and non-`SELECT` work each get 50% of resources by default; custom SQL pools change the split.

- Load with `COPY INTO`, `CTAS` or `INSERT ... SELECT`, using many files of 100 MB to 1 GB each.
- For large temp tables use `CREATE TABLE #t (...) WITH (DISTRIBUTION = ROUND_ROBIN)`. The default `#temp` table is non-distributed.
- **Never disable Warehouse V-Order casually.** The change covers the whole warehouse and cannot be reversed. Reserve it for a dedicated write-heavy staging warehouse.

## SQL analytics endpoint

- Metadata sync is a background process with **one instance per workspace**. A row that Spark committed can be missing in T-SQL because sync is behind. Split many lakehouses across workspaces, and compact small files, before blaming the engine.
- The Warehouse compacts its tables automatically. **Lakehouse tables are not compacted for you.** Schedule `OPTIMIZE`, and use `sys.sp_get_table_health_metrics` to find tables that need it.
- Spark strings without a length become `varchar(8000)` on a lakehouse endpoint and `varchar(max)` on a mirrored item. Collation is `Latin1_General_100_BIN2_UTF8`, so comparisons are binary and case-sensitive.
- A Delta column with an unsupported type does not appear at all. Check for missing columns after schema changes.

## Capacity behaviour

An F SKU number is its capacity units (CUs): F64 has 64 CUs and equals P1. A trial is F64-equivalent for 60 days. Usage is evaluated in 30-second timepoints.

### Smoothing and throttling

Interactive operations are smoothed over 5 to 64 minutes and background operations over 24 hours. Throttling depends on how much **future** capacity is already spent:

| Future capacity consumed | Effect on new requests |
|---|---|
| 10 minutes or less | None (overage protection) |
| 10 to 60 minutes | Interactive requests delayed 20 seconds |
| 60 minutes to 24 hours | Interactive requests rejected |
| More than 24 hours | All requests rejected, including background |

- Operations already running finish. Rejection applies only to new ones.
- Warehouse operations are mostly classed as **background**. A runaway query therefore costs you for 24 hours, and slow accumulation can end in full rejection. Watch the 24-hour background percentage, not only current utilization.
- To size a background job, divide its CU-hours by 24. A 96 CU-hour job adds 4 CUs to every timepoint for a day: 200% of an F2, 6.25% of an F64.
- During background rejection you **cannot query DMVs**. SQL clients get error **24801**. Diagnose in the Capacity Metrics app.
- Real-Time Intelligence skips the 20-second delay stage.
- Spark with on-demand (autoscale) billing gets no bursting or smoothing.

### Recovery options

| Action | Trade-off |
|---|---|
| Wait | Carryforward burns down only with idle capacity |
| Scale the SKU up | Crossing the F256/F512 boundary can cancel running jobs; use a maintenance window |
| Pause and resume | Ends throttling at once, but bills the accumulated smoothed usage and takes content offline |
| Capacity overage billing | Charged at 3x rate |

Pause applies to F SKUs only. Resuming does **not** restart mirroring: open each mirrored database and select Resume replication.

### Bursting

- Warehouse maximum burst scale factor: F2 32x, F4 16x, F8 to F2048 12x, F4096 6x, F8192 3x. Query and ingestion burst separately, per workspace.
- Scale factor = CU-seconds / duration / baseline CU.
- `This query was rejected due to current capacity constraints.` points to the burst limit, so reduce the query or scale up.
- Bursting makes a query faster, not cheaper. The CU-seconds are still smoothed into the next 24 hours.

### Spark

- 1 CU = 2 Spark VCores, with a 3x burst (F2 is the exception: 4 base, 20 maximum). F64 has 128 base and 384 maximum.
- HTTP 430 `[TooManyRequestsForCapacity]` means Spark concurrency is full. Cancel jobs or use a larger SKU.
- Pipeline, scheduler and job-definition runs queue first-in first-out and expire after 24 hours. Queue limits: F2 4, F8 8, F64 64, F512 512. A throttled capacity rejects instead of queueing.

### Surge protection and monitoring

- Capacity-level surge protection rejects new **background** work above a 24-hour threshold (`RejectedSurgeProtection`). It does not guarantee interactive performance.
- Workspace-level surge protection blocks all new operations in one workspace above a rolling 24-hour CU percentage. "Mission critical" exempts a workspace from this rule, not from capacity throttling.
- In the Metrics app, read the three throttling tabs as 10-minute, 60-minute and 24-hour percentages. Data lags by 10 to 15 minutes; Compute keeps 14 days and Storage 30.
- The Throttling column shows 0 when throttling is disabled, even if the capacity is overloaded.

## OneLake and mirroring rules

- There is one OneLake per tenant. Use the regional endpoint `https://<region>-onelake.dfs.fabric.microsoft.com` when residency matters, because the global endpoint can move data out of region during resolution.
- **Deleting a file through a shortcut deletes it at the target.** Deleting the shortcut itself does not.
- Give Delta shortcuts under `Tables/` names without spaces, or they are not recognized as tables.
- Mirroring is not a security boundary. Row-level security, column and object permissions and masking on an Azure SQL source are **not** carried to OneLake. Rebuild them before granting access.
- Mirroring needs a running capacity. Replication compute is free, storage is free up to 1 TB per CU, and queries are billed.
- On an Azure SQL source, a DDL change reseeds the table and LOBs over 1 MB are truncated to 1 MB.
- Spark V-Order is **off** by default in new workspaces; Warehouse V-Order is on.

## Security defaults that surprise people

- **OneLake security roles do not restrict Admin, Member or Contributor.** Give consumers Viewer or item-level Read.
- `DefaultReader` grants access to everyone with `ReadAll`. Edit or delete it before relying on other roles.
- New SQL analytics endpoints start in **delegated identity mode**: they read OneLake as the item owner and ignore OneLake security. Only SQL permissions apply until an Admin or Member switches to user identity mode.
- Switching modes cancels queries, briefly takes down every SQL endpoint in the workspace, and **removes inline metadata objects** (TVFs and scalar functions). Script them first.
- Warehouse RLS, CLS and masking apply only at the TDS endpoint. A principal with direct OneLake access bypasses them, so do not grant `ReadAll` to restricted users.
- Authentication is Entra ID only. In the Warehouse, `GRANT` creates the user; `CREATE USER` is not supported.
- Warehouse SQL audit is off by default, and deleting the warehouse deletes its audit logs. Copy them elsewhere for retention.

## Automation rules

- Authenticate `fab` with managed identity, a federated token or `--azure-cli`. If you must use a client secret, supply `FAB_SPN_CLIENT_SECRET` from the CI secret store, not `-p` on the command line.
- Leave `encryption_fallback_enabled` at `false`; `true` permits plaintext tokens on disk.
- **`fab deploy` publishes and unpublishes by default.** Items missing from source are deleted from the target. Set `unpublish.skip` until you have verified scope.
- Deployment pipelines move metadata, not data. Unpaired items with the same name are duplicated, not overwritten.
- "Update from Git" overwrites workspace content with the whole branch. Commit workspace changes first.
- From 2027-02-28, users without read-write access to workspace items cannot use Git integration. Audit CI identities before then.
- On REST 429, honour `Retry-After`. `RequestBlocked` is an API rate limit; `CapacityLimitExceeded` is a capacity problem that retries make worse.

```bash
fab auth login --identity
fab ls "Sales.Workspace" -l
fab exists "Sales.Workspace/Curated.Lakehouse"
fab api workspaces
```

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| 24556 or 24706 on updates to different rows | Table-level conflict detection | Serialize writers per table; retry the full transaction |
| Duplicate primary keys | Constraints are not enforced | Deduplicate in staging; run a duplicate check after load |
| `SELECT` on `sys.tables` hangs | Open transaction holds `Sch-M` after DDL | Find it in `sys.dm_tran_locks`; a workspace Admin can `KILL` it |
| Spark rows missing in T-SQL | Endpoint metadata sync lag | Compact, reduce partitions, split workspaces |
| 24801, and DMVs fail too | Background rejection | Use the Metrics app; wait, scale up, or pause and resume |
| Query fast on second run only | Cold cache or result cache | Compare `data_scanned_remote_storage_mb` and `result_cache_hit` |
| Session drops and work is lost | 15-minute idle limit | Commit before slow client work; reconnect |
| Client cannot connect although HTTPS works | TDS uses TCP 1433 | Open 1433 and treat it as MSSQL traffic |
| SQL database connects to gateway, then fails | Only the Default connection policy is available | Also allow 11000-11999 to Azure SQL IPs |
| tempdb out of space | Poor estimates or wide sorts and groupings | Update statistics; narrow `GROUP BY`/`ORDER BY`; lower concurrency |
| Mirroring stale after a pause | Replication stays paused after resume | Select Resume replication |
| Restricted user sees every row | Delegated mode, workspace role, or `DefaultReader` | Check all three, in that order |
| Workspace unreachable after blocking public access | No private endpoint exists | Revert with the communication policy API; create the endpoint first |
| Longer retention does not restore old versions | They were already removed | Raise retention before you need it (default 30 days, maximum 120) |
| No recent restore point | None are taken while paused or before a drop | Create a user-defined restore point first |

## Official Vendor Sources
Cite and fetch only these domains for Microsoft Fabric; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `www.microsoft.com`, `news.microsoft.com`, `msrc.microsoft.com`, `github.com/microsoft/fabric-cli`, `github.com/MicrosoftDocs/fabric-docs`
- Key pages: https://learn.microsoft.com/en-us/fabric/data-warehouse/tsql-surface-area, https://learn.microsoft.com/en-us/fabric/enterprise/throttling, https://learn.microsoft.com/en-us/fabric/security/workspace-customer-managed-keys, https://learn.microsoft.com/en-us/fabric/security/security-fundamentals

## Post-Quantum Cryptography (PQC)

As of 2026-12-24, no post-quantum statement was found in the Fabric documentation reviewed, for OneLake, TDS or REST. Do not tell users that Fabric negotiates hybrid ML-KEM.

- Microsoft's stated target is hybrid PQC for critical products and services by the end of 2027. No Fabric date is given.
- Enabling hybrid groups on a Windows client does not prove that Fabric negotiates them.
- Workspace customer-managed keys are RSA only, so there is no documented post-quantum key-wrapping option.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/warehouse.md` -- Full T-SQL and type limits, transactions, statistics, clustering, caching, monitoring views, recovery. Read before porting code or tuning.
- `references/onelake-mirroring.md` -- URIs, shortcut limits and identity, mirroring source limits, Delta/Iceberg conversion, soft delete, DR. Read for data-in or interop design.
- `references/engines-migration.md` -- Spark runtimes, lakehouse maintenance, SQL database, Eventhouse, Data Factory limits, Synapse and ADF migration. Read for non-Warehouse engines or a migration.
- `references/security.md` -- Roles, OneLake security limits, identity modes, network controls, audit. Read before granting access or isolating a workspace.
- `references/cli-cicd.md` -- `fab`, REST limits, Git integration, deployment pipelines. Read before automating.
- `references/encryption.md` -- At-rest encryption, CMK setup and gaps, TLS, PQC. Read for compliance questions.

## Scripts

- `scripts/lint_fabric_tsql.py` -- Reads `.sql` files and reports constructs that the Warehouse does not support (types, inline or enforced keys, isolation hints, savepoints and more). It connects to nothing. Run it on a DDL export before a Synapse or SQL Server migration: `python3 scripts/lint_fabric_tsql.py ./ddl`. It is a heuristic; a clean result does not prove compatibility.

## Sources

- https://learn.microsoft.com/en-us/fabric/fundamentals/decision-guide-data-store
- https://learn.microsoft.com/en-us/fabric/data-warehouse/tsql-surface-area
- https://learn.microsoft.com/en-us/fabric/data-warehouse/data-types
- https://learn.microsoft.com/en-us/fabric/data-warehouse/table-constraints
- https://learn.microsoft.com/en-us/fabric/data-warehouse/temp-tables
- https://learn.microsoft.com/en-us/fabric/data-warehouse/transactions
- https://learn.microsoft.com/en-us/fabric/data-warehouse/statistics
- https://learn.microsoft.com/en-us/fabric/data-warehouse/guidelines-warehouse-performance
- https://learn.microsoft.com/en-us/fabric/data-warehouse/data-clustering
- https://learn.microsoft.com/en-us/fabric/data-warehouse/v-order
- https://learn.microsoft.com/en-us/fabric/data-warehouse/result-set-caching
- https://learn.microsoft.com/en-us/fabric/data-warehouse/connectivity
- https://learn.microsoft.com/en-us/fabric/data-warehouse/workload-management
- https://learn.microsoft.com/en-us/fabric/data-warehouse/monitor-using-dmv
- https://learn.microsoft.com/en-us/fabric/data-warehouse/troubleshoot-fabric-data-warehouse
- https://learn.microsoft.com/en-us/fabric/data-warehouse/data-retention
- https://learn.microsoft.com/en-us/fabric/data-warehouse/restore-in-place
- https://learn.microsoft.com/en-us/fabric/data-warehouse/migration-synapse-dedicated-sql-pool-planning
- https://learn.microsoft.com/en-us/fabric/data-warehouse/compute-capacity-smoothing-throttling
- https://learn.microsoft.com/en-us/fabric/data-warehouse/burstable-capacity
- https://learn.microsoft.com/en-us/fabric/data-warehouse/security
- https://learn.microsoft.com/en-us/fabric/data-warehouse/sql-granular-permissions
- https://learn.microsoft.com/en-us/fabric/data-warehouse/sql-audit-logs
- https://learn.microsoft.com/en-us/fabric/data-engineering/sql-analytics-endpoint-performance
- https://learn.microsoft.com/en-us/fabric/data-engineering/delta-optimization-and-v-order
- https://learn.microsoft.com/en-us/fabric/data-engineering/spark-job-concurrency-and-queueing
- https://learn.microsoft.com/en-us/fabric/database/sql/limitations
- https://learn.microsoft.com/en-us/fabric/enterprise/licenses
- https://learn.microsoft.com/en-us/fabric/enterprise/throttling
- https://learn.microsoft.com/en-us/fabric/enterprise/scale-capacity
- https://learn.microsoft.com/en-us/fabric/enterprise/pause-resume
- https://learn.microsoft.com/en-us/fabric/enterprise/surge-protection
- https://learn.microsoft.com/en-us/fabric/enterprise/metrics-app
- https://learn.microsoft.com/en-us/fabric/enterprise/metrics-app-compute-page
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-access-api
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-shortcuts
- https://learn.microsoft.com/en-us/fabric/onelake/security/get-started-security
- https://learn.microsoft.com/en-us/fabric/onelake/security/sql-analytics-endpoint-onelake-security
- https://learn.microsoft.com/en-us/fabric/mirroring/overview
- https://learn.microsoft.com/en-us/fabric/mirroring/troubleshooting
- https://learn.microsoft.com/en-us/fabric/mirroring/azure-sql-database-limitations
- https://learn.microsoft.com/en-us/fabric/security/security-workspace-level-private-links-overview
- https://learn.microsoft.com/en-us/fabric/security/workspace-customer-managed-keys
- https://learn.microsoft.com/en-us/fabric/cicd/git-integration/git-integration-process
- https://learn.microsoft.com/en-us/fabric/cicd/deployment-pipelines/intro-to-deployment-pipelines
- https://learn.microsoft.com/en-us/fabric/cicd/deployment-pipelines/understand-the-deployment-process
- https://learn.microsoft.com/en-us/rest/api/fabric/articles/throttling
- https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/env_vars.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/settings.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/commands/fs/deploy.md
- https://news.microsoft.com/microsoft-responds/2026/12/18/microsoft-responds-to-ai-advances-with-an-accelerated-post-quantum-cryptography-timeline/

Fetched: 2026-12-24

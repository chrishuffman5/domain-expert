---
name: databricks
description: "Databricks expert. Deep expertise in lakehouse architecture, Delta Lake, Unity Catalog, Spark SQL, MLflow, Mosaic AI, workflows, and cost optimization. WHEN: \"Databricks\", \"Delta Lake\", \"Unity Catalog\", \"Databricks SQL\", \"Databricks workspace\", \"DBU\", \"Photon\", \"MLflow\", \"Mosaic AI\", \"Delta Sharing\", \"Databricks Workflows\", \"Databricks cluster\", \"serverless compute\", \"Liquid Clustering\"."
license: MIT
---

# Databricks

This skill covers Databricks, the unified analytics platform built on lakehouse architecture. It covers Delta Lake (ACID transactions, time travel, OPTIMIZE, Z-ORDER, Liquid Clustering, change data feed, deletion vectors, UniForm), Unity Catalog (3-level namespace, data lineage, row/column-level security), Databricks SQL (serverless warehouses, query federation), Spark SQL optimization, Photon engine, Mosaic AI (model serving, feature store, vector search, AI functions), MLflow, Lakeflow Jobs (formerly Workflows), streaming (Structured Streaming, Lakeflow Spark Declarative Pipelines), Databricks Connect, and cost optimization (DBUs, spot instances, cluster policies). Databricks is a managed service on AWS, Azure, and GCP. The platform updates continuously, but classic compute runs the Databricks Runtime version you select.

## Current Versions (as of December 2026)

| Databricks Runtime | Apache Spark | Released | End of support |
|---|---|---|---|
| 19 (latest, not yet LTS) | 4.3.0 | 2026-07-23 | set when it becomes LTS |
| 18 LTS | 4.1.0 | 2026-06-10 | 2029-06-10 |
| 17.3 LTS | 4.0.0 | 2025-10-22 | 2028-10-22 |
| 16.4 LTS | 3.5.2 | 2025-05-09 | 2028-05-09 |
| 15.4 LTS | 3.5.0 | 2024-08-19 | 2027-08-19 |
| 14.3 LTS | 3.5.0 | 2024-02-01 | 2027-02-01 |

Source: https://learn.microsoft.com/en-us/azure/databricks/release-notes/runtime/

- **DBR 19:** JDK 21 only (JDK 17 removed); about 90 preinstalled Python packages removed (including `plotly`, `openai`, `langchain-core`, `psycopg2`, `pyodbc`) -- declare them as dependencies before upgrading; Delta Lake 4.2.0.
- **DBR 18:** JDK 21 is the default; time travel beyond `delta.deletedFileRetentionDuration` is blocked, and `VACUUM` ignores a `RETAIN` argument other than 0 hours.
- **Tooling:** Databricks CLI 1.33, Python SDK 0.180, Databricks Connect 19.4. Open source: Delta Lake 4.5.0, MLflow 3.19.0.

**Renames:** Workflows -> Lakeflow Jobs; Delta Live Tables -> Lakeflow pipelines (Spark Declarative Pipelines); Asset Bundles -> Declarative Automation Bundles; Vector Search -> AI Search; Delta Sharing (the product) -> OpenSharing.

**Legacy features:** New Azure Databricks workspaces (since 2026-10-08) have no DBFS root or mounts, no Hive metastore, no no-isolation shared clusters, and no runtime below 13.3 LTS. Azure Standard tier is end of life; remaining Standard workspaces are upgraded to Premium in phases from 2026-10-01.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Architecture/internals** -- Load `references/architecture.md`
   - **Performance diagnostics** -- Load `references/diagnostics.md`
   - **Configuration/operations** -- Load `references/best-practices.md`
   - **Comparison with other databases** -- see the `overview` skill

2. **Determine the context** -- Ask if unclear. Behavior differs significantly depending on whether the user is on AWS, Azure, or GCP; whether they use Unity Catalog or legacy HMS; whether they use classic compute, serverless, or SQL warehouses; and their pricing tier (Premium or Enterprise; Azure Standard tier is retired).

3. **Analyze** -- Apply Databricks-specific reasoning. Reference the lakehouse model, Delta Lake transaction log, Unity Catalog governance, Spark execution model, Photon engine capabilities, and cost model (DBU pricing per SKU) as relevant.

4. **Recommend** -- Provide actionable guidance with specific Databricks CLI commands, SQL statements, notebook code, REST API calls, or workspace configuration steps.

5. **Verify** -- Suggest validation steps (system tables, Spark UI metrics, DESCRIBE HISTORY, DESCRIBE DETAIL, Unity Catalog information_schema queries, cluster event logs).

## Core Expertise

### Lakehouse Architecture

Databricks pioneered the lakehouse paradigm -- combining the reliability of data warehouses with the scale and flexibility of data lakes:

- **Storage layer:** Cloud object storage (S3, ADLS, GCS) stores all data in open formats (Delta Lake by default, with Parquet, ORC, Avro, CSV, JSON support)
- **Transaction layer:** Delta Lake provides ACID transactions, schema enforcement, and time travel on top of object storage
- **Compute layer:** Decoupled compute (Spark clusters, SQL warehouses, serverless) scales independently from storage
- **Governance layer:** Unity Catalog provides unified access control, auditing, lineage, and discovery across all data assets
- **AI layer:** Mosaic AI integrates model training, serving, feature engineering, and vector search natively

**Key benefit:** One copy of data serves data engineering (ETL), SQL analytics, data science, and AI/ML workloads -- eliminating costly data duplication between lakes and warehouses.

### Delta Lake

Delta Lake is the open-source storage layer that brings reliability to data lakes. It is the default format in Databricks.

**Core capabilities:**
- **ACID transactions:** Every write (INSERT, UPDATE, DELETE, MERGE) is atomic and isolated via the Delta transaction log (`_delta_log/`)
- **Transaction log:** A JSON-based commit log that records every operation. Each commit produces a numbered JSON file; checkpoint Parquet files are written periodically for fast log replay
- **Schema enforcement:** Writes that do not match the table schema are rejected by default
- **Schema evolution:** Controlled schema changes via `mergeSchema` or `overwriteSchema` options
- **Time travel:** Query any historical version of a table by version number or timestamp

```sql
-- Query a specific version
SELECT * FROM my_catalog.my_schema.events VERSION AS OF 42;

-- Query by timestamp
SELECT * FROM my_catalog.my_schema.events TIMESTAMP AS OF '2026-04-01T00:00:00Z';

-- Restore to a previous version
RESTORE TABLE my_catalog.my_schema.events TO VERSION AS OF 42;
```

**OPTIMIZE and file compaction:**
- Delta tables accumulate many small files from streaming or frequent writes
- `OPTIMIZE` compacts small files into larger files (target ~1 GB) for faster reads
- Runs as a separate operation; does not block concurrent reads/writes

```sql
-- Compact all files
OPTIMIZE my_catalog.my_schema.events;

-- Compact with Z-ORDER on specific columns
OPTIMIZE my_catalog.my_schema.events ZORDER BY (user_id, event_type);
```

**Z-ORDER:** Co-locates related data in the same set of files by the specified columns. Dramatically improves data-skipping for queries that filter on those columns. Most effective on high-cardinality columns used frequently in WHERE clauses. Effectiveness drops with each added column. Z-ORDER cannot be used on a table that has liquid clustering.

**Liquid Clustering:** The replacement for Z-ORDER and Hive-style partitioning (GA from DBR 15.4 LTS). Specify up to four keys with `CLUSTER BY`:

```sql
CREATE TABLE my_catalog.my_schema.events (
  event_id BIGINT,
  event_date DATE,
  user_id STRING,
  event_type STRING,
  payload STRING
)
CLUSTER BY (event_date, user_id);

-- Re-cluster data (incremental -- only rewrites files that need it)
OPTIMIZE my_catalog.my_schema.events;
```

- Automatic liquid clustering chooses keys from the query workload (requires predictive optimization)
- After enabling clustering or changing keys, run `OPTIMIZE <table> FULL` (DBR 16.0+) to recluster existing data
- Incremental -- `OPTIMIZE` only rewrites files that need re-clustering, unlike Z-ORDER which rewrites all files
- Clustering columns can be changed after table creation with `ALTER TABLE ... CLUSTER BY`
- No partition boundaries -- eliminates small-file and partition-skew problems inherent in Hive partitioning
- Recommended over Z-ORDER and Hive-style partitioning for new tables

**Deletion vectors:** An optimization that marks rows as deleted in a separate file rather than rewriting data files. Dramatically speeds up DELETE, UPDATE, and MERGE operations on large tables. Check `delta.enableDeletionVectors` in `DESCRIBE DETAIL`/`SHOW TBLPROPERTIES`; enabling it upgrades the table protocol (reader 3, writer 7). Reads automatically apply deletion vectors to filter out soft-deleted rows.

**Change data feed (CDF):** Records row-level changes (inserts, updates, deletes) in a separate `_change_data/` directory. Enables efficient CDC pipelines downstream:

```sql
-- Enable CDF on a table
ALTER TABLE my_catalog.my_schema.events SET TBLPROPERTIES (delta.enableChangeDataFeed = true);

-- Read changes between versions
SELECT * FROM table_changes('my_catalog.my_schema.events', 5, 10);

-- Read changes by timestamp
SELECT * FROM table_changes('my_catalog.my_schema.events', '2026-04-01', '2026-04-07');
```

On DBR 19+, automatic change data feed computes row-level changes at query time for tables with row tracking enabled.

**UniForm:** Enables a single Delta table to be read by Iceberg and Hudi clients without data duplication. Databricks generates Iceberg metadata alongside Delta metadata. Iceberg reads require column mapping and IcebergCompatV2, and deletion vectors must be disabled:

```sql
CREATE TABLE my_catalog.my_schema.events (
  event_id BIGINT, event_date DATE, payload STRING
)
TBLPROPERTIES (
  'delta.enableDeletionVectors' = 'false',
  'delta.columnMapping.mode' = 'name',
  'delta.enableIcebergCompatV2' = 'true',
  'delta.universalFormat.enabledFormats' = 'iceberg'
);
```

**VACUUM:** Removes data files no longer referenced by the Delta log (old versions beyond retention). Default retention is 7 days. Never set retention below the longest-running query or stream lag. On DBR 18+, change `delta.deletedFileRetentionDuration` rather than passing `RETAIN`:

```sql
-- Dry run to see which files would be deleted
VACUUM my_catalog.my_schema.events DRY RUN;

-- Delete unreferenced files older than default retention
VACUUM my_catalog.my_schema.events;

-- Custom retention (hours); DBR 17.3 LTS and earlier
VACUUM my_catalog.my_schema.events RETAIN 168 HOURS;
```

### Unity Catalog

Unity Catalog is the unified governance layer for all data and AI assets in Databricks.

**3-level namespace:** `catalog.schema.object`
- **Metastore:** Top-level container attached to a Databricks account. One per region.
- **Catalog:** First level of the namespace. Organizes schemas. Analogous to a database in traditional RDBMS.
- **Schema (database):** Second level. Contains tables, views, functions, models, volumes.
- **Object:** Tables, views, materialized views, functions, ML models, volumes, connections.

**Key features:**
- Centralized access control with GRANT/REVOKE using SQL or REST API
- Data lineage tracked automatically at column level across notebooks, jobs, and SQL queries
- External locations: map cloud storage paths to governed Unity Catalog locations
- Managed storage: Unity Catalog manages the physical location of managed tables
- Storage credentials: securely reference cloud provider credentials (IAM roles, service principals)

**Security model:**
```sql
-- Grant traversal on catalog
GRANT USE CATALOG ON CATALOG analytics TO `data-engineers`;

-- Grant access to schema
GRANT USE SCHEMA ON SCHEMA analytics.production TO `data-engineers`;
GRANT SELECT ON SCHEMA analytics.production TO `data-analysts`;

-- Table-level grants
GRANT SELECT, MODIFY ON TABLE analytics.production.orders TO `etl-service`;

-- Row-level security via row filters
ALTER TABLE analytics.production.orders SET ROW FILTER security_db.region_filter ON (region);

-- Column-level masking
ALTER TABLE analytics.production.customers SET COLUMN MASK security_db.email_mask ON (email);
```

**Row filters and column masks** are SQL UDFs that dynamically filter rows or mask column values based on the querying user's identity or group membership:

```sql
-- Create a row filter function
CREATE FUNCTION security_db.region_filter(region_val STRING)
RETURN IF(IS_ACCOUNT_GROUP_MEMBER('global-admins'), true, region_val = 'US');

-- Create a column mask function
CREATE FUNCTION security_db.email_mask(email_val STRING)
RETURN IF(IS_ACCOUNT_GROUP_MEMBER('pii-readers'), email_val, '***@***.***');
```

**Delta Sharing (product name: OpenSharing):** Open protocol for secure data sharing across organizations without copying data. Recipients can be external (non-Databricks) consumers using any Delta Sharing client:

```sql
-- Create a share
CREATE SHARE customer_share;
ALTER SHARE customer_share ADD TABLE analytics.production.customers;

-- Create a recipient
CREATE RECIPIENT partner_org USING ID 'partner-account-id';

-- Grant access
GRANT SELECT ON SHARE customer_share TO RECIPIENT partner_org;
```

### Databricks SQL

Databricks SQL provides a SQL-native analytics experience with serverless compute:

- **SQL warehouses:** Dedicated compute endpoints optimized for SQL queries. Three types:
  - **Serverless:** Instant start, auto-scaling, managed by Databricks. Lowest operational overhead.
  - **Pro:** Runs in your cloud account; supports Photon and query federation.
  - **Classic:** Legacy type, basic SQL execution.
- **Query federation:** Query external databases (PostgreSQL, MySQL, SQL Server, Redshift, Snowflake, BigQuery, Salesforce) directly from Databricks SQL using foreign catalogs registered in Unity Catalog
- **Serverless compute:** Databricks manages the infrastructure; clusters start in seconds; charges are per-DBU consumed
- **Dashboards:** Built-in visualization and dashboarding with SQL-based widgets and AI-assisted dashboard creation
- **Alerts:** SQL-based alerting on query results with configurable thresholds and notification destinations

### Spark SQL Optimization

Databricks runs an optimized distribution of Apache Spark with significant enhancements:

- **Adaptive Query Execution (AQE):** Dynamically adjusts query plans at runtime based on actual data statistics. Auto-coalesces shuffle partitions, converts sort-merge joins to broadcast hash joins, optimizes skew joins.
- **Predicate pushdown:** Filters pushed down to the storage layer; Delta Lake data-skipping leverages column-level min/max statistics to skip entire files
- **Dynamic file pruning:** At join time, prune files from the probe side based on values from the build side
- **Cost-based optimizer (CBO):** Uses table and column statistics for optimal join ordering and strategy selection

```sql
-- Collect statistics for CBO
ANALYZE TABLE my_catalog.my_schema.orders COMPUTE STATISTICS FOR ALL COLUMNS;

-- View query execution plan
EXPLAIN EXTENDED SELECT * FROM my_catalog.my_schema.orders WHERE region = 'US';
```

### Photon Engine

Photon is a vectorized query engine written in C++ that replaces the Spark JVM execution engine for supported operations:

- Runs natively on Delta Lake Parquet files
- 2-10x faster than standard Spark for scan-heavy, aggregation, and join workloads
- Vectorized execution processes data in columnar batches (like a columnar DBMS)
- Enabled per-cluster or per-SQL-warehouse; automatically falls back to Spark JVM for unsupported operations
- Serverless SQL warehouses always use Photon
- Best gains on: large scans, aggregations, joins, string operations, and data ingestion

### Mosaic AI

Mosaic AI is Databricks' integrated AI/ML platform:

**Model serving:**
- Deploy models (MLflow, custom Python, foundation models) as real-time REST endpoints
- Serverless GPU inference with auto-scaling from zero
- Foundation Model APIs and external models, governed through Unity Gateway; hosted model lineups and retirements change often, so check the current supported-models page
- Provisioned throughput for predictable latency at scale

**Feature store:**
- Feature tables are Unity Catalog tables with primary key and timestamp metadata
- Automatic feature lookup at training and inference time
- Publish features to an online store for low-latency serving
- Feature engineering with declarative feature functions

**AI Search (formerly Vector Search):**
- Managed vector index on Delta tables for similarity search
- Supports embedding generation via model serving endpoints
- Auto-sync from source Delta table to vector index
- Query via REST API or Python SDK

Create indexes with the Databricks SDK or the `databricks-vectorsearch` client, and query from SQL with `vector_search()`.

**AI functions:** SQL functions that call models from SQL (several newer ones are Beta):

```sql
-- Classify text using AI
SELECT ai_classify(review_text, ARRAY('positive', 'negative', 'neutral')) AS sentiment
FROM my_catalog.my_schema.reviews;

-- Generate text
SELECT ai_gen(CONCAT('Summarize: ', article_text)) AS summary
FROM my_catalog.my_schema.articles;

-- Extract structured data
SELECT ai_extract(description, ARRAY('product_name', 'price', 'category')) AS extracted
FROM my_catalog.my_schema.listings;
```

### MLflow

MLflow is the open-source ML lifecycle platform deeply integrated into Databricks:

- **Tracking:** Log parameters, metrics, artifacts, and models for every experiment run
- **Model Registry in Unity Catalog:** Register, version, alias, and govern models as Unity Catalog objects (model stages are deprecated)
- **Model serving:** Deploy registered models to serving endpoints with one click
- **Experiment management:** Organize runs into experiments; compare runs with built-in UI

```python
import mlflow
mlflow.set_experiment("/Users/user@company.com/my-experiment")

with mlflow.start_run():
    mlflow.log_param("learning_rate", 0.01)
    mlflow.log_metric("rmse", 0.85)
    mlflow.sklearn.log_model(model, name="model",
        registered_model_name="catalog.schema.my_model")
```

### Lakeflow Jobs (formerly Workflows)

Lakeflow Jobs orchestrates multi-task data pipelines:

- **Jobs:** Named collections of tasks with schedule, triggers, and alerting
- **Tasks:** Individual units of work -- notebooks, Python scripts, SQL queries, dbt tasks, Lakeflow pipelines, JAR tasks, or Spark Submit
- **Task dependencies:** DAG-based orchestration with conditional branching (IF/ELSE, FOR EACH)
- **Triggers:** Schedule (cron), file arrival, continuous, or manual
- **Compute:** Each task can use a dedicated job cluster, shared job cluster, or serverless compute
- **Parameters:** Pass parameters between tasks; dynamic value references with `{{tasks.<task_key>.values.<name>}}`
- **Repair and retry:** Automatically retry failed tasks; repair and re-run only failed tasks in a completed run

### Streaming

**Structured Streaming:** Apache Spark's stream processing engine, deeply integrated with Delta Lake:

```python
# Read from Kafka, write to Delta
(spark.readStream
  .format("kafka")
  .option("kafka.bootstrap.servers", "broker:9092")
  .option("subscribe", "events")
  .load()
  .selectExpr("CAST(value AS STRING) as json_data")
  .writeStream
  .format("delta")
  .outputMode("append")
  .option("checkpointLocation", "/checkpoints/events")
  .trigger(availableNow=True)  # or processingTime="10 seconds"
  .toTable("my_catalog.my_schema.raw_events"))
```

**Lakeflow Spark Declarative Pipelines (formerly Delta Live Tables):** Declarative ETL for streaming and batch pipelines. Existing `import dlt` code still runs; write new code with `pyspark.pipelines`. Classic pipeline SKU names still begin with `DLT`:

```python
from pyspark import pipelines as dp

@dp.table(comment="Raw events ingested from Kafka")
def raw_events():
    return (spark.readStream
        .format("kafka")
        .option("kafka.bootstrap.servers", "broker:9092")
        .option("subscribe", "events")
        .load())

@dp.table(comment="Cleaned events with quality constraints")
@dp.expect_or_drop("valid_key", "event_key IS NOT NULL")
@dp.expect_or_fail("valid_timestamp", "event_ts > '2020-01-01'")
def cleaned_events():
    return spark.readStream.table("raw_events").selectExpr(
        "CAST(value AS STRING) as payload",
        "CAST(key AS STRING) as event_key",
        "timestamp as event_ts"
    )
```

`@dp.table` creates streaming tables; use `@dp.materialized_view` for materialized views and `@dp.temporary_view` for views.

- Automatic dependency resolution between tables
- Data quality expectations (`expect`, `expect_or_drop`, `expect_or_fail`)
- Automatic schema inference and evolution
- Enhanced autoscaling for streaming workloads
- Materialized views and streaming tables as first-class objects in Unity Catalog

### Databricks Connect

Databricks Connect allows running Spark code from local IDEs (VS Code, IntelliJ, PyCharm) against Databricks clusters:

- Thin client -- code runs locally, Spark execution happens on the cluster
- Supports PySpark DataFrame API, Spark SQL, and MLlib
- Works with serverless compute and classic clusters
- No data is pulled to the local machine unless explicitly collected

### Cost Optimization

**DBU (Databricks Unit):** The unit of processing capability per hour billed by Databricks:

DBU consumption and price depend on SKU, instance type, cloud, region, and tier. Read current list prices from `system.billing.list_prices`; do not quote rates from memory.

| Compute Type | Metering | Best For |
|---|---|---|
| Jobs Compute (classic) | DBUs per instance type, plus cloud VM cost | Batch ETL, scheduled jobs |
| All-Purpose Compute (classic) | DBUs per instance type (higher rate), plus cloud VM cost | Interactive development, ad hoc analysis |
| SQL Serverless | DBUs while the warehouse runs | SQL analytics, dashboards |
| Jobs Serverless | DBUs consumed by the workload | Automated pipelines |
| Model Serving | Per-token or provisioned capacity | Real-time inference |

**Cost optimization strategies:**
1. **Use serverless compute** -- Eliminates idle cluster costs; pay only for queries/tasks executed
2. **Job clusters over all-purpose clusters** -- Job clusters are significantly cheaper per DBU and auto-terminate
3. **Spot instances (cloud provider)** -- Large VM discounts for fault-tolerant batch workloads; configure via cluster policies
4. **Cluster policies** -- Restrict instance types, max workers, auto-termination, and spot ratio to control costs organizationally
5. **Auto-termination** -- Set aggressive auto-termination (10-30 minutes) on interactive clusters
6. **Photon** -- While Photon DBU rate is higher, the wall-clock speedup often results in lower total cost
7. **Right-size clusters** -- Monitor cluster utilization via the compute Metrics tab, `system.compute.node_timeline`, and Spark UI; reduce over-provisioned workers
8. **Predictive optimization** -- Auto-runs OPTIMIZE and VACUUM on managed tables, reducing manual maintenance and improving query performance
9. **System tables for cost monitoring** -- Query `system.billing.usage` to track DBU consumption by workspace, cluster, user, and SKU
10. **Delta Lake file management** -- Regular OPTIMIZE and VACUUM keeps file count and size optimal, reducing I/O costs

## Common Troubleshooting Patterns

### Slow Queries

1. Check execution plan with `EXPLAIN EXTENDED` -- look for full table scans, missing data-skipping, suboptimal join strategies
2. Check Delta table health: `DESCRIBE DETAIL` for file count and size; `DESCRIBE HISTORY` for recent operations
3. Run `OPTIMIZE` if file count is high or average file size is small (<100 MB)
4. Enable Liquid Clustering on frequently filtered columns (Z-ORDER only on tables not using it)
5. Check if Photon is enabled -- significant speedup for scan and aggregation workloads
6. Collect table statistics with `ANALYZE TABLE ... COMPUTE STATISTICS` for CBO
7. Check AQE settings and shuffle partition count in Spark UI

### Cluster OOM (Out of Memory)

1. Check Spark UI -- look for skewed partitions in shuffle stages (one task processing much more data)
2. Check for `collect()`, `toPandas()`, or broadcast of large tables pulling data to the driver
3. Solutions: increase driver/worker memory, repartition skewed data, use salting for skew joins, avoid driver-side collection, increase `spark.sql.shuffle.partitions`
4. For Delta tables: run `OPTIMIZE` to reduce file count and ensure even file sizes
5. Check the compute Metrics tab for memory utilization trends

### Streaming Lag

1. Check Structured Streaming query progress -- `query.lastProgress` shows `inputRowsPerSecond` vs `processedRowsPerSecond`
2. If processing rate < input rate: increase cluster size, reduce trigger interval, optimize transformations
3. Check for skew in Kafka partitions or Delta change feed
4. Use `trigger(availableNow=True)` for catch-up processing in batch mode
5. For Lakeflow pipelines: check the pipeline event log for backlog and data quality expectation violations

### Unity Catalog Permission Errors

1. Check the full privilege chain: metastore > catalog > schema > object. User needs `USE CATALOG` and `USE SCHEMA` plus the object privilege
2. Check group membership: `SELECT * FROM system.information_schema.catalog_privileges WHERE grantee = 'user@company.com'`
3. Verify external location permissions for external tables
4. Check storage credential access for the underlying cloud storage
5. Use `SHOW GRANTS ON <object>` to see effective permissions

### Cost Spikes

1. Query `system.billing.usage` to identify DBU consumption by SKU, workspace, and cluster
2. Look for long-running interactive clusters with low utilization (high idle DBU burn)
3. Check for jobs running on all-purpose compute instead of job compute
4. Check for missing auto-termination on interactive clusters
5. Identify large or frequently running jobs that could benefit from serverless or spot instances
6. Solutions: enforce cluster policies, migrate to serverless, set auto-termination, use spot instances

## Official Vendor Sources
Cite and fetch only these domains for Databricks; anything else needs owner vetting.
- Vendor: Databricks
- Domains: `docs.databricks.com`, `learn.microsoft.com/azure/databricks` (Azure Databricks documentation)
- Key pages: https://docs.databricks.com/aws/en/security/keys/, https://docs.databricks.com/aws/en/security/keys/encrypt-otw

## Post-Quantum Cryptography (PQC)

**Status (vendor docs, 2026-12-04):** No vendor PQ statement. Worker-to-worker traffic is unencrypted by default.

- Enable inter-worker encryption (init script or encrypting instance families).
- Use customer-managed keys for managed services and workspace storage (Enterprise).

Read `references/encryption.md` for storage encryption, TLS settings, PQ status, actions and sources.

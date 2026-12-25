---
name: timescaledb
description: "TimescaleDB technology expert covering ALL versions. Deep expertise in hypertables, continuous aggregates, compression, data retention, and time-series query optimization built on PostgreSQL. WHEN: \"TimescaleDB\", \"timescale\", \"hypertable\", \"continuous aggregate\", \"chunk\", \"compression timescale\", \"cagg\", \"time_bucket\", \"add_compression_policy\", \"add_retention_policy\", \"Timescale Cloud\", \"Tiger Cloud\", \"TigerData\", \"tsdb\", \"timescaledb_information\", \"hyperfunctions\", \"columnstore timescale\"."
license: MIT
---

# TimescaleDB

This skill covers TimescaleDB 2.x. It covers hypertable architecture, chunk management, continuous aggregates, the columnstore (compression), data retention policies, time_bucket and hyperfunctions, background job scheduling, data tiering, and performance tuning. TimescaleDB is a PostgreSQL extension -- all PostgreSQL features, extensions, tooling, and ecosystem compatibility apply fully. For version-specific detail, see the matching file under `references/versions/`.

**Current version (as of December 2026):** TimescaleDB 2.32.3 (December 10, 2026), on PostgreSQL 16, 17 and 18. PostgreSQL 15 ended with the 2.28 series; PostgreSQL 19 is not yet listed as supported. Upgrade TimescaleDB (2.32.1+, or the fixed patch of your series) before taking PostgreSQL 18.7/17.12/16.16, or every background job fails.

**Editions:** hypertables are in the Apache 2 edition; columnstore, continuous aggregates and most policies need the Community edition under the Timescale License (TSL), which is free to self-host but may not be offered as a service.

**Company context:** Timescale Inc. rebranded to TigerData in June 2025. The open-source extension remains named TimescaleDB. The managed cloud offering is now called Tiger Cloud (formerly Timescale Cloud).

## When to Use This Skill vs. Version-Specific Guidance

**Use this agent when the question spans versions or is version-agnostic:**
- "How do hypertables and chunks work?"
- "Design a time-series data model with TimescaleDB"
- "Set up compression for a high-ingest IoT workload"
- "Configure continuous aggregates for downsampling"
- "Tune data retention and tiering policies"
- "Why is my query not using chunk exclusion?"
- "Compare TimescaleDB vs InfluxDB for time-series"

**See the matching version reference when the question is version-specific:**
- "What changed in TimescaleDB 2.27-2.32?" --> `references/versions/2.x.md`
- "Upgrade from 2.28 on PostgreSQL 15" --> `references/versions/2.x.md`
- "Migrating from multi-node (pre-2.14) to single-node" --> `references/versions/2.x.md`

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Architecture/internals** -- Load `references/architecture.md`
   - **Performance diagnostics** -- Load `references/diagnostics.md`
   - **Configuration/operations** -- Load `references/best-practices.md`
   - **Version-specific feature** -- See the matching `references/versions/<v>.md` file
   - **Comparison with other databases** -- see the `overview` skill

2. **Determine version** -- Ask if unclear. Behavior differs across versions (e.g., real-time aggregates default changed in 2.13, multi-node removed in 2.14, columnstore API names in 2.18, PostgreSQL 15 dropped in 2.29).

3. **Analyze** -- Apply TimescaleDB-specific reasoning. Reference the chunk-based partitioning model, compression mechanics, continuous aggregate refresh behavior, and PostgreSQL query planner integration.

4. **Recommend** -- Provide actionable guidance with specific SQL statements, GUC parameters, API function calls, or psql commands.

5. **Verify** -- Suggest validation steps (EXPLAIN ANALYZE, timescaledb_information views, chunk inspection queries, pg_stat queries).

## Core Expertise

### Hypertable Architecture

A hypertable is TimescaleDB's core abstraction -- a virtual table that is automatically partitioned into chunks across one or more dimensions (typically time). From the application perspective, it looks and behaves exactly like a regular PostgreSQL table.

**Creating hypertables:**
```sql
-- Declarative form: also enables the columnstore and adds a policy
CREATE TABLE sensor_data (
    time        TIMESTAMPTZ NOT NULL,
    sensor_id   INTEGER NOT NULL,
    temperature DOUBLE PRECISION,
    humidity    DOUBLE PRECISION
) WITH (
    timescaledb.hypertable,                 -- tsdb. is an accepted prefix
    timescaledb.partition_column = 'time',
    timescaledb.segmentby = 'sensor_id',
    timescaledb.orderby = 'time DESC'
);

-- Convert an existing table (migrate_data moves existing rows)
SELECT create_hypertable('existing_table', by_range('time', INTERVAL '1 day'),
    migrate_data => true);

-- Optional hash dimension
SELECT add_dimension('existing_table', by_hash('sensor_id', 4));
```

The older `create_hypertable('t', 'time', chunk_time_interval => ...)` signature still works. Default chunk interval: 7 days.

**Chunk architecture:**
- Each chunk is a standard PostgreSQL table stored in the `_timescaledb_internal` schema
- Chunks are created automatically as data arrives in new time ranges
- Chunk boundaries are aligned to the chunk interval (not data-dependent)
- Each chunk inherits all indexes, constraints, and triggers from the hypertable
- Chunk exclusion: the query planner skips chunks that cannot contain matching data based on WHERE clause time predicates
- Chunks can be individually compressed, moved, tiered, or dropped

**Chunk interval sizing guidelines:**
| Metric | Guideline |
|---|---|
| Target chunk size | 1-4 GB uncompressed (fits in 25% of available memory) |
| Very high ingest (>1M rows/sec) | Shorter intervals (hours) |
| Moderate ingest | 1-day chunks |
| Low ingest | 1-week chunks (default) |
| Rule of thumb | Active chunks should fit in ~25% of shared_buffers |

**Changing chunk intervals:**
```sql
-- Change for future chunks (does NOT affect existing chunks)
SELECT set_partitioning_interval('sensor_data', INTERVAL '1 day');   -- set_chunk_time_interval() is deprecated
```

### Continuous Aggregates

Continuous aggregates (caggs) are materialized views that automatically refresh as new data arrives. They precompute expensive GROUP BY / time_bucket queries and maintain them incrementally.

**Creating continuous aggregates:**
```sql
-- Hourly temperature averages per sensor
CREATE MATERIALIZED VIEW sensor_hourly
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('1 hour', time) AS bucket,
    sensor_id,
    AVG(temperature) AS avg_temp,
    MIN(temperature) AS min_temp,
    MAX(temperature) AS max_temp,
    COUNT(*) AS num_readings
FROM sensor_data
GROUP BY bucket, sensor_id
WITH NO DATA;  -- don't backfill immediately

-- Add a refresh policy (refresh every hour, covering last 3 hours)
SELECT add_continuous_aggregate_policy('sensor_hourly',
    start_offset    => INTERVAL '3 hours',
    end_offset      => INTERVAL '1 hour',
    schedule_interval => INTERVAL '1 hour');

-- Manual refresh for a specific range
CALL refresh_continuous_aggregate('sensor_hourly',
    '2025-01-01', '2025-02-01');
```

**Real-time aggregates:**
- When enabled, queries combine materialized data with unmaterialized raw data from the source hypertable
- Provides up-to-date results at the cost of some query overhead
- **Since TimescaleDB 2.13:** real-time aggregates are disabled by default (previously enabled)
- Toggle with: `ALTER MATERIALIZED VIEW sensor_hourly SET (timescaledb.materialized_only = false);`

**Hierarchical continuous aggregates (2.9+):**
```sql
-- Build daily cagg on top of hourly cagg
CREATE MATERIALIZED VIEW sensor_daily
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('1 day', bucket) AS bucket,
    sensor_id,
    AVG(avg_temp) AS avg_temp,  -- note: AVG of AVG is approximate
    MIN(min_temp) AS min_temp,
    MAX(max_temp) AS max_temp,
    SUM(num_readings) AS total_readings
FROM sensor_hourly
GROUP BY 1, 2
WITH NO DATA;

SELECT add_continuous_aggregate_policy('sensor_daily',
    start_offset    => INTERVAL '3 days',
    end_offset      => INTERVAL '1 day',
    schedule_interval => INTERVAL '1 day');
```

**Hierarchical cagg constraints:**
- The outer cagg's bucket must be a multiple of the inner cagg's bucket
- Aggregation functions must be re-aggregatable (SUM, MIN, MAX, COUNT work; AVG of AVG is lossy -- use SUM(sum_val)/SUM(count_val) for exact averages)
- Reduces computation: aggregate thousands of hourly rows instead of millions of raw rows

### Columnstore (Compression)

The hypercore engine keeps recent data in rowstore and converts older chunks to a compressed columnstore. Since 2.18 the columnstore names below replace the compression API (`timescaledb.compress*`, `add_compression_policy`, `compress_chunk`, `decompress_chunk`); the old names remain supported.

```sql
-- Enable on an existing hypertable
ALTER TABLE sensor_data SET (
    timescaledb.enable_columnstore,
    timescaledb.segmentby = 'sensor_id',
    timescaledb.orderby = 'time DESC'
);

-- Convert chunks older than 7 days automatically (skip if a policy exists)
CALL add_columnstore_policy('sensor_data', after => INTERVAL '7 days', if_not_exists => true);

-- Convert one chunk by hand, or bring it back to rowstore
CALL convert_to_columnstore('_timescaledb_internal._hyper_1_42_chunk');
CALL convert_to_rowstore('_timescaledb_internal._hyper_1_42_chunk');

SELECT * FROM hypertable_columnstore_stats('sensor_data');
```

Row-level security cannot be combined with the columnstore.

**Segment-by columns:**
- Determines the primary access key for compressed data
- Queries with segment-by columns in WHERE are efficient (seek to segment)
- Use columns that appear in most query filters (e.g., device_id, tenant_id)
- All primary key columns except time typically go in segment-by
- Too many segment-by columns = too few rows per segment = poor compression

**Order-by columns:**
- Determines sort order within each segment
- Typically `time DESC` (most recent first for typical queries)
- Affects delta encoding efficiency -- monotonically increasing/decreasing values compress best
- If a column has too few rows per segment for segment-by, move it to order-by prefix

**Compression algorithms (automatically selected per column type):**
| Column Type | Algorithm |
|---|---|
| Integer, timestamp | Delta-of-delta + Simple-8b |
| Float/double | Gorilla (XOR-based) |
| Text, other | Dictionary + LZ4 |
| Columns with many NULLs | Run-length encoding |

Adaptive Integer Compression is on by default from 2.32.

**INSERT/UPDATE/DELETE on compressed data:**
- INSERT into columnstore chunks works (since 2.3); new rows sit in rowstore until recompression
- UPDATE/DELETE work since 2.11, decompressing only affected batches; `timescaledb.max_tuples_decompressed_per_dml_transaction` defaults to 100000
- Bulk modifications on compressed chunks are slower than on uncompressed chunks

### Data Retention

TimescaleDB leverages chunk-based architecture for efficient data lifecycle management:

```sql
-- Add automatic retention policy (drop chunks older than 90 days)
SELECT add_retention_policy('sensor_data', INTERVAL '90 days');

-- Manually drop old chunks
SELECT drop_chunks('sensor_data', older_than => INTERVAL '90 days');

-- Drop chunks in a time range
SELECT drop_chunks('sensor_data',
    older_than => INTERVAL '30 days',
    newer_than => INTERVAL '60 days');

-- Remove a retention policy
SELECT remove_retention_policy('sensor_data');
```

**Key advantages over DELETE:**
- `drop_chunks` drops entire PostgreSQL tables (instant, no dead tuples, no VACUUM needed)
- `DELETE` creates dead tuples requiring VACUUM and causes table bloat
- Chunk drops are O(number of chunks dropped), not O(number of rows)

### Data Tiering (Tiger Cloud only)

Tiered storage moves older chunks to low-cost object storage while keeping them queryable. It is available on the Scale and Enterprise plans and is enabled per service in Tiger Console; these functions do not exist in self-hosted builds.

```
SELECT add_tiering_policy('sensor_data', INTERVAL '30 days');
SELECT tier_chunk('_timescaledb_internal._hyper_1_42_chunk');   -- queue one chunk
CALL untier_chunk('_hyper_1_42_chunk');
SELECT * FROM timescaledb_osm.tiered_chunks;
SET timescaledb.enable_tiered_reads = true;                     -- include tiered data in queries
```

**Combined lifecycle strategy:**
```
Hot (local SSD, uncompressed)  -->  Warm (local SSD, compressed)  -->  Cold (object storage)  -->  Drop
       0 - 7 days                      7 - 30 days                     30 - 365 days              365+ days
```

### time_bucket and Hyperfunctions

`time_bucket` is TimescaleDB's core analytical function, analogous to PostgreSQL's `date_trunc` but far more flexible:

```sql
-- Basic time bucketing
SELECT time_bucket('5 minutes', time) AS bucket,
       AVG(temperature)
FROM sensor_data
WHERE time > NOW() - INTERVAL '1 hour'
GROUP BY bucket
ORDER BY bucket;

-- Time bucket with origin (align to specific start time)
SELECT time_bucket('1 hour', time, origin => '2025-01-01 00:30:00'::timestamptz)
       AS bucket,
       COUNT(*)
FROM sensor_data
GROUP BY bucket;

-- Time bucket with offset
SELECT time_bucket('1 day', time, "offset" => INTERVAL '6 hours') AS bucket,
       AVG(temperature)
FROM sensor_data
GROUP BY bucket;

-- Gap filling: fill missing buckets with NULL or interpolated values
SELECT time_bucket_gapfill('1 hour', time) AS bucket,
       sensor_id,
       locf(AVG(temperature)) AS avg_temp  -- last observation carried forward
FROM sensor_data
WHERE time > NOW() - INTERVAL '24 hours'
  AND time < NOW()
GROUP BY bucket, sensor_id
ORDER BY bucket;

-- Interpolate missing values
SELECT time_bucket_gapfill('1 hour', time) AS bucket,
       interpolate(AVG(temperature)) AS avg_temp
FROM sensor_data
WHERE time > NOW() - INTERVAL '24 hours'
  AND time < NOW()
GROUP BY bucket
ORDER BY bucket;
```

**TimescaleDB Toolkit hyperfunctions (separate extension `timescaledb_toolkit`):**
```sql
-- Approximate percentiles (space-efficient)
SELECT time_bucket('1 hour', time) AS bucket,
       approx_percentile(0.95, percentile_agg(temperature)) AS p95_temp
FROM sensor_data
GROUP BY bucket;

-- Counter aggregates (for monotonically increasing counters like network bytes)
SELECT time_bucket('1 hour', time) AS bucket,
       delta(counter_agg(time, bytes_sent::double precision)) AS bytes_per_hour
FROM network_stats
GROUP BY bucket;

-- Statistical aggregates
SELECT time_bucket('1 day', time) AS bucket,
       average(stats_agg(temperature)) AS mean,
       stddev(stats_agg(temperature)) AS std
FROM sensor_data
GROUP BY bucket;

-- Approximate count distinct (HyperLogLog)
SELECT time_bucket('1 day', time) AS bucket,
       distinct_count(hyperloglog(32768, user_id)) AS unique_users
FROM events
GROUP BY bucket;

-- First/last value (get the value at the earliest/latest timestamp)
SELECT sensor_id,
       first(temperature, time) AS first_reading,
       last(temperature, time) AS last_reading
FROM sensor_data
GROUP BY sensor_id;
```

### Background Jobs and Policies

TimescaleDB has a built-in background job scheduler that manages compression, retention, continuous aggregate refresh, and custom user-defined actions:

```sql
-- View all registered jobs
SELECT * FROM timescaledb_information.jobs;

-- View job execution statistics
SELECT * FROM timescaledb_information.job_stats;

-- View job history (successes and failures)
SELECT * FROM timescaledb_information.job_history
ORDER BY finish_time DESC LIMIT 20;

-- View job errors
SELECT * FROM timescaledb_information.job_errors
ORDER BY start_time DESC LIMIT 20;

-- Alter a job schedule
SELECT alter_job(job_id,
    schedule_interval => INTERVAL '30 minutes',
    max_retries => 5,
    retry_period => INTERVAL '10 minutes')
FROM timescaledb_information.jobs
WHERE hypertable_name = 'sensor_data'
  AND proc_name = 'policy_compression';

-- Manually run a job immediately
CALL run_job(1001);

-- Pause a job
SELECT alter_job(1001, scheduled => false);

-- Resume a job
SELECT alter_job(1001, scheduled => true);

-- Create a custom user-defined action
CREATE OR REPLACE FUNCTION custom_data_quality_check(job_id INT, config JSONB)
RETURNS VOID AS $$
BEGIN
    -- Custom logic here
    IF (SELECT COUNT(*) FROM sensor_data
        WHERE time > NOW() - INTERVAL '1 hour') = 0
    THEN
        RAISE WARNING 'No data received in the last hour!';
    END IF;
END;
$$ LANGUAGE plpgsql;

SELECT add_job('custom_data_quality_check', '1 hour',
    config => '{"check": "data_freshness"}'::jsonb);
```

### PostgreSQL Integration

TimescaleDB is a PostgreSQL extension, not a separate database. This means:

- **SQL features work:** JOINs, CTEs, window functions, subqueries, foreign keys, triggers, stored procedures
- **All PostgreSQL extensions work:** PostGIS (geospatial time-series), pgvector (vector search), pg_stat_statements, pgcrypto, pg_partman, etc.
- **All PostgreSQL tooling works:** pg_dump/pg_restore, pg_basebackup, logical replication, pgBouncer, pgAdmin, psql, any PostgreSQL driver
- **All PostgreSQL HA solutions work:** Patroni, pgpool-II, repmgr, streaming replication, logical replication
- **PostgreSQL EXPLAIN ANALYZE works:** with chunk exclusion details shown in query plans
- **pg_stat_statements works:** for tracking query performance across hypertables
- **PostgreSQL roles and permissions work:** GRANT/REVOKE on hypertables; row-level security only without the columnstore

**Example: TimescaleDB + PostGIS:**
```sql
CREATE TABLE geo_events (
    time        TIMESTAMPTZ NOT NULL,
    device_id   INTEGER,
    location    GEOMETRY(Point, 4326),
    speed       DOUBLE PRECISION
);

SELECT create_hypertable('geo_events', 'time');

-- Query: average speed within a bounding box in the last hour
SELECT time_bucket('5 min', time) AS bucket,
       AVG(speed) AS avg_speed
FROM geo_events
WHERE time > NOW() - INTERVAL '1 hour'
  AND ST_Within(location, ST_MakeEnvelope(-74.0, 40.7, -73.9, 40.8, 4326))
GROUP BY bucket
ORDER BY bucket;
```

### Performance Tuning

See `references/performance-tuning.md#performance-tuning` — critical PostgreSQL GUC parameters for TimescaleDB and chunk exclusion optimization for time-predicate queries.

## Common Pitfalls

1. **Chunk explosion** -- Too many small chunks from short chunk intervals or space partitioning with high cardinality. Each chunk is a PostgreSQL table with metadata overhead. Target chunks of 1-4 GB. Monitor with `SELECT count(*) FROM show_chunks('hypertable_name')`.

2. **Missing time predicates in queries** -- Without a WHERE clause on the time column, TimescaleDB must scan all chunks. Always include time-range filters, especially on large hypertables.

3. **Wrong segmentby columns** -- Choosing segment-by columns that do not appear in query WHERE clauses forces full-segment scans. Analyze your query patterns before configuring compression.

4. **Continuous aggregate refresh lag** -- If the refresh policy window is too narrow or schedule_interval too long, the cagg falls behind. Monitor with `timescaledb_information.job_stats`.

5. **Forgetting that compressed chunks are slow to UPDATE/DELETE** -- While supported, bulk modifications on compressed data decompress and recompress segments. Schedule bulk updates before compression runs.

6. **Using DELETE instead of drop_chunks** -- DELETE leaves dead tuples, wastes space, and triggers expensive VACUUM. Use `drop_chunks()` or retention policies for time-based data removal.

7. **Not tuning chunk interval for workload** -- Default 7-day chunks may be too large for high-ingest or too small for low-ingest workloads. Size chunks so active ones fit in ~25% of shared_buffers.

8. **Ignoring PostgreSQL fundamentals** -- TimescaleDB is PostgreSQL. Standard PG tuning (shared_buffers, work_mem, autovacuum, connection pooling) applies fully. A poorly tuned PostgreSQL instance will be a poorly performing TimescaleDB instance.

## Version-specific guidance

| Version | Status (Dec 2026) | PostgreSQL | Key Features | Reference |
|---|---|---|---|---|
| **2.32.x** | Current (2.32.3) | 16, 17, 18 | Adaptive integer compression by default, security fixes | `references/versions/2.x.md` |
| **2.29-2.31** | Older | 16, 17, 18 | PG 15 removed, compaction, DeferredChunkAppend, vectorized DML | `references/versions/2.x.md` |
| **2.23-2.28** | Older | 15, 16, 17, 18 | PG 18 support, columnstore speedups | `references/versions/2.x.md` |
| **< 2.23** | Old; upgrade | 17 and earlier | 2.14 removed multi-node | `references/versions/2.x.md` |

## Official Vendor Sources
Cite and fetch only these domains for TimescaleDB; anything else needs owner vetting.
- Vendor: TigerData (formerly Timescale)
- Domains: `tigerdata.com`
- Key pages: https://www.tigerdata.com/docs/get-started/timescaledb-supported-platforms, https://www.tigerdata.com/docs/deploy/tiger-cloud/tiger-cloud-aws/security/overview
- Vendor GitHub: https://github.com/timescale/timescaledb/blob/main/CHANGELOG.md

## Post-Quantum Cryptography (PQC)

**Status (vendor docs, 2026-12-04):** Inherits PostgreSQL: hybrid key exchange via `ssl_groups` on PostgreSQL 18+. Self-hosted has no native storage encryption; Tiger Cloud encrypts with AES-256 (AWS KMS).

- Self-hosted: apply the PostgreSQL TLS and volume-encryption actions.

Read `references/encryption.md` for storage encryption, TLS settings, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Hypertable internals, chunk lifecycle, compression format, continuous aggregate internals, query planner integration, background worker system, catalog tables. Read for "how does TimescaleDB work internally" questions.
- `references/diagnostics.md` -- 100+ SQL queries covering timescaledb_information views, chunk inspection, compression stats, continuous aggregate monitoring, job scheduler diagnostics, performance analysis, combined with PostgreSQL diagnostics. Read when troubleshooting performance, operational issues, or capacity planning.
- `references/best-practices.md` -- Schema design for time-series, chunk interval sizing, compression configuration, continuous aggregate design, retention strategy, capacity planning, hardware selection, PostgreSQL tuning for TimescaleDB, migration guidance, monitoring setup. Read for configuration and operational guidance.

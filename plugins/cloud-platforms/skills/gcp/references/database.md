# GCP Database Reference

> Prices are us-central1 list prices, on demand unless noted. Each priced section names the date and the Google page it was read from. Monthly figures are hourly rates x 730. Recheck before quoting.

## 1. BigQuery (Serverless Data Warehouse)

GCP's strongest strategic asset. Fully serverless -- no clusters or nodes to manage. Built on Google's Dremel technology. Scales from bytes to petabytes.

### Pricing Models

> Prices as of 2026-12-26: https://cloud.google.com/bigquery/pricing

| Model | Cost | Best For |
|-------|------|----------|
| On-Demand | $6.25/TiB scanned, first 1 TiB/month free | Sporadic/unpredictable queries |
| Standard Edition | $0.04/slot-hour (autoscale) | Steady workloads, no commitment |
| Enterprise Edition | $0.06/slot-hour | HA, CMEK, cross-region replication |
| Enterprise Plus | $0.10/slot-hour | Advanced ML, compliance |
| Spend-based CUD (1yr / 3yr) | 10% / 20% off | Predictable spend, flexible capacity |
| Slot commitments (1yr / 3yr; Enterprise, Enterprise Plus) | 20% / 40% off | Stable slot baseline |

**Slots:** A slot = virtual CPU + memory. Autoscaling editions: baseline 0, scale automatically, billed per slot-second. Reservations guarantee minimum slots; idle slots shared if enabled.

### Cost Optimization (Critical)

> Prices as of 2026-12-26: https://cloud.google.com/bigquery/pricing

1. **Partitioning:** By date/timestamp. Queries scan only relevant partitions. 90%+ scan reduction. Always partition large tables.
2. **Clustering:** Sort within partitions by 4 frequently-filtered columns. Combine: partition on date, cluster on customer_id, region.
3. **SELECT only needed columns.** BigQuery is columnar -- SELECT * scans every column.
4. **Dry run:** `--dry_run` estimates bytes before execution. Use in CI/CD.
5. **Limit bytes billed:** `maximum_bytes_billed` fails queries exceeding threshold.
6. **Materialized views:** Pre-computed, auto-refreshed. Queries auto-rewrite to use them.
7. **BI Engine:** In-memory acceleration ($0.0416/GiB-hour, about $30/GiB-month) for sub-second dashboards.
8. **Batch vs streaming loads:** Batch loads from Cloud Storage are free. Stream with the Storage Write API ($0.025/GiB, first 2 TiB/month free); legacy streaming inserts cost $0.01 per 200 MiB. Always batch when latency allows.

### Storage Pricing

> Prices as of 2026-12-26: https://cloud.google.com/bigquery/pricing

- Active logical: about $0.023/GiB/month
- Long-term logical (90+ days unmodified): about $0.016/GiB/month (automatic)
- Physical (compressed) storage billing: about $0.04 active, $0.02 long-term. First 10 GiB free.

### BigQuery ML

Train models with SQL: `CREATE MODEL ... OPTIONS(model_type='logistic_reg')`
- Models: linear/logistic regression, k-means, ARIMA_PLUS, DNN, boosted trees, AutoML Tables, imported TF/ONNX.
- Inference: `ML.PREDICT()` runs in-warehouse without data export.
- Eliminates export -> train -> import pipeline for SQL teams.

### Key Features

- Federated queries: Cloud Storage, Cloud SQL, Spanner, Bigtable.
- Data Transfer Service: scheduled imports from SaaS (Google Ads, S3, Teradata).
- Lakehouse (formerly BigLake): tables and governance over data lake storage, including Apache Iceberg.
- Knowledge Catalog (formerly Dataplex Universal Catalog): metadata, lineage, and data governance.
- Analytics Hub: cross-org data sharing.
- Multi-statement ACID transactions.

---

## 2. Cloud SQL (Managed RDBMS)

### Supported Engines

MySQL (8.0, 8.4, 9.7; 5.7 legacy), PostgreSQL (up to 18), SQL Server (2017-2025). Always set `--database-version` explicitly (the gcloud default is `MYSQL_8_0`).

### Editions

- **Enterprise:** up to 96 vCPU / 640 GB RAM. 99.95% SLA (excludes maintenance).
- **Enterprise Plus:** 99.99% SLA (includes maintenance), sub-second planned maintenance, data cache (SSD), advanced DR. Maximum size depends on series (N2: 128 vCPU / 864 GB; C4D: 192 vCPU / 1,512 GB).

### Pricing

> Prices as of 2026-12-26, Enterprise edition: https://cloud.google.com/sql/pricing

- Instance: db-f1-micro (~$7.67/mo) to a 96 vCPU / 360 GiB instance (~$4,730/mo). Dedicated cores: $0.0413/vCPU-hr + $0.007/GiB-hr. Enterprise Plus (N2): $0.0537 and $0.0091.
- Storage: SSD $0.170/GB/mo, HDD $0.090/GB/mo.
- HA: doubles instance + storage cost (synchronous standby).
- Read replicas: same pricing as primary.
- Backups: $0.08/GB/month.

### Cloud SQL Auth Proxy

Secure IAM-authenticated connection without IP allowlists or SSL cert management. Runs as sidecar (great with Cloud Run, GKE).

### When Cloud SQL vs Alternatives

- vs AlloyDB: choose AlloyDB for PostgreSQL needing higher throughput, read pools, or a columnar engine.
- vs Spanner: choose Spanner for global distribution + horizontal scale.
- vs self-managed on GCE: choose Cloud SQL for managed ops. Self-managed for unsupported configs.

---

## 3. AlloyDB for PostgreSQL

> Prices as of 2026-12-26: https://cloud.google.com/alloydb/pricing

Google-built storage engine, PostgreSQL-compatible:
- Google positions it as several times faster than standard PostgreSQL for transactional and analytical work; benchmark your own workload.
- Columnar engine for analytical acceleration.
- AlloyDB AI: vector search and model calls from SQL (no extra AlloyDB charge; model usage billed separately).
- Pricing (N2 / C4A): vCPU $0.06608/hr, memory $0.0112/GiB-hr, regional storage about $0.30/GiB-month. C4 and Z3 series have their own rates.
- HA primaries run two nodes (active and standby in different zones) and bill both; a zonal (basic) primary runs one. Read pools scale to 20 nodes.

**When AlloyDB:** PostgreSQL workloads needing high performance, mixed OLTP/OLAP, or vector search.

---

## 4. Cloud Spanner (Globally Distributed Relational)

**What makes Spanner unique:** Strongly consistent, globally distributed relational database. TrueTime (GPS + atomic clocks) enables external consistency across continents. No other cloud database offers this.

### Architecture

- Processing units (PU): 1 node = 1000 PU. Below one node, size in multiples of 100 PU. Throughput per node depends on configuration; check the performance docs.
- Horizontal scaling: add nodes for linear throughput increase.
- Auto-sharding by primary key.

### Pricing

> Prices as of 2026-12-26: https://cloud.google.com/spanner/pricing

| Edition (regional, us-central1) | Node-hour | About per node-month |
|---------|-----------|----------------|
| Standard | $0.90 | $657 |
| Enterprise | $1.23 | $898 |
| Enterprise Plus | $1.71 | $1,248 |

- Multi-region configurations require Enterprise Plus and cost more per node; price the specific configuration.
- Storage: SSD about $0.30/GiB-month, HDD about $0.06/GiB-month (regional).
- CUDs: 20% (1-year), 40% (3-year). Smallest size, 100 PU, is about $66/month on Standard.

### When Spanner

- Need global strong consistency (financial transactions, inventory).
- Need 99.999% availability (five 9s, multi-region).
- Need relational model with unlimited horizontal scale.
- Can justify the cost over a single-instance database.
- **NOT for:** Small apps, cost-sensitive workloads, simple key-value.

Interfaces: GoogleSQL (richer) and PostgreSQL (compatibility mode).

---

## 5. Firestore (Document Database)

### Editions and Modes (choose at creation)

- **Standard edition:** Native or Datastore mode.
- **Enterprise edition:** adds MongoDB compatibility; create with `gcloud firestore databases create --edition=enterprise`. Billing model differs from Standard.

- **Native mode:** Real-time listeners, offline support, mobile/web SDKs. For mobile/web apps.
- **Datastore mode:** Server-side only, no real-time. For server apps, batch processing.

### Pricing (Standard edition, per operation)

> Prices as of 2026-12-26: https://cloud.google.com/firestore/pricing

- Reads: $0.03/100K
- Writes: $0.09/100K
- Deletes: $0.01/100K
- Storage: about $0.15/GiB/month

**Free tier per day:** 50K reads, 20K writes, 20K deletes, 1 GB storage.

### Key Features

- Strong consistency for all reads.
- Multi-region replication (automatic).
- TTL policies for automatic document deletion.
- Security rules (client-side access control) in Native mode.

---

## 6. Bigtable (Wide-Column NoSQL)

> Prices as of 2026-12-26: https://cloud.google.com/bigtable/pricing

- Managed HBase-compatible wide-column store.
- Single-digit millisecond latency at any scale.
- Editions: Enterprise ($0.65/node-hr, about $475/mo) and Enterprise Plus ($0.85/node-hr).
- Storage: SSD about $0.17/GiB/mo; HDD and infrequent-access tier about $0.026/GiB/mo.
- CUDs: 20% (1-year), 40% (3-year).
- Autoscaling by CPU/storage utilization.
- For: time-series, IoT telemetry, financial data, ML feature stores.
- Not for ad-hoc analytics (use BigQuery).

---

## 7. Memorystore (Managed Redis/Memcached/Valkey)

- **Valkey** (`gcloud memorystore instances create`): open-source, Redis-compatible, cluster mode enabled or disabled. Prefer for new deployments.
- **Redis Cluster:** sharded managed Redis.
- **Redis** (`gcloud redis instances`): 1-300 GB, Standard (HA) or Basic (no HA).
- **Memcached:** up to 5 TB.
- Pricing (Memorystore for Redis, falling with size): Basic $0.049 to $0.016/GiB-hr, Standard (HA) $0.064 to $0.03/GiB-hr. As of 2026-12-26: https://cloud.google.com/memorystore/redis/pricing
- For: caching, session storage, leaderboards, real-time analytics.

---

## 8. Database Decision Matrix

| Need | Choose |
|------|--------|
| Analytics warehouse | BigQuery (always) |
| Relational, managed, single-region | Cloud SQL |
| Relational, high-perf PostgreSQL | AlloyDB |
| Relational, global distribution | Spanner |
| Document, mobile/web, real-time | Firestore (Native) |
| Wide-column, time-series, IoT | Bigtable |
| In-memory cache | Memorystore |

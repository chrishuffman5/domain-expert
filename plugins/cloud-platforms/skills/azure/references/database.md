# Azure Database Reference

> Prices are US East, pay-as-you-go, checked 2026-12-26 against the Azure Retail Prices API: https://prices.azure.com/api/retail/prices. Monthly figures are the hourly rate x 730. Prices change: query the API again before quoting one.

## 1. Azure SQL Database

Fully managed SQL Server engine. Two purchasing models with very different economics.

### DTU Model

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'SQL Database': https://prices.azure.com/api/retail/prices

DTU bundles compute, memory, and IO into a single metric:

| Tier | DTUs | Storage | $/month | Use Case |
|------|------|---------|---------|----------|
| Basic | 5 | 2 GB | $4.90 | Tiny dev databases |
| Standard S0 | 10 | 250 GB | $14.72 | Light workloads |
| Standard S1 | 20 | 250 GB | $29.43 | Small production |
| Standard S3 | 100 | 1 TB | $147.19 | Moderate workloads |
| Premium P1 | 125 | 1 TB | $456 | IO-intensive, in-memory OLTP |
| Premium P4 | 500 | 1 TB | $1,825 | High concurrency, mission-critical |

Simpler but inflexible -- cannot independently scale compute vs storage. Best for steady, predictable workloads.

### vCore Model

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'SQL Database': https://prices.azure.com/api/retail/prices. Compute prices include the SQL licence except on Hyperscale, which has no licence fee.

Independent scaling of compute, storage, and memory:

| Tier | RAM/vCore | $/vCore/mo | Storage $/GB/mo | Key Feature |
|------|-----------|------------|-----------------|-------------|
| General Purpose | ~5.1 GB | ~$184 | $0.115 | Standard production |
| Business Critical | ~5.1 GB | ~$496 | $0.25 (4 TB max) | Built-in HA replicas, in-memory OLTP |
| Hyperscale | ~5.1 GB | ~$133 | $0.25 | 128 TB, fast scale, named replicas |

Reserved capacity: 1-year 35%, 3-year 55% off the compute meter. The licence part is not discounted, so a licence-included General Purpose database saves ~21% / ~33% overall. The savings plan for databases is the flexible alternative.

**Free offer:** up to 10 General Purpose serverless databases per subscription, each with 100,000 vCore-seconds, 32 GB data and 32 GB backup storage per month.

### Hyperscale

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'SQL Database': https://prices.azure.com/api/retail/prices

The most versatile tier for production:

- **128 TB** maximum database size (vs 4 TB for General Purpose). Storage grows automatically from 10 GB.
- **No SQL software licence fee** in the pricing model.
- **Fast scaling:** compute scales without moving data.
- **Rapid backup/restore:** Near-instantaneous backups. Any-size restore in minutes.
- **Named replicas:** Read-only replicas with independently sized compute. Up to 30 per database.
- Short-term backup retention 1-35 days (default 7). Point-in-time backup storage is $0.10/GB/month LRS; long-term retention is $0.025 LRS or $0.05 GRS.
- A database converted to Hyperscale can be reverse migrated to General Purpose within 45 days of conversion only; treat other moves as one-way.

### Serverless Compute

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'SQL Database': https://prices.azure.com/api/retail/prices

Available in General Purpose and Hyperscale tiers:

- **Auto-pause:** Pauses after configurable inactivity (General Purpose: minimum 15 minutes, default 60; Hyperscale auto-pause is preview, minimum 60). Pay only for storage while paused (~$0.115/GB/mo for GP).
- **Auto-resume:** First connection triggers resume. Cold start 30-60 seconds.
- **Auto-scale:** vCores scale between min (0.5) and max based on workload.
- $0.52 per vCore-hour on General Purpose, about twice the provisioned rate, but you pay only for active seconds.

**Break-even:** Serverless is cheaper when database is active less than about 48% of the time at the same vCore count. Always start with serverless for dev/test/staging. Azure Hybrid Benefit does not apply to serverless.

### Elastic Pools

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'SQL Database': https://prices.azure.com/api/retail/prices

Share resources across multiple databases:

- DTU or vCore pools. Each database bursts to pool maximum.
- **Sweet spot:** 10+ databases with staggered peaks.
- Cost example: 20 databases each needing S2 (50 DTU) = $1,472/mo. If peak concurrency is 5 databases, a 200 eDTU Standard pool = ~$441/mo. Savings: 70%.
- Hyperscale elastic pools: up to 25 databases and 100 TB per pool. Good for SaaS per-tenant databases.

### Managed Instance

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'SQL Managed Instance': https://prices.azure.com/api/retail/prices

Near-100% SQL Server compatibility in a managed PaaS:

- **VNet-native**, cross-database queries, SQL Agent, CLR, linked servers, Service Broker.
- Pricing starts at ~$736/mo (4 vCores GP, licence included). Business Critical 8 vCores ~$3,968/mo.
- Use only when you need SQL Server features not in Azure SQL Database. Baseline cost is significantly higher.

### Azure SQL Cost Optimization

| Strategy | Savings | When |
|---|---|---|
| Serverless auto-pause (dev/test) | 50-80% | All non-production databases |
| Reserved capacity 1-year | 35% of compute (~21% with licence) | Stable production |
| Reserved capacity 3-year | 55% of compute (~33% with licence) | Long-term committed workloads |
| Azure Hybrid Benefit (SQL Server) | 30% or more | SQL Server licences with Software Assurance; vCore provisioned only |
| Elastic Pools | 50-80% | SaaS with 10+ variable-load databases |
| Hyperscale named replicas | Variable | Read-scale with independently sized compute |
| Right-size vCores | Variable | Avg CPU <30% over 14 days |

**Monitoring:** `sys.dm_db_resource_stats` (15-second granularity), `cpu_percent`/`dtu_consumption_percent` metrics. Alert at 80%.

---

## 2. Cosmos DB

Globally distributed database with guaranteed single-digit millisecond latency. For MongoDB-compatible cluster workloads, also evaluate **Azure DocumentDB**, a separate service.

### Request Unit (RU) Model

All operations measured in Request Units. 1 RU = read a single 1 KB item by ID + partition key.

| Operation | Approximate RU Cost |
|-----------|-------------------|
| Point read (1 KB) | 1 RU |
| Point read (8 KB) | ~4 RU |
| Write (1 KB) | ~6 RU |
| Write (8 KB) | ~24 RU |
| Query returning 5 items (1 KB, indexed) | ~3-5 RU |
| Cross-partition query | 3-10x single-partition |

### Capacity Modes

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Cosmos DB': https://prices.azure.com/api/retail/prices

| Mode | Min RU/s | $/100 RU/s/hr | Reserved 1yr | Use Case |
|------|----------|---------------|-------------|----------|
| **Provisioned** | 400 | $0.008 | $0.0064 (20% off) | Predictable, sustained |
| **Autoscale** | 10% of max | $0.012 | $0.0096 (20% off) | Variable with known peaks |
| **Serverless** | N/A | $0.25/M RUs | Not available | Dev/test, low/intermittent |

Cost example (10,000 RU/s sustained):
- Provisioned: $584/mo
- Provisioned + 1-year reserved: ~$467/mo (3-year saves 30%)
- Autoscale (max 10K, 60% avg utilization): ~$525/mo

### Global Distribution

- Each additional region multiplies RU/s cost. 3-region = 3x cost.
- **Multi-region write:** Each region accepts writes. Last-writer-wins conflict resolution.
- **Single-region write + multi-region read:** Cheaper. Reads scale with replicas.

### Consistency Levels

| Level | Read Cost | Guarantee |
|-------|----------|-----------|
| Strong | 2x RU | Linearizability (latest write) |
| Bounded Staleness | 2x RU | Reads lag by at most K versions or T time |
| Session | 1x RU | Read-your-own-writes (default, correct for 90%+ apps) |
| Consistent Prefix | 1x RU | No out-of-order reads |
| Eventual | 1x RU | No ordering guarantees |

Strong consistency doubles read RU cost and is not available with multiple write regions. It is blocked by default when regions span more than 5,000 miles (8,000 km). Use only for financial/legal requirements.

### Partition Key Selection

The most critical design decision. Bad keys cannot be fixed without migration.

**Good keys:** High cardinality (`userId`, `deviceId`, `orderId`), even distribution, included in most queries.

**Bad keys:** Low cardinality (status codes, booleans), hot partitions (timestamps, sequential IDs), keys not in queries.

Hierarchical partition keys (`/tenantId/userId`) help multi-tenant scenarios exceeding the 20 GB logical partition limit.

### Change Feed

Ordered, persistent log of inserts and updates:
- Powers event-driven architectures -- trigger Functions, stream to Event Hubs, maintain materialized views.
- Does not capture deletes by default. Use soft-delete or "all versions and deletes" mode.

### Cosmos DB vs Azure SQL

| Factor | Cosmos DB | Azure SQL |
|--------|----------|-----------|
| Scale | >10K transactions/sec, global | Moderate, single-region |
| Data model | Schema-flexible, document/graph | Relational, complex joins |
| Consistency | Tunable, eventual acceptable | Strong required |
| Latency | <10ms p99 globally | <10ms single region |
| Cost at scale | Predictable via RU/s | Can be cheaper for moderate workloads |

---

## 3. Azure Managed Redis

Use Azure Managed Redis (Redis Enterprise software) for all new caches. As of December 2026, Azure Cache for Redis is retiring:

| Azure Cache for Redis tier | New caches | Retires |
|---|---|---|
| Enterprise, Enterprise Flash | Blocked since 2026-04-01 | 2027-03-31 |
| Basic, Standard, Premium (public cloud) | Blocked for new customers since 2026-04-01; existing customers may still create | 2028-09-30 |

An existing customer is a tenant that had a cache before 2026-04-01. Azure Government and 21Vianet have no creation block before retirement.

### Tiers

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Redis Cache': https://prices.azure.com/api/retail/prices (rates below are per instance; high availability runs two)

| Tier | Size (GB) | Memory:vCPU | Use Case |
|------|-----------|-------------|----------|
| Memory Optimized | 12-1,920 | 8:1 | Large data sets, moderate throughput |
| Balanced | 0.5-960 | 4:1 | General purpose; smallest sizes (B0, B1) |
| Compute Optimized | 3-720 | 2:1 | High throughput and connection counts |
| Flash Optimized | 250-4,500 | RAM + NVMe | Very large caches at lower cost per GB |

Per-instance rates: B0 $0.016/hr (~$12/mo), B1 $0.032, B3 $0.065, B5 $0.156, B10 $0.315, M10 $0.216, M20 $0.431, X3 $0.219, X5 $0.291.

Some of the largest sizes are in preview. Redis 7.4 is the default (8.2 in preview).

- JSON is available in all tiers; Search, Bloom and TimeSeries are not available on Flash Optimized.
- Active geo-replication is not available on Flash Optimized, B0 or B1.
- Enable high availability for production.

### Migrating

- Check client clustering support before moving: a non-clustered Azure Cache for Redis app may need the non-clustered policy (not on Flash Optimized).
- Plan the endpoint, authentication and SKU change; start from the migration guide.
- Price each target SKU on the pricing page; tier names and sizes do not map one-to-one.

### Monitoring for Right-Sizing

- `cachehits`/`cachemisses`: Target >95% hit ratio.
- Used memory, connected clients and server load: size down when consistently low, scale up when server load is consistently >80%.
- Cache only hot data with appropriate TTLs.

Sources: https://learn.microsoft.com/en-us/azure/azure-cache-for-redis/cache-whats-new, https://learn.microsoft.com/en-us/azure/redis/overview

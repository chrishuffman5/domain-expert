# Azure Data Platform Reference

> Prices are US East, pay-as-you-go, checked 2026-12-26 against the Azure Retail Prices API: https://prices.azure.com/api/retail/prices. Monthly figures are the hourly rate x 730. Prices change: query the API again before quoting one.

## 1. Azure Data Factory

Cloud ETL/ELT orchestration with 100+ connectors. Data Factory in Microsoft Fabric is the next generation: start new data integration there; existing ADF workloads can upgrade.

### Pricing Components

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Data Factory v2': https://prices.azure.com/api/retail/prices

| Component | Unit | Cost |
|-----------|------|------|
| Activity/pipeline runs | Per 1,000 | $1.00 ($1.50 on self-hosted IR) |
| Data movement (Azure IR) | Per DIU-hour | $0.25 |
| Data movement (Self-hosted IR) | Per hour | $0.10 |
| Mapping Data Flow | Per vCore-hour | $0.273 (General Purpose) |
| Data Flow debug | Per vCore-hour | $0.273 (8-core min = $2.19/hr) |

### Integration Runtimes

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Data Factory v2': https://prices.azure.com/api/retail/prices

- **Azure IR:** Managed compute. Auto-resolving or fixed region. Cloud-to-cloud.
- **Self-Hosted IR:** On your machine/VM. Required for on-prem data, private networks. No ADF compute charge (you pay for the VM).
- **Azure-SSIS IR:** Managed SSIS for legacy packages. ~$0.68/hr for a Standard D2 v3 node (2 vCores).

### Mapping Data Flows vs Copy Activity

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Data Factory v2': https://prices.azure.com/api/retail/prices

- **Copy Activity:** Move data as-is. DIU-based pricing. No transformation.
- **Mapping Data Flows:** Spark-based visual transforms. $0.273/vCore-hour (min 8 cores = $2.19/hr).
- Use Copy for extract-load. Use Data Flows only for transformation logic. For sustained complex transforms, Synapse Spark or Databricks is often cheaper.

### Data Factory vs Synapse Pipelines

Synapse Pipelines = same ADF engine inside a Synapse workspace. If you already have Synapse, use its pipelines. Standalone ADF is better without Synapse analytics.

---

## 2. Synapse Analytics

Unified analytics: SQL warehousing, Spark processing, and data integration. For new warehousing, start with **Microsoft Fabric Data Warehouse**; dedicated SQL pool workloads can upgrade to Fabric with the Migration Assistant.

### Components and Pricing

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Synapse Analytics': https://prices.azure.com/api/retail/prices

| Component | Model | Cost | Auto-pause |
|-----------|-------|------|------------|
| Dedicated SQL Pool | DWU-hours | $1.51/hr per 100 DWU (DW100c) | Manual only |
| Serverless SQL Pool | Per TB scanned | $5.00/TB | Always on (per-query) |
| Spark Pool | vCore-hours | $0.138/vCore-hr (memory optimized) | Yes (5-min default) |

### Dedicated SQL Pools

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Synapse Analytics': https://prices.azure.com/api/retail/prices

- DWU bundles compute, memory, IO. Range: DW100c to DW30000c.
- Scale up/down in ~5 minutes. Pause when not in use -- pay only storage ($23/TB/month).
- Cost example: DW1000c x 12 hrs/day x 22 days = ~$3,986/mo against ~$11,023 running 24/7, a saving of ~64%.

### Serverless SQL Pool

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Synapse Analytics': https://prices.azure.com/api/retail/prices

- Query Parquet, CSV, JSON, Delta Lake in Data Lake Gen2 directly.
- $5/TB scanned.
- **Cost optimization:** Store data in Parquet with proper partitioning. Reduces scanned data by 90-99% vs CSV.

### Spark Pools

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Synapse Analytics': https://prices.azure.com/api/retail/prices

- Auto-pause (default 5 min idle), auto-scale. Delta Lake built-in.
- Use the Spark 3.5 runtime: 3.4 support ended 2026-03-31.
- $0.138/vCore-hour (memory optimized). Medium node (8 vCores) = $1.10/hr.

### Synapse vs Databricks

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Synapse Analytics', 'Azure Databricks': https://prices.azure.com/api/retail/prices

| Factor | Synapse | Databricks |
|--------|---------|------------|
| Primary workload | SQL analytics, BI | Data engineering, ML, streaming |
| Integration | Tight Azure (Power BI, ADF) | Multi-cloud, open ecosystem |
| ML/AI | Basic (SparkML) | MLflow, Feature Store, Model Serving |
| Spark cost | $0.138/vCore-hr (auto-pause) | Premium tier: $0.30/DBU Jobs, $0.55 All-purpose, $0.70 Serverless SQL; classic compute adds the VM charge |

Synapse for existing estates (Fabric for new SQL analytics). Databricks for data engineering, ML, and multi-cloud.

---

## 3. Event Hubs (Streaming Ingestion)

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Event Hubs': https://prices.azure.com/api/retail/prices

High-throughput real-time event streaming:

| Tier | Unit | $/unit/hr | Throughput | Max Partitions |
|------|------|-----------|------------|----------------|
| Basic | TU | $0.015 | 1 TU, 1 consumer group | 32 |
| Standard | TU | $0.030 | 1-40 TU, 20 consumer groups, 7-day retention | 32 |
| Premium | PU | $1.027 | 1-16 PU (~5-10 TU/PU) | 100 |
| Dedicated | CU | ~$6.849 | 1+ CU, unlimited | 1024 |

1 TU = ingress 1 MB/s or 1,000 events/s; egress 2 MB/s or 4,096 events/s. Maximum retention: Basic 1 day, Standard 7, Premium and Dedicated 90.

**Capture:** Auto-write to Blob/ADLS in Avro (billed per hour on Standard, $0.10/hr; included in Premium and Dedicated). Zero-code streaming-to-lake.

**Kafka compatibility:** Standard+ exposes Kafka endpoint. Existing producers/consumers connect without code changes.

---

## 4. Service Bus (Enterprise Messaging)

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Service Bus': https://prices.azure.com/api/retail/prices

| Feature | Basic | Standard | Premium |
|---------|-------|----------|---------|
| Queues | Yes | Yes | Yes |
| Topics/Subscriptions | No | Yes | Yes |
| Sessions (FIFO) | No | Yes | Yes |
| Transactions | No | Yes | Yes |
| Duplicate detection | No | Yes | Yes |
| Max message size | 256 KB | 256 KB | 100 MB (AMQP; 1 MB over HTTP or per batch) |
| Pricing | $0.05/M ops | ~$10/mo base incl. 13M ops, then $0.80/M | $0.9275/MU/hr (~$677/mo) |

Key vs Event Hubs:
- **Service Bus:** Message locking, completion, scheduling, dead-lettering, duplicate detection.
- **Event Hubs:** Partitioned log; consumer groups track offsets and replay events (1-90 day retention).

---

## 5. Event Grid (Event Routing)

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Event Grid': https://prices.azure.com/api/retail/prices

Lightweight pub/sub for reactive architectures. Two tiers: **Basic** (push delivery; custom, system and partner topics, domains) and **Standard** (namespaces with MQTT broker, pull delivery, push to Event Hubs, up to 7-day retention).

- $0.60/million events (first 100K/month free).
- Sub-second delivery. At-least-once.
- Sources: Azure services, custom topics, partner events.
- Handlers: Functions, Logic Apps, Webhooks, Event Hubs, Service Bus, Storage Queues.

---

## 6. Messaging Selection Matrix

| Scenario | Service |
|----------|---------|
| IoT telemetry (millions/sec) | Event Hubs |
| Log aggregation, streaming analytics | Event Hubs |
| Order processing with FIFO | Service Bus Standard/Premium (sessions) |
| Microservice async communication | Service Bus (topics) |
| React to Azure resource changes | Event Grid |
| Blob upload triggers pipeline | Event Grid -> Function/Event Hub |
| Real-time dashboards | Event Hubs -> Stream Analytics/Spark |

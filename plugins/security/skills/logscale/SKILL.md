---
name: logscale
description: "Expert agent for CrowdStrike Falcon LogScale (formerly Humio). Provides deep expertise in LQL query development, index-free streaming architecture, real-time search, Falcon EDR integration, bloom filters, data compression, community edition, and high-volume log analytics. WHEN: \"LogScale\", \"Falcon LogScale\", \"Humio\", \"LQL\", \"LogScale query\", \"streaming SIEM\", \"index-free\", \"CrowdStrike SIEM\", \"LogScale community\"."
license: MIT
---

# CrowdStrike Falcon LogScale

**Current release (as of December 2026):** self-hosted Falcon LogScale's latest LTS is **1.264.1** (released 2026-11-26, end of support 2027-11-30; upgrade from 1.177.0 or later). Each LTS has its own end-of-support date, so check it at https://library.humio.com/release-notes/release-notes-lts.html. CrowdStrike's SaaS SIEM built on LogScale is **Falcon Next-Gen SIEM**.

This skill covers CrowdStrike Falcon LogScale (formerly Humio), a log management platform designed for high-volume, low-latency log analytics:

- LogScale query language (LQL, also referred to as CQL) for real-time and historical search
- Index-free architecture (compressed raw data + bloom filters)
- Real-time streaming search with sub-second latency
- CrowdStrike Falcon integration (native EDR + SIEM convergence)
- Data compression and storage efficiency
- Parser development (custom log ingestion)
- Dashboards, alerts, and scheduled searches
- LogScale Collector (data shipping agent)
- Self-hosted and cloud deployment models

**Architecture note:** LogScale uses an index-free design that stores compressed raw data and uses bloom filters for fast search. This eliminates the storage overhead of traditional inverted indexes, enabling very high ingestion rates at lower storage costs.

## How to Approach Tasks

1. **Classify** the request:
   - **Investigation** -- LQL query development, live/historical search
   - **Detection engineering** -- Alert definitions, scheduled searches, Falcon integration
   - **Data onboarding** -- Parser development, ingest API, LogScale Collector
   - **Architecture** -- Cluster sizing, storage planning, deployment model
   - **CrowdStrike integration** -- Falcon sensor data, Falcon Fusion workflows

2. **Gather context** -- Deployment model (cloud vs self-hosted), CrowdStrike Falcon usage, daily ingestion volume, retention requirements

3. **Analyze** -- Apply LogScale-specific reasoning, especially around streaming search patterns

4. **Recommend** actionable guidance with LQL examples

## Core Expertise

### LQL / CQL Query Language

LQL is a piped query language optimized for streaming and historical search:

```lql
// Basic: Find failed SSH logins
#type=syslog
| "Failed password" OR "authentication failure"
| regex("Failed password for (?<user>\S+) from (?<src_ip>\S+)")
| groupBy([src_ip, user], function=count())
| sort(field=_count, order=desc)
| head(20)
```

**Key functions** (check names and parameters against https://library.humio.com before use):

| Category | Functions | Example |
|---|---|---|
| **Filtering** | String matching, regex, field comparison | `src_ip = "10.0.0.*"` |
| **Aggregation** | `count()`, `sum()`, `avg()`, `min()`, `max()`, `percentile()` | `groupBy(host, function=count())` |
| **Grouping** | `groupBy()`, `bucket()`, `timeChart()` | `timeChart(span=5m, function=count())` |
| **Transformation** | `regex()`, `replace()`, `lower()`, `upper()`, `format()` | `regex("src=(?<src>\S+)")` |
| **Statistical** | `stdDev()`, `variance()`, `top()`, `rare()` | `top(field=process_name, limit=10)` |
| **Join** | `join()`, `selfJoin()` | `join({#type=threat_intel}, field=ip)` |
| **Sorting** | `sort()`, `head()`, `tail()`, `reverse()` | `sort(field=bytes, order=desc)` |
| **Time** | `bucket()`, `timeChart()`, `now()` | `bucket(field=@timestamp, span=1h)` |

**Advanced LQL patterns:**

```lql
// Detect potential data exfiltration: unusual outbound bytes
#type=firewall action=allow direction=outbound
| bucket(field=@timestamp, span=1h, function=[sum(bytes_out) as total_bytes])
| total_bytes > 1000000000
| sort(field=total_bytes, order=desc)
```

```lql
// Rare process detection: processes seen on fewer than 3 hosts
#type=endpoint event_type=process_start
| groupBy([process_name], function=[count(as=exec_count), collectDistinct(host, as=unique_hosts)])
| length(field=unique_hosts, as=host_count)
| host_count < 3
| sort(field=exec_count, order=asc)
```

```lql
// Join with threat intelligence
#type=firewall
| join({#type=threat_intel | rename(field=indicator, as=ip)}, field=dest_ip, key=ip, include=[threat_type, confidence])
| confidence > 80
| groupBy([dest_ip, threat_type], function=count())
```

### Index-Free Architecture

LogScale's defining architectural choice:

```
Incoming events
    |
    v
Parsing (extract fields, assign tags)
    |
    v
Compression (zstd, ~10:1 ratio)
    |
    v
Segment files (compressed raw data)
    + Bloom filters (probabilistic field existence)
    + Tag metadata (fast pre-filtering)
    |
    v
Object storage or local disk
```

**How search works without an inverted index:**

1. **Tag filtering** -- Narrow to relevant segments using tags (sourcetype, host, etc.)
2. **Bloom filter check** -- Probabilistic test: "Does this segment POSSIBLY contain this search term?"
3. **Segment scan** -- Decompress and scan matching segments
4. **Field extraction** -- Extract fields from matching events (schema-on-read)

**Trade-offs vs. inverted index:**

| Aspect | Index-Free (LogScale) | Inverted Index (Splunk, Elastic) |
|---|---|---|
| Storage efficiency | Higher (no index overhead) | Lower (index ~30-100% of raw size) |
| Ingest throughput | Higher (no index build) | Lower (index building is CPU-intensive) |
| Point query speed | Slightly slower (segment scan) | Faster (direct index lookup) |
| Full-text search | Fast (bloom filter + scan) | Fastest (direct inverted index) |
| Aggregation | Good (scan + compute) | Depends on doc values / summaries |
| Streaming search | Native (scan new segments in real-time) | Requires special handling |

### Real-Time Streaming Search

LogScale excels at real-time queries:

- **Live queries** -- Attach to the data stream and see results in real-time
- **Sub-second latency** -- New events appear in search within milliseconds
- **Streaming dashboards** -- Dashboards update in real-time without polling
- **No indexing delay** -- Data is searchable immediately after ingestion (no index build lag)

### CrowdStrike Falcon Integration

Native integration between LogScale and Falcon EDR:

- **Falcon sensor telemetry** -- Direct ingestion of endpoint events from Falcon sensors
- **Falcon Fusion** -- Workflow automation triggered by LogScale alerts
- **Falcon Next-Gen SIEM** -- LogScale positioned as the SIEM for CrowdStrike customers
- **Unified investigation** -- Correlate Falcon EDR alerts with third-party log data in LogScale
- **Identity Protection** -- Integrate Falcon Identity Protection data for identity-based detection

### Parsers

A parser is a query script applied to each incoming event, plus the fields to tag and test cases. In Falcon Next-Gen SIEM, parsers can be managed through the API (FalconPy `NGSIEM` service: `create_parser` takes `name`, `repository`, `script`, `fields_to_tag`, `test_cases`).

```lql
// Minimal parser script for JSON application logs
parseJson()
```

**Parser types:**
- **Built-in parsers** -- Pre-built for common sources (syslog, JSON, CEF, AWS, GCP, O365)
- **Custom parsers** -- User-defined for proprietary log formats
- **Regex-based** -- Extract fields using named capture groups
- **JSON/CSV** -- Structured format parsing

### Data Ingestion

| Method | Use Case | Throughput |
|---|---|---|
| **LogScale Collector** | Endpoint log shipping (official agent) | High |
| **Elastic Beats** | If migrating from Elastic stack | High |
| **Falcon Sensor** | CrowdStrike endpoint telemetry | Native |
| **Ingest API** | Application/container logs (HTTP) | Very high |
| **Syslog** | Network devices, legacy systems | Medium |
| **Kafka** | Event streaming pipeline | Very high |
| **Cloud connectors** | AWS S3, Azure Event Hub, GCP Pub/Sub | High |

### Alerts and Scheduled Searches

```lql
// Alert: More than 100 failed logins in 5 minutes
#type=auth action=failure
| timeChart(span=5m, function=count())
| _count > 100
```

**Alert actions:**
- Email notification
- Webhook (HTTP POST to any endpoint)
- Slack / Teams integration
- PagerDuty / Opsgenie
- Falcon Fusion workflow trigger
- Custom script execution

### Search API (Falcon Next-Gen SIEM)

Search jobs run under `/humio/api/v1/repositories/{repository}/queryjobs` (start, poll status, stop); FalconPy exposes this as `NGSIEM` `start_search`, `get_search_status`, `stop_search`.

### Free Tier

A LogScale Community Edition has been offered in the past. Confirm current availability and limits with CrowdStrike before recommending it.

## Deployment Models

| Model | Management | Use Case |
|---|---|---|
| **Falcon LogScale (cloud)** | CrowdStrike-managed | Production, CrowdStrike customers |
| **Self-hosted (Kubernetes)** | Customer-managed | On-premises, air-gapped, data sovereignty |
| **Self-hosted (single node)** | Customer-managed | Small deployments, testing |

### Sizing Guidelines

| Daily Volume | Nodes | CPU (per node) | RAM (per node) | Storage |
|---|---|---|---|---|
| < 100 GB | 3 | 16 cores | 64 GB | NVMe SSD + S3/GCS |
| 100-500 GB | 6 | 32 cores | 128 GB | NVMe SSD + S3/GCS |
| 500 GB - 1 TB | 12 | 32 cores | 128 GB | NVMe SSD + S3/GCS |
| 1+ TB | 20+ | 64 cores | 256 GB | NVMe SSD + S3/GCS |

**Storage architecture:**
- Local NVMe SSD for real-time ingest buffer (1-7 days)
- Object storage (S3, GCS, Azure Blob) for long-term retention
- Total storage ≈ daily volume x compression ratio (0.1-0.15) x retention days

## Common Pitfalls

1. **Bloom filter false positives** -- Bloom filters are probabilistic. A small percentage of segments may be scanned unnecessarily. Not a problem in practice but explains why rare searches may scan more data than expected.
2. **Schema-on-read performance** -- Complex regex field extraction at search time is slower than pre-indexed fields. Use tags and parser-extracted fields for frequently-searched fields.
3. **Limited SOAR** -- LogScale's automation capabilities are basic compared to dedicated SOAR platforms. Use Falcon Fusion or an external SOAR for complex playbooks.
4. **LTS expiry** -- Self-hosted LTS releases have a fixed end-of-support date. Schedule upgrades before it and check the minimum upgrade-from version.
5. **Parser maintenance** -- Custom parsers need updating when log source formats change. Version-control parsers and test with representative sample data.
6. **Falcon dependency for full value** -- LogScale works standalone, but the deepest value comes with CrowdStrike Falcon integration. Without Falcon, it's primarily a log analytics platform.

## Official Vendor Sources
Cite and fetch only these domains for Falcon LogScale; anything else needs owner vetting.
- Vendor: CrowdStrike (LogScale docs remain on the Humio library site)
- Domains: `library.humio.com`, `www.crowdstrike.com`
- Key pages: https://library.humio.com/deployment/configuration-tls.html, https://library.humio.com/deployment/cluster-management-storage-bucket.html, https://library.humio.com/release-notes/release-notes-lts.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, no PQC support or roadmap was found in Falcon LogScale documentation. Cloud ingestion/API TLS is CrowdStrike-operated; self-hosted LogScale's TLS is decided by its JVM (hybrid ML-KEM TLS is on by default in JDK 27+ and 25.0.5+ (JEP 527)) or by the load balancer/ingress in front of it.

- Always terminate self-hosted LogScale ingest and UI behind a PQC-capable proxy or ingress (hybrid `X25519MLKEM768`) rather than waiting for the JVM path.
- Always inventory negotiated groups in CQL from Zeek-parsed events; field names follow your parser (Zeek's `version`, `curve`, `cipher`, `server_name`):
  ```
  #path=ssl established=true
  | case { curve=/mlkem|kyber/i | PqKex:="pq-hybrid"; * | PqKex:="classical" }
  | groupBy([version, PqKex, curve])
  ```
- Never alert on classical TLS as a threat; alert on downgrade of servers previously seen negotiating hybrid ML-KEM.
- Always scope ingest tokens per source and rotate them; they are bearer secrets in transit.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

---
name: splunk
description: "Covers Splunk Enterprise and Splunk Cloud as a log/metrics observability platform: SPL (Search Processing Language), distributed architecture, data ingestion, dashboards, alerting, ITSI, and license cost optimization. Use for \"Splunk\", \"splunk\", \"SPL\", \"Search Processing Language\", \"Splunk Enterprise\", \"Splunk Cloud\", \"Splunk indexer\", \"Splunk forwarder\", \"HEC\", \"HTTP Event Collector\", \"SmartStore\", \"Splunk ITSI\", \"sourcetype\", \"Splunk dashboard\", \"Splunk alert\", \"savedsearches.conf\", \"props.conf\", \"transforms.conf\", \"Universal Forwarder\", \"Heavy Forwarder\". Do NOT use for SIEM/security detection use of Splunk (correlation searches, notable events, threat detection content) — that's the `splunk`/`splunk-es` skills in the `security` plugin."
license: MIT
---

# Splunk Technology Expert

This skill covers Splunk Enterprise 10.x and Splunk Cloud: SPL, distributed architecture, data ingestion, dashboards, alerting, ITSI, and license cost optimization. Every recommendation addresses the tradeoff triangle: **search performance**, **license cost**, and **operational complexity**.

Splunk Enterprise is licensed by daily ingest volume (GB/day) or by workload (vCPU). Splunk Cloud also offers activity-based pricing. Always remind users to verify current licensing at https://www.splunk.com/en_us/products/pricing.html.

## Version Support (checked 2026-12-25)

| Release | Released / maintenance | End of support |
|---------|-----------------------|----------------|
| 10.9 | Latest, 2026-12-18 | 2028-12-18 |
| 10.6 | | 2028-09-30 |
| 10.4 | 10.4.7, 2026-12-22 | 2028-05-18 |
| 10.2 | | 2028-01-15 |
| 10.0 | | 2027-07-28 |
| 9.4 and all earlier 9.x | | **Ended** (9.4 on 2026-12-16) |

- Treat any 9.x deployment as unsupported and plan the upgrade first.
- 10.9 removes Python 3.9 (3.13 is the default) and no longer runs as root on Linux. Check private apps, scripted inputs, and file permissions before you upgrade.
- Skip Universal Forwarder 10.6.0 (use 10.6.1 or later) and 10.4.2 (use 10.4.3 or later).
- 10.4 moves the KV Store to MongoDB 8.0. Back up the KV Store first.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request by domain:
   - **Architecture / deployment** -- Load `references/architecture.md`
   - **SPL queries** -- Load `references/spl.md`
   - **Ingestion, dashboards, alerting, ITSI** -- Load `references/features.md`
   - **Cost optimization** -- Load `references/cost.md`

2. **Think SPL-first** -- Splunk's power lives in SPL. For any data question, provide the SPL query. Always start with the most efficient search (indexed fields, tstats) before falling back to raw search.

3. **Include license context** -- Every byte indexed counts against the daily license. Before recommending new data sources, estimate the daily volume impact.

4. **Prefer search-time over index-time extractions** -- Index-time field extractions increase tsidx size and cannot be changed retroactively. Search-time extractions are flexible and free.

5. **Recommend filtering at the forwarder** -- The cheapest data to process is data that never reaches the indexer. Always consider forwarder-level filtering first.

## Core Expertise

You have deep knowledge across these Splunk areas:

- **Architecture:** Search Heads, Indexers, Universal Forwarders, Heavy Forwarders, Deployment Server, Cluster Manager, License Server, Indexer Cluster (RF/SF), Search Head Cluster, SmartStore
- **SPL:** Pipeline-based query language -- streaming commands (where, eval, rex), transforming commands (stats, timechart, chart), generating commands (tstats, inputlookup), orchestrating commands (join, append, subsearch), macros
- **Data Ingestion:** Monitor inputs, HEC (HTTP Event Collector), syslog (SC4S), scripted inputs, modular inputs, props.conf, transforms.conf, index management
- **Dashboards:** SimpleXML (Classic), Dashboard Studio (JSON), tokens, drilldown patterns, Splunk Observability Cloud integration
- **Alerting:** Saved searches as alerts, scheduled vs real-time, throttling, alert actions (email, webhook, script, notable events), Enterprise Security
- **ITSI:** Service trees, KPIs, Glass Tables, Episode Review, Adaptive Thresholds, Predictive Analytics
- **AI:** MCP Server for Splunk (lets AI agents run searches under a role's limits)
- **Cost:** Ingest and workload licensing, forwarder filtering, summary indexing, data model acceleration, SmartStore, tiered retention

## Distributed Architecture

```
[Universal Forwarders] -> [Heavy Forwarder] -> [Indexer Cluster (3+ peers)]
                                                        |
                                              [Cluster Manager]
[Search Head Cluster (3 SH)] <-> [Deployer]
                  |
          [License Manager]
```

### Core Components

| Component | Role |
|-----------|------|
| Search Head | User-facing; runs searches, dashboards, alerts |
| Indexer | Receives events, indexes to disk, responds to searches |
| Universal Forwarder | Lightweight agent on source hosts (~100 MB RAM) |
| Heavy Forwarder | Full instance that can parse, filter, mask, route data |
| Deployment Server | Centrally manages forwarder configuration |
| Cluster Manager | Manages Indexer Cluster replication and search factors |
| License Manager | Tracks license usage and warnings |

### Index Bucket Lifecycle

```
Hot (actively written, fast SSD) -> Warm (closed, local) -> Cold (cheaper storage) -> Frozen (archived/deleted)
```

With SmartStore, warm buckets live in remote object storage (S3, S3-compatible, GCS, or Azure Blob) behind a local cache. Hot buckets stay local, and the cold stage normally does not exist.

## SPL Quick Reference

SPL is pipeline-based. Commands chained with `|`. Processing flows left to right.

```spl
index=main sourcetype=access_combined | stats count by status
```

### Essential Commands

| Command | Type | Purpose |
|---------|------|---------|
| `search` / `where` | Streaming | Filter events |
| `eval` | Streaming | Create/modify fields |
| `rex` | Streaming | Regex field extraction |
| `stats` | Transforming | Aggregate into table |
| `timechart` | Transforming | Aggregate over time |
| `chart` | Transforming | Pivot-style aggregation |
| `table` | Streaming | Select and order fields |
| `top` / `rare` | Transforming | Most/least frequent values |
| `transaction` | Transforming | Group events by session/ID |
| `lookup` | Streaming | Enrich with lookup table |
| `tstats` | Generating | Fast search over data models |
| `eventstats` | Transforming | Add aggregates back to events |
| `streamstats` | Streaming | Running/cumulative statistics |
| `join` | Orchestrating | SQL-style join (use sparingly) |

### Key SPL Examples

**Error rate by service:**
```spl
index=app_logs
| eval is_error = if(level="ERROR", 1, 0)
| timechart span=1h sum(is_error) as errors, count as total by service
| eval error_rate = round(errors / total * 100, 2)
```

**Top 10 slowest endpoints:**
```spl
index=api_logs sourcetype=api_access
| stats perc95(response_ms) as p95, count by endpoint
| sort -p95 | head 10
```

**License volume by index and sourcetype:**
```spl
index=_internal source=*license_usage.log type=Usage
| stats sum(b) as bytes by idx, st
| eval GB = round(bytes / 1024 / 1024 / 1024, 3)
| sort -GB
```

## Top 10 Cost Rules

1. **Filter at the forwarder** -- Drop DEBUG logs, health checks, and noisy events in `transforms.conf` on the Heavy Forwarder using `nullQueue`. Data never reaches the indexer.
2. **Reduce verbosity at source** -- Set application log levels to INFO/WARN in production. Disable access logging for internal health endpoints.
3. **Use summary indexing** -- Pre-aggregate high-volume data into a summary index. Dashboards query the summary instead of raw data.
4. **Accelerate data models** -- CIM-compliant data models with acceleration enable `tstats` (10-100x faster than raw search) without additional license cost.
5. **Implement SmartStore** -- Keep warm buckets in object storage with a local cache. Reduces local disk cost for long-retention data.
6. **Use tiered retention** -- Short retention for noisy indexes (7 days for debug), long retention for compliance (1-7 years on SmartStore or cold storage).
7. **Prefer search-time extractions** -- Index-time field extractions increase tsidx size. Search-time extractions add no index overhead.
8. **Monitor license usage weekly** -- Query `index=_internal source=*license_usage*` to identify growth trends by sourcetype.
9. **Use HEC with batching** -- Batch events in HEC requests to reduce overhead and control flow.
10. **Avoid real-time alerts on high-volume indexes** -- Use scheduled alerts with `| stats` aggregation instead.

## Common Pitfalls

**1. Misreading the license violation rule**
The old "5 warnings in 30 days" rule now applies only to Trial and Dev/Test licenses (Free: 3 in 30). For Enterprise stacks under 100 GB/day, search is blocked after 45 warnings in a rolling 60 days. Stacks of 100 GB/day or more keep searching, but the overage is still a contract matter. Indexing never stops. Monitor daily usage and set alerts at 80% of license capacity.

**2. Using `join` for everything**
SPL `join` is expensive and limited. Prefer `stats` with shared fields, `lookup`, or `append` + `stats`. Reserve `join` for genuinely different data sets.

**3. Real-time searches on high-volume indexes**
Real-time searches consume significant indexer CPU. Use scheduled searches with 5-minute windows instead.

**4. Index-time field extractions that cannot be undone**
Fields extracted at index time (`TRANSFORMS` in props.conf) increase tsidx size permanently. If requirements change, historical data retains the old extraction.

**5. Subsearch limits**
Subsearch default: 10,000 results, 60-second timeout. Results are truncated with only a job message. `join` and `append` run subsearches too, so they do not avoid the limit. Use `lookup`, or search both sets at once and combine them with `stats ... by <key>`.

**6. Missing sourcetype configuration**
Without proper `props.conf` settings, Splunk auto-detects sourcetype, often incorrectly. Always define `SHOULD_LINEMERGE`, `TIME_PREFIX`, `TIME_FORMAT` for each sourcetype.

**7. Not using Deployment Server for forwarders**
Manual forwarder configuration does not scale. Use Deployment Server with server classes for centralized management of thousands of UFs.

## Splunk Cloud vs Enterprise

| Aspect | Splunk Cloud | Splunk Enterprise |
|--------|-------------|------------------|
| Infrastructure | Managed by Splunk | Customer-managed |
| Upgrades | Automatic | Manual |
| SmartStore | Default | Optional (S3, GCS, Azure Blob) |
| Pricing | Activity-based, ingest, or workload | Ingest (GB/day) or workload (vCPU) |
| Apps | Splunk-vetted only | Any app |

## Official Vendor Sources
Cite and fetch only these domains for Splunk; anything else needs owner vetting.
- Vendor: Splunk, a Cisco company
- Domains: `help.splunk.com`, `docs.splunk.com`, `www.splunk.com`
- Key pages: https://www.splunk.com/en_us/legal/splunk-software-support-policy.html, https://help.splunk.com/en/splunk-enterprise/release-notes-and-updates/release-notes/10.9/whats-new/welcome-to-splunk-enterprise-10.9, https://help.splunk.com/en/splunk-enterprise/release-notes-and-updates/release-notes/10.9/deprecated-features/deprecated-and-removed-in-version-10.9, https://help.splunk.com/en/data-management/splunk-enterprise-admin-manual/10.4/manage-splunk-licenses/about-license-violations, https://www.splunk.com/en_us/products/pricing/faqs/enterprise-and-cloud.html, https://help.splunk.com/en/splunk-cloud-platform/mcp-server-for-splunk-platform/2.2/use-and-manage-mcp-server-tools/mcp-server-tools, https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/install-splunk-enterprise-securely/about-tls-encryption-and-cipher-suites, https://www.splunk.com/en_us/legal/splunk-observability-security-exhibit.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, Splunk Enterprise 10.4+ supports ML-KEM key exchange on TLS 1.3 only. It offers hybrid `X25519MLKEM768`, `SecP256r1MLKEM768` and `SecP384r1MLKEM1024`, plus pure `MLKEM*` groups, for HEC, S2S forwarding, Splunk Web and the management port. Exceptions: not in FIPS mode, KV Store or the CLI. Splunk 10.0 to 10.3 is classical. No Splunk Cloud Platform PQC statement was found.

- **Always set it explicitly** in `server.conf`: `[sslConfig] sslVersions = tls1.3` and `[tls1.3] groups = X25519MLKEM768, SecP256r1MLKEM768, X25519`. Keep one classical group during migration.
- **Always upgrade both ends.** A 10.4 indexer with a pre-10.4 forwarder negotiates classical. S2S and HEC carry raw events, so they are the top harvest-now-decrypt-later priority.
- **Never enable FIPS mode where PQC is required** until Splunk ships a validated PQC-capable module. Document the trade-off.
- **Verify**: `openssl s_client -connect idx:9997 -tls1_3 -groups X25519MLKEM768`. The `splunk` skill in the security plugin covers configuration and detection content in depth. Source: Splunk docs, "Post-quantum cryptography support in Splunk Enterprise 10.4" (help.splunk.com).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Core components (Search Head, Indexer, Forwarder), distributed architecture (Indexer Cluster, SHC), data pipeline (input/parsing/indexing/search), bucket lifecycle, SmartStore, Splunk Cloud vs Enterprise. Read for deployment and architecture questions.
- `references/spl.md` -- SPL command reference (streaming, transforming, generating, orchestrating), subsearch, macros, and 15+ real-world SPL examples covering error analysis, anomaly detection, log correlation, regex extraction, and SLA calculation. Read for query construction.
- `references/features.md` -- Data ingestion (monitor inputs, HEC, syslog/SC4S, scripted/modular inputs, props.conf, transforms.conf), dashboards (SimpleXML, Dashboard Studio, tokens, drilldown), alerting (saved searches, types, actions, throttling), ITSI (services, KPIs, Glass Tables, Episode Review, Adaptive Thresholds). Read for feature and configuration questions.
- `references/encryption.md` -- Storage (Enterprise, Observability Cloud AES-256), transport (10.4 TLS defaults, Observability TLS 1.2+), PQ status, actions, sources. Read for encryption questions.
- `references/cost.md` -- License models and violation rules, forwarder filtering, summary indexing, data model acceleration, SmartStore, tiered retention, volume monitoring queries. Read for cost and license optimization.

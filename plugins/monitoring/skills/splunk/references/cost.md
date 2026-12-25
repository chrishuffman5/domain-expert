# Splunk Cost Reference

> License model, forwarder filtering, summary indexing, data model acceleration, SmartStore, and volume monitoring.

---

## License Model

Splunk Enterprise is sold by **ingest** (GB per day) or by **workload** (vCPU). On an ingest license:

- Volume is measured on **raw, uncompressed** event data at index time, not on the compressed size on disk
- Metric events are capped at 150 bytes each for licensing
- Internal indexes (`_internal`, `_introspection`, `_audit`) and summary indexes do not count
- Data dropped with `nullQueue` before indexing does not count
- License pools can be subdivided across business units or environments

### Warnings and Violations

Each calendar day over the limit adds a warning. What happens next depends on the license:

| License | Warnings before violation | Effect |
|---------|--------------------------|--------|
| Enterprise stack under 100 GB/day | 45 in a rolling 60 days | Search blocked, indexing continues |
| Enterprise stack of 100 GB/day or more | Warnings only | Search keeps working |
| Trial, Dev/Test | 5 in a rolling 30 days | Search blocked |
| Free | 3 in a rolling 30 days | Search blocked |

### License Models

| Model | Where | Description |
|-------|-------|-------------|
| Ingest | Enterprise and Cloud | GB per day of raw data |
| Workload | Enterprise and Cloud | Compute capacity, in vCPU (Enterprise) or Splunk Virtual Compute units (Cloud) |
| Activity-based | Cloud | Based on search and compute activity |
| Dev/Test | Enterprise | Non-production instances |

**Choosing:** ingest suits small volumes that are searched heavily. Workload suits large volumes that are searched rarely. Under workload pricing, tuning searches saves money, while filtering low-value data saves less.

---

## Cost Optimization Strategies

### 1. Filter at the Forwarder (Most Impactful)

Drop unwanted events before they reach the indexer. Data never counted against license.

```ini
# transforms.conf on Heavy Forwarder
[drop_debug_logs]
REGEX = level=DEBUG
DEST_KEY = queue
FORMAT = nullQueue
```

Apply via props.conf: `TRANSFORMS-drop = drop_debug_logs`

### 2. Reduce Verbosity at Source

- Set application log levels from DEBUG to INFO/WARN in production
- Disable access logging for internal health endpoints (`/health`, `/metrics`, `/ping`)

### 3. Prefer Search-Time Over Index-Time Extractions

Avoid `TRANSFORMS` that create many index-time fields -- these increase tsidx size but do not reduce raw volume. Use search-time extractions (`EXTRACT-` or `report-` stanzas in props.conf).

### 4. Summary Indexing

Pre-aggregate high-volume data into a summary index at scheduled intervals:

```spl
| sitimechart span=1h count as requests, avg(response_ms) as avg_latency by service
| collect index=summary_web source=hourly_agg
```

Dashboard reports query `index=summary_web` instead of raw logs. Dramatically faster and license-neutral (summary indexing with the default `stash` sourcetype does not count against the license). If you change the sourcetype, the events do count.

### 5. Data Model Acceleration

Accelerate CIM-compliant data models for frequently queried data types (Network Traffic, Web, Authentication). Accelerated models use tsidx summary files enabling `tstats` -- 10-100x faster than raw searches. Counts against storage, not license.

### 6. SmartStore (Indexer Cluster)

Keep warm buckets in object storage (S3, GCS, or Azure Blob) with a local cache. Hot buckets stay on SSD. Reduces local disk cost for long-retention data without eliminating searchability.

### 7. Tiered Index Retention

- Short retention for noisy sources: 7 days for debug logs
- Long retention for compliance: 1-7 years on SmartStore or cold storage
- Prevents costly disk expansion for low-value data

### 8. Data Volume Monitoring

Track license usage by index and sourcetype:

```spl
index=_internal source=*license_usage.log type=Usage
| stats sum(b) as bytes by idx, st
| eval GB = round(bytes / 1024 / 1024 / 1024, 3)
| sort -GB
| rename idx as index, st as sourcetype
```

Run weekly to identify growth trends and target optimization efforts.

---

## License Usage Monitoring

### Daily License Dashboard Query

```spl
index=_internal source=*license_usage.log type=Usage
| timechart span=1d sum(b) as bytes
| eval GB = round(bytes / 1024 / 1024 / 1024, 2)
| eval license_cap_GB = <your_license_GB>
| eval pct_used = round(GB / license_cap_GB * 100, 1)
```

### Top Consumers by Sourcetype

```spl
index=_internal source=*license_usage.log type=Usage
| stats sum(b) as bytes by st
| eval GB = round(bytes / 1024 / 1024 / 1024, 3)
| sort -GB | head 20
| rename st as sourcetype
```

### Alert at 80% License Capacity

Create a saved search alert:
```spl
index=_internal source=*license_usage.log type=Usage earliest=-1d@d latest=@d
| stats sum(b) as bytes
| eval GB = round(bytes / 1024 / 1024 / 1024, 2)
| where GB > (<license_GB> * 0.8)
```

Schedule daily. Alert action: email to capacity-planning team.

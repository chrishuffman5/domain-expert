# Druid Advanced Features

## Approximate Algorithms

Druid provides extensions for approximate algorithms:

| Algorithm | Extension | Use Case | SQL Function |
|---|---|---|---|
| HyperLogLog (HLL) | druid-datasketches | Distinct count | `APPROX_COUNT_DISTINCT_DS_HLL()` |
| Theta Sketch | druid-datasketches | Distinct count + set operations | `APPROX_COUNT_DISTINCT_DS_THETA()` |
| Quantiles | druid-datasketches | Percentiles, histograms | `DS_QUANTILES_SKETCH()` |
| Tuple Sketch | druid-datasketches | Distinct + associated values | `DS_TUPLE_DOUBLES()` |
| Bloom Filter | druid-bloom-filter | Membership testing | `BLOOM_FILTER()` |

**HLL vs. Theta Sketch:**
- HLL: more space-efficient (~2% error), no set operations
- Theta: supports union/intersection/difference, slightly higher memory, ~3% error

## Multi-Value Dimensions

Druid natively supports multi-value string dimensions (arrays of values per row):

```sql
-- Filter by any value in a multi-value dimension
SELECT * FROM events WHERE MV_CONTAINS(tags, 'urgent');

-- Expand multi-value dimensions
SELECT tag, COUNT(*) FROM events CROSS JOIN UNNEST(MV_TO_ARRAY(tags)) AS t(tag) GROUP BY 1;

-- Filter and aggregate
SELECT
  MV_FILTER_ONLY(tags, ARRAY['error', 'warning']) AS filtered_tags,
  COUNT(*)
FROM events
GROUP BY 1;
```

## Native Queries

Druid's native query language is JSON over HTTP, posted to `/druid/v2`:

**Timeseries** -- fastest for time-bucketed aggregations without dimension grouping:
```json
{
  "queryType": "timeseries",
  "dataSource": "events",
  "intervals": ["2026-04-01/2026-04-08"],
  "granularity": "hour",
  "aggregations": [
    { "type": "count", "name": "events" },
    { "type": "longSum", "name": "total_duration", "fieldName": "duration_ms" }
  ]
}
```

**TopN** -- optimized for single-dimension top-k with aggregation:
```json
{
  "queryType": "topN",
  "dataSource": "events",
  "intervals": ["2026-04-01/2026-04-08"],
  "granularity": "all",
  "dimension": "country",
  "metric": "events",
  "threshold": 100,
  "aggregations": [
    { "type": "count", "name": "events" }
  ]
}
```

**GroupBy** -- most flexible, supports multi-dimension grouping:
```json
{
  "queryType": "groupBy",
  "dataSource": "events",
  "intervals": ["2026-04-01/2026-04-08"],
  "granularity": "day",
  "dimensions": ["event_type", "country"],
  "aggregations": [
    { "type": "count", "name": "events" },
    { "type": "HLLSketchMerge", "name": "unique_users", "fieldName": "unique_users" }
  ],
  "having": { "type": "greaterThan", "aggregation": "events", "value": 1000 }
}
```

**Scan** -- raw row retrieval without aggregation:
```json
{
  "queryType": "scan",
  "dataSource": "events",
  "intervals": ["2026-04-07/2026-04-08"],
  "columns": ["__time", "event_type", "country", "user_id"],
  "filter": { "type": "selector", "dimension": "event_type", "value": "error" },
  "limit": 1000
}
```

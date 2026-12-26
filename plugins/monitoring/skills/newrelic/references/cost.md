# New Relic Cost Reference

Prices checked (this file, unless noted) 2026-12-25: https://newrelic.com/pricing

> Consumption pricing, Pipeline Control cloud rules, ingest monitoring, user seat optimization, and cost estimation.

---

## Pricing Model

New Relic uses consumption-based pricing with two primary cost drivers:

| Driver | Description |
|--------|-------------|
| Data Ingest | $0.40/GB for Original data or $0.60/GB for Data Plus, beyond 100 GB/month. EU region adds $0.05/GB |
| User Seats | Charged per user type per month |

Prices checked 2026-12-25 at https://newrelic.com/pricing. New Relic also sells a **Compute** model, billed on ingest plus compute capacity units instead of seats. Compare both with your real query volume.

### User Types

| Type | Capabilities | Approximate Cost |
|------|-------------|-----------------|
| Basic | Dashboards, queries, alert viewing | Free |
| Core | Adds logs UI, errors inbox, and IDE features. No curated APM, infrastructure, or browser UI | $49/user/month |
| Full Platform, Standard edition | All features | $10 for the first user, $99 for each further user, 5 users at most |
| Full Platform, Pro edition | All features | $349 annual commitment, $418.80 pay-as-you-go |
| Full Platform, Enterprise edition | All features | By quote |

### Editions

Free, Standard, Pro, Enterprise. Higher editions add security and compliance features, more Full Platform seats, and support SLAs. The ingest rate depends on the data option (Original or Data Plus), not on the edition.

### Free Tier

100 GB ingest/month + 1 Full Platform user. Forever free. Covers small environments entirely.

---

## Monitoring Ingest

### Ingest Breakdown Query

```sql
SELECT sum(GigabytesIngested) AS 'GB'
FROM NrConsumption
WHERE productLine = 'DataPlatform'
FACET usageMetric
SINCE this month
```

### Month-to-Date Total

```sql
SELECT latest(GigabytesIngested) AS 'MTD GB'
FROM NrMTDConsumption
WHERE productLine = 'DataPlatform'
```

### Ingest by Account

```sql
SELECT sum(GigabytesIngested)
FROM NrConsumption
FACET consumingAccountId, usageMetric
ORDER BY sum(GigabytesIngested)
SINCE 30 days ago
```

Navigate to: **one.newrelic.com > Administration > Data management > Data ingestion** for the built-in dashboard.

---

## Pipeline Control Cloud Rules (replace drop rules)

Cloud rules discard data before it is written to NRDB, which reduces ingest cost. **NRQL drop rules and the `nrqlDropRulesCreate` mutation reached end of life on 2026-08-31.** Migrate any script or Terraform that still uses them, and confirm that the old rules were converted. Cloud rules need an account with Compute pricing entitlement [verify for your contract]. Otherwise filter at the source or in a gateway.

### Drop Entire Events

```graphql
mutation {
  entityManagementCreatePipelineCloudRule(
    pipelineCloudRuleEntity: {
      name: "Drop debug logs from debug-logger"
      description: "Low-value DEBUG lines"
      nrql: "DELETE FROM Log WHERE service.name = 'debug-logger' AND level = 'DEBUG'"
      scope: { id: "1234567", type: ACCOUNT }
    }
  ) {
    entity { id name }
  }
}
```

### Drop Attributes Only

Keep the event and remove sensitive or noisy fields by using this NRQL in the same mutation:

```sql
DELETE request.body, user.ssn FROM Transaction
```

Test the condition with a `SELECT count(*)` query first. A rule cannot recover data it has already dropped. For personal data, prefer removing it in the agent, so it never leaves the host.

---

## Ingest Optimization Strategies

**1. Sampling / tail-based sampling**
Configure APM agents to send only a percentage of traces. Infinite Tracing is tail-based: it looks at complete traces and keeps errors and slow ones, which costs more ingest than head-based sampling of the same traffic.

**2. Log filtering at source**
Filter DEBUG/TRACE logs before forwarding. Use Fluentd/Fluent Bit `grep` filter or Vector transforms.

**3. Infrastructure agent tuning**
Increase `metrics_process_sample_rate` from default 20s to 60s for low-priority hosts. Disable unused on-host integrations.

**4. Metric cardinality management**
High-cardinality dimensions (`user_id`, `request_id`) on metrics explode ingest volume. Strip or hash before sending.

**5. Prometheus remote write filtering**
Use `write_relabel_configs` to drop unused metric series before forwarding.

**6. Data governance & ingest alerts**
Assign ingest budgets per team/account using separate accounts. Alert when daily ingest crosses projected budget using `NrConsumption` queries.

---

## Cost Estimation Template

**Step 1 -- Measure current ingest:**
Run MTD ingest query; extrapolate to 30 days.

**Step 2 -- Calculate data cost:**
```
Billable GB x $0.40/GB = data cost      # $0.60 with Data Plus, +$0.05 in the EU region
```

**Step 3 -- Calculate user cost:**
```
Full Platform users x $349 + Core users x $49
```

**Step 4 -- Apply free tier:**
```
Max(0, Monthly GB - 100) x rate = billable data cost
```

**Example:**
- 500 GB/month ingest: (500 - 100) x $0.40 = **$160/month data**
- 3 Full Platform users (Pro): 3 x $349 = **$1,047/month users**
- Total estimated: **~$1,207/month** (before discounts)

---

## Cost Reduction Checklist

- Drop DEBUG/TRACE logs with cloud rules or at the source
- Remove high-cardinality metric labels at source
- Reduce infrastructure sample rates on non-critical hosts
- Enable tail-based sampling for distributed traces
- Use Core users instead of Full Platform where admin access is not needed
- Review and delete unused synthetic monitors
- Set ingest budget alerts to catch unexpected spikes
- Choose Data Plus only when you need its 90 extra days or its compliance features: it raises the price of every GB by 50%

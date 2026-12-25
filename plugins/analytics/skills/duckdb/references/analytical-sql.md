# Analytical SQL Recipes for DuckDB

Complete patterns for the questions analysts ask most. Every example runs on DuckDB 2.0.1 against the sample tables below. Adapt the names and keep the structure.

```sql
-- Sample data used by every example in this file
CREATE OR REPLACE TABLE events AS
SELECT (i % 200) AS user_id,
       TIMESTAMP '2026-01-01' + INTERVAL (i * 37) MINUTE AS ts,
       ['view', 'view', 'cart', 'purchase'][1 + (hash(i) % 4)::INTEGER] AS event,
       round(5 + (hash(i * 7) % 9500) / 100.0, 2)::DECIMAL(10, 2) AS amount,
       {'device': ['web', 'ios'][1 + i % 2], 'ms': i % 900}::JSON AS props
FROM range(5000) t(i);
```

## Contents

- Time series: date spine, period over period, rolling windows, time buckets
- Customers: retention cohorts, funnels, sessions
- Distribution: percentiles, histograms, outliers, share of total
- As-of joins, multi-level rollups, crosstabs
- Approximate answers, sampling, chart downsampling
- Semi-structured events
- Correctness checks

## Time Series

> Source: https://duckdb.org/docs/2.0/sql/functions/window_functions.html
> Source: https://duckdb.org/docs/2.0/sql/functions/timestamp.html

**Fill missing days before computing averages or drawing lines.** A day without rows is absent, not zero.

```sql
WITH daily AS (
    SELECT ts::DATE AS day, count(*) AS purchases, sum(amount) AS revenue
    FROM events WHERE event = 'purchase' GROUP BY ALL
),
spine AS (
    SELECT unnest(generate_series(min(day), max(day), INTERVAL 1 DAY))::DATE AS day FROM daily
)
SELECT day,
       coalesce(purchases, 0) AS purchases,
       coalesce(revenue, 0)   AS revenue,
       avg(coalesce(revenue, 0)) OVER (ORDER BY day ROWS 6 PRECEDING) AS avg_7d
FROM spine LEFT JOIN daily USING (day)
ORDER BY day;
```

**Period over period.** Join on the shifted date, not on `lag(..., 12)`, unless every period is guaranteed to exist.

```sql
WITH monthly AS (
    SELECT date_trunc('month', ts)::DATE AS month, sum(amount) AS revenue
    FROM events WHERE event = 'purchase' GROUP BY ALL
)
SELECT cur.month, cur.revenue,
       round(100.0 * (cur.revenue - prev.revenue) / nullif(prev.revenue, 0), 1) AS pct_change
FROM monthly cur
LEFT JOIN monthly prev ON prev.month = (cur.month - INTERVAL 1 MONTH)::DATE
ORDER BY cur.month;
```

Use `INTERVAL 1 YEAR` for year over year.

**Buckets of any width, and a running month-to-date total:**

```sql
SELECT time_bucket(INTERVAL 15 MINUTE, ts) AS bucket, count(*) AS events
FROM events GROUP BY ALL ORDER BY bucket LIMIT 5;

SELECT ts::DATE AS day, sum(amount) AS revenue,
       sum(sum(amount)) OVER (PARTITION BY date_trunc('month', ts::DATE) ORDER BY ts::DATE) AS month_to_date
FROM events GROUP BY ts::DATE ORDER BY day LIMIT 5;
```

- `RANGE BETWEEN INTERVAL 6 DAYS PRECEDING AND CURRENT ROW` follows the calendar. `ROWS 6 PRECEDING` is correct only over a gap-free spine.
- With `ORDER BY` and no frame, the default frame ends at the current row *and its ties*. State the frame when ties matter.
- `last_value` with the default frame returns the current row's value. Add `ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING`.

## Retention Cohorts

```sql
WITH first_seen AS (
    SELECT user_id, date_trunc('month', min(ts))::DATE AS cohort FROM events GROUP BY user_id
),
activity AS (
    SELECT DISTINCT user_id, date_trunc('month', ts)::DATE AS month FROM events
),
retained AS (
    SELECT cohort, date_diff('month', cohort, month) AS month_n, count(*) AS users
    FROM activity JOIN first_seen USING (user_id)
    GROUP BY ALL
)
SELECT cohort, month_n, users,
       round(100.0 * users / first_value(users) OVER (PARTITION BY cohort ORDER BY month_n), 1) AS pct
FROM retained
ORDER BY cohort, month_n;
```

- `date_diff` counts boundaries crossed: 31 January to 1 February is one month. `date_sub` counts complete periods. Pick one definition and state it.
- The most recent cohort month is incomplete. Exclude it or mark it.
- Pivot the result for a cohort grid: `PIVOT (...) ON month_n USING first(pct) GROUP BY cohort`.

## Funnels

Count users who reach each step **in order**:

```sql
WITH steps AS (
    SELECT user_id,
           min(ts) FILTER (WHERE event = 'view') AS t_view
    FROM events GROUP BY user_id
),
cart AS (
    SELECT s.user_id, s.t_view, min(e.ts) AS t_cart
    FROM steps s LEFT JOIN events e
      ON e.user_id = s.user_id AND e.event = 'cart' AND e.ts > s.t_view
    GROUP BY ALL
),
buy AS (
    SELECT c.user_id, c.t_view, c.t_cart, min(e.ts) AS t_buy
    FROM cart c LEFT JOIN events e
      ON e.user_id = c.user_id AND e.event = 'purchase' AND e.ts > c.t_cart
    GROUP BY ALL
)
SELECT count(t_view) AS viewed, count(t_cart) AS carted, count(t_buy) AS purchased,
       round(100.0 * count(t_buy) / nullif(count(t_view), 0), 1) AS conversion_pct
FROM buy;
```

- Never build a funnel from independent `count(DISTINCT ...) FILTER` columns alone. It counts users who bought without viewing and can exceed 100% between steps.
- Add a conversion window to the join, for example `AND e.ts <= s.t_view + INTERVAL 7 DAY`.

## Sessions

Start a session after 30 minutes without activity:

```sql
WITH gaps AS (
    SELECT user_id, ts,
           coalesce(ts - lag(ts) OVER (PARTITION BY user_id ORDER BY ts) > INTERVAL 30 MINUTE, true) AS is_new
    FROM events
),
numbered AS (
    SELECT *, sum(is_new::INTEGER) OVER (PARTITION BY user_id ORDER BY ts ROWS UNBOUNDED PRECEDING) AS session_n
    FROM gaps
)
SELECT user_id, session_n, min(ts) AS started, max(ts) - min(ts) AS duration, count(*) AS events
FROM numbered GROUP BY ALL ORDER BY user_id, session_n LIMIT 5;
```

The same gap-and-running-sum method finds streaks and outage periods.

## Distribution

> Source: https://duckdb.org/docs/2.0/sql/functions/aggregates.html

```sql
SELECT quantile_cont(amount, [0.25, 0.5, 0.75, 0.95, 0.99]) AS quantiles,
       median(amount) AS median, mad(amount) AS mad,
       stddev_samp(amount) AS sd, skewness(amount) AS skew
FROM events;

-- Histogram as rows, ready to chart
FROM histogram_values(events, amount, bin_count := 10);

-- Share of total and cumulative share (Pareto)
WITH by_user AS (SELECT user_id, sum(amount) AS revenue FROM events GROUP BY user_id)
SELECT user_id, revenue,
       revenue / sum(revenue) OVER () AS share,
       sum(revenue) OVER (ORDER BY revenue DESC, user_id ROWS UNBOUNDED PRECEDING)
           / sum(revenue) OVER () AS cumulative_share
FROM by_user ORDER BY revenue DESC, user_id LIMIT 10;

-- Linear trend and correlation without leaving SQL
SELECT regr_slope(revenue, epoch(day) / 86400) AS revenue_per_day,
       regr_r2(revenue, epoch(day) / 86400) AS r2
FROM (SELECT ts::DATE AS day, sum(amount) AS revenue FROM events GROUP BY ALL);
```

- `quantile_cont` interpolates and `quantile_disc` returns an actual value. BI tools differ, so name the one you used when reconciling.
- `regr_*` and `corr` take the dependent variable first: `(y, x)`.
- Pass a list of quantiles in one call instead of one call per quantile.

## As-Of Joins

> Source: https://duckdb.org/docs/2.0/guides/sql_features/asof_join.html

Use for prices, rates, or dimension versions that were valid at the time of each event.

```sql
CREATE OR REPLACE TABLE rates AS
SELECT DATE '2026-01-01' + (i * 7)::INTEGER AS valid_from, 1.05 + i / 1000.0 AS usd_per_eur FROM range(20) t(i);

SELECT e.user_id, e.ts, e.amount, round(e.amount * r.usd_per_eur, 2) AS amount_usd
FROM events e
ASOF LEFT JOIN rates r ON e.ts >= r.valid_from
ORDER BY e.ts LIMIT 5;
```

- Add equality keys before the inequality (`ON e.ticker = p.ticker AND e.ts >= p.ts`).
- `ASOF JOIN` drops rows without a match. Use `ASOF LEFT JOIN` when every fact must survive.
- With `USING`, the shared time column comes from the left table. Select the right one explicitly to see how stale the match is.

## Rollups and Crosstabs

> Source: https://duckdb.org/docs/2.0/sql/query_syntax/grouping_sets.html
> Source: https://duckdb.org/docs/2.0/sql/statements/pivot.html

```sql
SELECT date_trunc('month', ts)::DATE AS month, event,
       grouping(month, event) AS level,          -- 0 detail, 1 month subtotal, 2 event subtotal, 3 grand total
       count(*) AS events
FROM events
GROUP BY GROUPING SETS ((month, event), (month), (event), ())
ORDER BY level, month, event;

-- Fixed column list: stable schema for a BI tool
PIVOT events ON event IN ('view', 'cart', 'purchase') USING count(*) GROUP BY user_id ORDER BY user_id LIMIT 5;
```

- **Always give `PIVOT` an explicit `IN` list in anything a BI tool reads.** Without it, a new category value adds a column and breaks the report. A `PIVOT` without the list also cannot be stored in a view.

## Approximate Answers

```sql
SELECT approx_count_distinct(user_id) AS users_approx,
       approx_quantile(amount, 0.95) AS p95_approx,
       approx_top_k(event, 2) AS top_events
FROM events;

-- Keep the shape of a line chart with far fewer points (2.0+)
SELECT unnest(lttb(epoch(ts), amount::DOUBLE, 50)) AS point FROM events;
```

- `approx_count_distinct` uses HyperLogLog and `approx_quantile` uses T-Digest. Label results as approximate in anything you publish.
- Downsample in SQL before sending points to a chart. A dashboard cannot show a million points, and the transfer often costs more than the query.

## Semi-Structured Events

```sql
SELECT props->>'device' AS device, avg((props->>'ms')::INTEGER) AS avg_ms
FROM events GROUP BY ALL ORDER BY ALL;
```

- **Promote the fields that reports use to typed columns**, or store the payload as `VARIANT`. DuckDB 2.0 shreds common `VARIANT` fields into typed storage; `JSON` is parsed as text on every read.
- Use `->>` for text values and wrap it in parentheses when comparing: `(props->>'device') = 'web'`. `->` returns JSON, and `props->'device' = 'web'` fails to bind.

## Correctness Checks

Run these before publishing a number:

```sql
-- 1. The join did not multiply rows
SELECT (SELECT count(*) FROM events) = (SELECT count(*) FROM events e ASOF LEFT JOIN rates r ON e.ts >= r.valid_from) AS grain_ok;
-- 2. Dimension keys are unique
SELECT valid_from FROM rates GROUP BY ALL HAVING count(*) > 1;
-- 3. A mart reconciles with its source: expect zero rows
WITH mart AS (SELECT ts::DATE AS day, sum(amount) AS revenue FROM events GROUP BY ALL)
SELECT 'mismatch' AS problem WHERE (SELECT sum(revenue) FROM mart) IS DISTINCT FROM (SELECT sum(amount) FROM events);
```

- Compare money as `DECIMAL`, not `DOUBLE`. Floating-point sums can differ between runs because parallel execution adds in a different order.

## Sources

- https://duckdb.org/docs/2.0/sql/functions/window_functions.html
- https://duckdb.org/docs/2.0/sql/functions/aggregates.html
- https://duckdb.org/docs/2.0/sql/functions/timestamp.html
- https://duckdb.org/docs/2.0/sql/query_syntax/grouping_sets.html
- https://duckdb.org/docs/2.0/sql/statements/pivot.html
- https://duckdb.org/docs/2.0/guides/sql_features/asof_join.html
- https://duckdb.org/docs/2.0/sql/data_types/variant.html
- https://duckdb.org/2026/11/10/ducks-in-a-column.html

Fetched: 2026-12-25. All SQL in this file was executed on DuckDB 2.0.1.

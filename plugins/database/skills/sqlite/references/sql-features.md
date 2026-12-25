# SQLite SQL Features

### Window Functions

SQLite supports all standard SQL window functions (since 3.25.0):

```sql
-- Row numbering
SELECT name, dept, salary,
       row_number() OVER (PARTITION BY dept ORDER BY salary DESC) AS rn,
       rank() OVER (PARTITION BY dept ORDER BY salary DESC) AS rnk,
       dense_rank() OVER (PARTITION BY dept ORDER BY salary DESC) AS drnk,
       ntile(4) OVER (ORDER BY salary DESC) AS quartile
FROM employees;

-- Aggregate window functions
SELECT name, dept, salary,
       sum(salary) OVER (PARTITION BY dept) AS dept_total,
       avg(salary) OVER (PARTITION BY dept) AS dept_avg,
       count(*) OVER (PARTITION BY dept) AS dept_count,
       min(salary) OVER () AS global_min,
       max(salary) OVER () AS global_max
FROM employees;

-- Running totals and moving averages
SELECT date, amount,
       sum(amount) OVER (ORDER BY date) AS running_total,
       avg(amount) OVER (ORDER BY date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS moving_avg_7d
FROM transactions;

-- Lead/Lag for comparing rows
SELECT date, value,
       lag(value, 1) OVER (ORDER BY date) AS prev_value,
       lead(value, 1) OVER (ORDER BY date) AS next_value,
       value - lag(value, 1) OVER (ORDER BY date) AS change
FROM metrics;

-- First/Last/Nth value
SELECT name, dept, salary,
       first_value(name) OVER w AS highest_paid,
       last_value(name) OVER w AS lowest_paid,
       nth_value(name, 2) OVER w AS second_highest
FROM employees
WINDOW w AS (PARTITION BY dept ORDER BY salary DESC
             ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING);

-- Percent rank and cumulative distribution
SELECT name, salary,
       percent_rank() OVER (ORDER BY salary) AS pct_rank,
       cume_dist() OVER (ORDER BY salary) AS cume_dist
FROM employees;
```

### CTEs and Recursive Queries

```sql
-- Standard CTE
WITH recent_orders AS (
    SELECT * FROM orders WHERE order_date > date('now', '-30 days')
)
SELECT customer_id, count(*) AS cnt FROM recent_orders GROUP BY customer_id;

-- Multiple CTEs
-- A CTE must not reuse the name of a table it reads (error: circular reference)
WITH
  active_users AS (SELECT * FROM users WHERE active = 1),
  recent AS (SELECT * FROM orders WHERE created > date('now', '-90 days'))
SELECT a.name, count(o.id) FROM active_users a JOIN recent o ON a.id = o.user_id GROUP BY a.name;

-- Recursive CTE: hierarchical traversal
WITH RECURSIVE ancestors(id, name, parent_id, depth) AS (
    SELECT id, name, parent_id, 0 FROM categories WHERE id = 42
    UNION ALL
    SELECT c.id, c.name, c.parent_id, a.depth + 1
    FROM categories c JOIN ancestors a ON c.id = a.parent_id
)
SELECT * FROM ancestors;

-- Recursive CTE: generate a series
WITH RECURSIVE cnt(x) AS (
    SELECT 1
    UNION ALL
    SELECT x + 1 FROM cnt WHERE x < 100
)
SELECT x FROM cnt;

-- Recursive CTE: date series
WITH RECURSIVE dates(d) AS (
    SELECT date('2026-01-01')
    UNION ALL
    SELECT date(d, '+1 day') FROM dates WHERE d < '2026-12-31'
)
SELECT d FROM dates;
```

### STRICT Tables

STRICT tables enforce type checking at insertion time (since 3.37.0):

```sql
-- STRICT table: type enforcement
CREATE TABLE measurements (
    id INTEGER PRIMARY KEY,
    sensor_name TEXT NOT NULL,
    value REAL NOT NULL,
    reading_time TEXT NOT NULL,
    raw_data BLOB,
    flags ANY                    -- ANY type allows any value in STRICT mode
) STRICT;

-- Attempting to insert wrong types raises an error
INSERT INTO measurements (sensor_name, value, reading_time)
VALUES (123, 'not a number', 45.6);  -- ERROR: type mismatch

-- Allowed types in STRICT tables: INT, INTEGER, REAL, TEXT, BLOB, ANY
```

### Generated Columns

```sql
-- Stored generated column (computed at write time, stored on disk)
CREATE TABLE products (
    price REAL,
    quantity INTEGER,
    total REAL GENERATED ALWAYS AS (price * quantity) STORED
);

-- Virtual generated column (computed at read time, not stored)
CREATE TABLE people (
    first_name TEXT,
    last_name TEXT,
    full_name TEXT GENERATED ALWAYS AS (first_name || ' ' || last_name) VIRTUAL
);

-- Generated columns can be indexed
CREATE INDEX idx_total ON products(total);
```

### RETURNING Clause

```sql
-- INSERT with RETURNING (since 3.35.0)
INSERT INTO users (name, email) VALUES ('Alice', 'alice@example.com')
RETURNING id, name, created_at;

-- UPDATE with RETURNING
UPDATE products SET price = price * 1.1 WHERE category = 'electronics'
RETURNING id, name, price AS new_price;

-- DELETE with RETURNING
DELETE FROM sessions WHERE expires < datetime('now')
RETURNING user_id, session_id;
```

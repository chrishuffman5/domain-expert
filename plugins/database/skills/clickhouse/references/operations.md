# ClickHouse Operations

## ClickHouse SQL Extensions

ClickHouse extends standard SQL with analytical features:

```sql
-- Array functions
SELECT arrayJoin([1, 2, 3]) AS x;                    -- unnests arrays
SELECT groupArray(name) FROM users;                    -- collects into array
SELECT arrayDistinct(groupArray(tag)) FROM events;     -- distinct array

-- Window functions
SELECT
    user_id,
    event_time,
    event_time - lagInFrame(event_time, 1, event_time) OVER (
        PARTITION BY user_id ORDER BY event_time
        ROWS BETWEEN 1 PRECEDING AND CURRENT ROW
    ) AS seconds_since_prev
FROM events
ORDER BY user_id, event_time;

-- WITH clause (CTEs)
WITH top_users AS (
    SELECT user_id, count() AS cnt
    FROM events
    GROUP BY user_id
    ORDER BY cnt DESC
    LIMIT 100
)
SELECT e.* FROM events e SEMI JOIN top_users t ON e.user_id = t.user_id;

-- FINAL modifier (forces merge for Replacing/Collapsing engines)
SELECT * FROM replacing_table FINAL WHERE user_id = 42;

-- SAMPLE clause (approximate queries; the table needs a SAMPLE BY key)
SELECT event_type, count() * 10 AS estimated_count
FROM events SAMPLE 0.1
GROUP BY event_type;

-- Parameterized views
CREATE VIEW events_by_type AS
SELECT * FROM events WHERE event_type = {type:String};

-- FORMAT clause
SELECT * FROM events FORMAT JSONEachRow;
SELECT * FROM events FORMAT CSV;
SELECT * FROM events FORMAT Parquet;
```

## Backup and Restore

ClickHouse provides native backup capabilities:

`Disk(...)` targets must be listed in the server's `backups.allowed_disk` setting, and since 26.9 they also need a `SOURCES` grant on the disk. Since 26.12 concurrent BACKUP or RESTORE statements are refused by default.

```sql
-- Native backup to disk
BACKUP TABLE events TO Disk('backups', 'events_backup_20260407.zip');

-- Backup entire database
BACKUP DATABASE analytics TO Disk('backups', 'analytics_20260407.zip');

-- Backup to S3
BACKUP TABLE events TO S3('https://bucket.s3.amazonaws.com/backups/events/', 'access_key', 'secret_key');

-- Restore from backup
RESTORE TABLE events FROM Disk('backups', 'events_backup_20260407.zip');

-- Incremental backup (base_backup parameter)
BACKUP TABLE events TO Disk('backups', 'events_incr_20260407.zip')
SETTINGS base_backup = Disk('backups', 'events_backup_20260401.zip');
```

**Alternative approaches:**
- `BACKUP`/`RESTORE` or `INSERT INTO ... SELECT ... FROM remoteSecure(...)` for cluster-to-cluster migration (`clickhouse-copier` is no longer bundled since 24.3)
- `ALTER TABLE ... FREEZE PARTITION` for partition-level snapshots (hardlinks to parts)
- `clickhouse-backup` (Altinity open-source tool) for S3/GCS/Azure-compatible automated backups

## ClickHouse Keeper Configuration

```xml
<keeper_server>
    <tcp_port>9181</tcp_port>
    <server_id>1</server_id>
    <log_storage_path>/var/lib/clickhouse/coordination/log</log_storage_path>
    <snapshot_storage_path>/var/lib/clickhouse/coordination/snapshots</snapshot_storage_path>
    <coordination_settings>
        <operation_timeout_ms>10000</operation_timeout_ms>
        <session_timeout_ms>30000</session_timeout_ms>
        <raft_logs_level>warning</raft_logs_level>
    </coordination_settings>
    <raft_configuration>
        <server>
            <id>1</id>
            <hostname>keeper1.example.com</hostname>
            <port>9234</port>
        </server>
        <server>
            <id>2</id>
            <hostname>keeper2.example.com</hostname>
            <port>9234</port>
        </server>
        <server>
            <id>3</id>
            <hostname>keeper3.example.com</hostname>
            <port>9234</port>
        </server>
    </raft_configuration>
</keeper_server>
```

## Dictionaries

Dictionaries are ClickHouse's mechanism for key-value lookups from external data sources:

```sql
CREATE DICTIONARY geo_dict (
    prefix       String,   -- CIDR, e.g. '10.0.0.0/8'
    country_code String,
    city         String
)
PRIMARY KEY prefix
SOURCE(CLICKHOUSE(TABLE 'geo_data' DB 'default'))
LAYOUT(IP_TRIE())
LIFETIME(MIN 3600 MAX 7200);

-- Usage in queries
SELECT
    event_time,
    user_ip,
    dictGet('geo_dict', 'country_code', toIPv4(user_ip)) AS country
FROM events;
```

**Dictionary layouts:**
| Layout | Use Case | Memory Model |
|---|---|---|
| `flat` | Integer keys 0..N | Array indexed by key |
| `hashed` | Integer or string keys, fits in RAM | Hash table |
| `range_hashed` | Key + date/time range lookups | Hash table with range index |
| `cache` | Large datasets, tolerates misses | LRU cache, queries source on miss |
| `complex_key_hashed` | Composite keys | Hash table with composite key |
| `ip_trie` | IP address/CIDR lookups | Trie structure |
| `direct` | Always reads from source | No cache; every lookup queries source |

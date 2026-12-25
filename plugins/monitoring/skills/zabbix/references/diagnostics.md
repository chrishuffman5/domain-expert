# Zabbix Diagnostics Reference

> Performance tuning, database optimization, common issues, and internal monitoring.

---

## Performance Tuning

### Server Process Counts

Tune in `/etc/zabbix/zabbix_server.conf` based on workload profile:

| Parameter | Purpose | Tuning |
|-----------|---------|--------|
| `StartPollers` | Synchronous checks: SSH, Telnet, ODBC, external, calculated, and similar | Default 5 |
| `StartAgentPollers` | Passive agent checks (asynchronous, 7.0+) | Default 1; each handles up to 1,000 concurrent checks |
| `StartHTTPAgentPollers` | HTTP agent items (asynchronous, 7.0+) | Default 1; increase when busy % is high |
| `StartSNMPPollers` | SNMP `walk[]` and `get[]` items (asynchronous, 7.0+) | Default 1 |
| `StartPreprocessors` | Preprocessing workers | Default 16; at least the CPU core count |
| `StartPollersUnreachable` | Polling unreachable hosts | Increase if many hosts go offline |
| `StartTrappers` | Receiving trapper/active agent data | Increase for push-heavy workloads |
| `StartPingers` | ICMP checks | Increase for large host counts |
| `StartDiscoverers` | Network discovery | Increase for large subnet scans |
| `StartHTTPPollers` | Web scenarios, not HTTP agent items | Increase for many web scenarios |

Monitor process utilization via `zabbix[process,<type>,avg,busy]` internal items. If any process type exceeds 70% busy, increase its count. For the asynchronous pollers, check `MaxConcurrentChecksPerPoller` (default 1000) first.

**On 7.0+, raising `StartPollers` no longer helps passive agent, HTTP agent, or SNMP walk checks.** Raise the matching asynchronous poller instead.

### Cache Tuning

| Parameter | Default | Guidance |
|-----------|---------|---------|
| `ValueCacheSize` | 8M | Recent history for triggers and calculated items. The first cache to raise on a busy server |
| `TrendFunctionCacheSize` | 4M | Increase for many `trend*()` or `baseline*()` triggers |
| `HistoryCacheSize` | 16M | Increase for high write throughput |
| `HistoryIndexCacheSize` | 4M | Increase with HistoryCacheSize |
| `CacheSize` (configuration cache) | 32M | Increase for large host/item counts |
| `TrendCacheSize` | 4M | Increase if trend cache full warnings appear |

Monitor cache hit ratios via `zabbix[vcache,cache,hits]` and `zabbix[vcache,cache,misses]`.

### Item Interval Optimization

- Avoid all items at :00 seconds -- creates polling spikes
- Use randomized delays or offset intervals
- Agent2 scheduled checks with jitter distribute load
- Custom (flexible and scheduling) intervals allow different rates by time of day

---

## Database Tuning

### TimescaleDB (Recommended for PostgreSQL)

Never write the `create_hypertable` calls by hand. Use the schema script shipped with your Zabbix version, because it knows every history and trends table, the right chunk size, and the compression settings:

```bash
# Stop zabbix_server first. The path depends on the package.
echo "CREATE EXTENSION IF NOT EXISTS timescaledb CASCADE;" | sudo -u postgres psql zabbix
cat /usr/share/zabbix/sql-scripts/postgresql/timescaledb/schema.sql | sudo -u zabbix psql zabbix
```

The script turns on both retention overrides and compression of data older than 7 days. Confirm them in Administration > Housekeeping: compressed data is never removed while an override is off. Zabbix manages compression and chunk removal itself, so do **not** add TimescaleDB compression or retention policies on its tables.

Check the supported range first: Zabbix 8.0 needs TimescaleDB 2.20 or later and 8.0.1 supports up to 2.32. Compression needs the Community edition of TimescaleDB, not the Apache-only build. It typically shrinks history 5-10x.

### PostgreSQL Tuning

```
shared_buffers = 25% RAM
effective_cache_size = 75% RAM
work_mem = 16MB
checkpoint_completion_target = 0.9
max_wal_size = 8GB
```

These are starting points; tune `max_wal_size` until checkpoints are time-driven. The server keeps persistent connections, so a pooler helps the frontend more than the server.

### ClickHouse History Backend (8.0+)

```ini
# zabbix_server.conf
HistoryProvider=clickhouse;value_types="uint,dbl,str,log,text,json",url=http://clickhouse:8123,db=zabbix,username=zabbix,password=<secret>
```

Supported ClickHouse versions for 8.0 are 26.3 to 26.9. `HistoryProvider` also covers Elasticsearch; the older `HistoryStorageURL` settings are deprecated. Existing history is not moved for you, so plan the switch.

### MySQL/MariaDB Tuning

```
innodb_buffer_pool_size = 70-80% RAM
innodb_flush_log_at_trx_commit = 2    # slight durability trade-off
innodb_flush_method = O_DIRECT         # already the default in MySQL 8.4+
```

---

## Housekeeping

The housekeeper process deletes old history, trends, events, and alerts based on retention settings.

**For large deployments:** Use TimescaleDB with the global history and trend overrides enabled, so expired data is dropped by chunk. This is far faster than row-by-row deletion. `HousekeepingFrequency=0` stops automatic runs entirely (it then runs only with `zabbix_server -R housekeeper_execute`), so events and sessions pile up: avoid it unless you partition and schedule cleanup yourself.

**Tune `MaxHousekeeperDelete`** to limit rows deleted per cycle, reducing lock contention during peak hours.

---

## Internal Monitoring

### Key Internal Items

| Item Key | What It Monitors |
|----------|-----------------|
| `zabbix[process,poller,avg,busy]` | Poller process busy % |
| `zabbix[process,trapper,avg,busy]` | Trapper process busy % |
| `zabbix[queue]` | Items delayed in processing queue |
| `zabbix[queue,10m]` | Items delayed > 10 minutes |
| `zabbix[vcache,cache,hits]` | Value cache hits |
| `zabbix[vcache,cache,misses]` | Value cache misses |
| `zabbix[wcache,values]` | Total values processed |
| `zabbix[wcache,history,pused]` | History write cache used % (values waiting for the DB) |
| `zabbix[tcache,cache,pmisses]` | Trend function cache misses % |
| `zabbix[rcache,buffer,pfree]` | Configuration cache free % |
| `zabbix[requiredperformance]` | Required NVPS (new values per second) |

### Health Indicators

- **Queue > 0 (sustained):** Server cannot keep up with polling. Increase the right poller type or reduce item count.
- **Process busy > 70%:** That process type is saturated. Increase count.
- **Value cache misses > 10%:** Increase `ValueCacheSize`.
- **Configuration cache < 10% free:** Increase `CacheSize`.

---

## Common Issues

### "Zabbix agent on host is unreachable"

1. Check agent is running: `systemctl status zabbix-agent2`
2. Check firewall allows port 10050 inbound
3. Check `Server=` directive in agent config includes Zabbix server IP
4. Check hostname matches: agent `Hostname` must match host name in Zabbix frontend

### "Not supported" Items

- Value type mismatch (expecting integer, receiving string)
- Missing UserParameter or plugin on agent
- Permission denied (agent running as non-root, accessing restricted resource)
- Network timeout on remote check

### High Queue / Slow Processing

1. Check `zabbix[process,*,avg,busy]` for saturated processes
2. Check database performance (slow queries, lock contention)
3. Check network latency to monitored hosts
4. Consider adding proxies to distribute load

### Database Growing Too Fast

1. Review history retention settings on items
2. Enable TimescaleDB compression
3. Check for high-frequency items (every 10s) on many hosts
4. Use "Discard unchanged" preprocessing to reduce storage

---

## Monitoring Scale Reference

| Topology | Capacity |
|----------|----------|
| Single server, no proxy | ~5,000 hosts, ~500K checks/min |
| With proxies | Linear scale: 10 proxies x 50K checks/min |
| TimescaleDB | Sustained 100K+ values/second |

Scale depends on hardware, database performance, and item complexity.

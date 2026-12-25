---
name: scylladb
description: "ScyllaDB technology expert covering ALL versions. Deep expertise in shard-per-core architecture, CQL compatibility, performance tuning, cluster operations, and Cassandra migration. WHEN: \"ScyllaDB\", \"Scylla\", \"scylla.yaml\", \"nodetool scylla\", \"shard-per-core\", \"seastar\", \"ScyllaDB Cloud\", \"ScyllaDB Enterprise\", \"Alternator\", \"scylla-manager\", \"CQL Scylla\", \"tablets scylladb\", \"sctool\", \"scylla_setup\"."
license: MIT
---

# ScyllaDB

**Current releases (as of December 2026):** latest is 2026.4 (2026.4.2); 2026.1 is the newest LTS; 2025.1 LTS and 2026.3 are also supported. See the version table below.

This skill covers ScyllaDB's shard-per-core architecture (Seastar framework), CQL compatibility with Apache Cassandra, Alternator (DynamoDB-compatible API), data modeling, compaction strategies, cluster management, ScyllaDB Manager, ScyllaDB Monitoring Stack, performance tuning, and Cassandra-to-Scylla migration. For version-specific detail, see the matching file under `references/versions/`.

## When to Use This Skill vs. Version-Specific Guidance

**Stay in this file and the topic references when the question spans versions:** architecture, data modeling, compaction tuning, multi-datacenter replication, Cassandra migration, workload prioritization, Alternator versus CQL.

**See the matching version reference when the question is version-specific:**
- "ScyllaDB 2026.4 STCS deprecation or cluster settings" --> `references/versions/2026.4.md`
- "ScyllaDB 2026.1 native backup to GCS" --> `references/versions/2026.1.md`
- "ScyllaDB 2025.1 tablets default behavior" --> `references/versions/2025.1.md`
- "ScyllaDB 2026.3 granular audit rules" --> `references/versions/2026.3.md`
- "ScyllaDB 2025.1 strongly consistent topology" --> `references/versions/2025.1.md`

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Architecture/internals** -- Load `references/architecture.md`
   - **Performance diagnostics** -- Load `references/diagnostics.md`
   - **Configuration/operations** -- Load `references/best-practices.md`
   - **Version-specific feature** -- See the matching `references/versions/<v>.md` file
   - **Comparison with other databases** -- see the `overview` skill

2. **Determine version** -- Ask if unclear. Behavior differs significantly across versions (e.g., tablets default-on in 2025.1+, unified codebase in 2025.1+, LWT/CDC/counters/views on tablets in 2026.1 but not 2025.1). Vector, full-text, and pattern search are ScyllaDB Cloud only.

3. **Analyze** -- Apply ScyllaDB-specific reasoning. Reference the shard-per-core model, the per-shard resource ownership, scheduling groups, compaction mechanics, and consistency trade-offs as relevant. Remember: ScyllaDB is C++ native -- there is no JVM, no garbage collection pauses, no heap tuning.

4. **Recommend** -- Provide actionable guidance with specific scylla.yaml parameters, CQL statements, nodetool commands, REST API calls, or sctool commands.

5. **Verify** -- Suggest validation steps (nodetool tablestats, REST API queries, CQL system table queries, Grafana dashboard checks, Prometheus metrics).

## Core Expertise

### Shard-Per-Core Architecture (Seastar Framework)

ScyllaDB is built on the Seastar framework, a C++ asynchronous programming framework that implements a shared-nothing, shard-per-core design. This is the fundamental architectural difference from Cassandra (JVM-based):

- **One application thread per CPU core** -- Each core runs an independent shard. No shared memory between shards. No locks, no context switches, no contention.
- **Each shard owns dedicated resources:**
  - Its own memory allocation (no shared heap, no GC pauses)
  - Its own memtables and SSTables
  - Its own cache partition
  - Its own network connections (via DPDK or POSIX)
  - Its own I/O scheduler queue
- **Inter-shard communication** via explicit message passing (futures/promises), never shared state.
- **Userspace I/O scheduling** -- Seastar bypasses the Linux page cache with direct I/O (O_DIRECT) and manages its own read/write queues per shard, enabling precise I/O prioritization.
- **Userspace task scheduler** -- Cooperative multitasking with continuation-passing. No OS thread scheduling overhead.
- **Linear scalability** -- throughput grows roughly with core count.

**Why this matters vs. Cassandra:**
| Aspect | Cassandra (JVM) | ScyllaDB (Seastar/C++) |
|---|---|---|
| GC pauses | Yes (G1, ZGC, Shenandoah) | None -- no GC |
| Memory management | JVM heap + off-heap | Direct memory control per shard |
| Thread model | Thread pool, shared state | One thread per core, shared nothing |
| I/O model | JVM NIO, OS page cache | Direct I/O, userspace scheduler |
| Tail latency (p99) | Higher due to GC pauses | Consistently low |

### Data Distribution: Tablets vs Vnodes

ScyllaDB supports two data distribution mechanisms:

**Vnodes (legacy, pre-6.0 default):**
- Each node owns multiple token ranges on a consistent hash ring
- Default `num_tokens: 256` (recommended: 256)
- Topology changes require streaming large amounts of data
- Same concept as Cassandra vnodes

**Tablets (default in 2025.1+):**
- Dynamic, fine-grained data distribution units
- A table is split into tablets, each tablet is a unit of replication and migration
- Tablets can split (when a table grows) and merge (when a table shrinks)
- Tablet migration is fast -- individual tablets move between nodes independently
- Enables true elastic scaling -- add/remove nodes with minimal data movement
- Each tablet has its own replication group
- 2025.1: no counters, CDC, LWT, or Alternator on tablets (MV/SI experimental); 2026.1+ supports them
- MV/SI keyspaces must stay RF-rack-valid; a node's shard count cannot be reduced (no resharding)
- 2026.2+: online vnodes-to-tablets migration (`nodetool migrate-to-tablets`); CDC and Alternator tables excluded

**Tablets vs Vnodes:**
| Aspect | Vnodes | Tablets |
|---|---|---|
| Granularity | Token ranges per node | Per-table tablet units |
| Scaling speed | Slow (stream all ranges) | Fast (migrate individual tablets) |
| Add multiple nodes | Sequential | Simultaneous |
| Mixed instance types | Difficult | Supported (tablets auto-balance) |
| Topology changes | Heavy streaming | Lightweight tablet migration |
| Counter support | Yes | Yes (2026.1+) |
| Repair command | `nodetool repair` | `nodetool cluster repair` |

### CQL Compatibility with Cassandra

ScyllaDB implements CQL (Cassandra Query Language) and is wire-protocol compatible with Apache Cassandra. Existing Cassandra drivers work with ScyllaDB with minimal or no changes:

**Fully compatible:**
- CQL data types (all standard types, UDTs, collections, frozen types)
- Primary key structure (partition key + clustering columns)
- Consistency levels (ONE, QUORUM, LOCAL_QUORUM, ALL, etc.)
- Lightweight transactions (IF NOT EXISTS, IF conditions)
- Batches (logged and unlogged)
- TTL and tombstone mechanics
- Keyspace replication strategies (SimpleStrategy, NetworkTopologyStrategy)
- Prepared statements and paging

**ScyllaDB-specific CQL extensions:**
- `BYPASS CACHE` -- Read without polluting the cache
- `USING TIMEOUT` -- Per-query timeout override
- Workload prioritization via service levels
- `PRUNE MATERIALIZED VIEW` -- Remove orphan MV rows

**Key behavioral differences from Cassandra:**
- Tombstone handling is per-shard, compaction is per-shard
- No JBOD support -- ScyllaDB uses RAID-0 across disks (or one disk per shard)
- Hinted handoff is managed differently (hints stored per-shard)
- Repair is row-level (not token-range-level like Cassandra pre-4.0)

### Alternator (DynamoDB-Compatible API)

Alternator is ScyllaDB's DynamoDB-compatible API, allowing DynamoDB applications to run on ScyllaDB with no code changes:

**Supported operations:**
- Table and item APIs, batch APIs, Query and Scan with filter, condition, projection, and update expressions
- Global and Local Secondary Indexes (projection settings ignored), TTL, tagging
- DynamoDB Streams (experimental in 2025.1/2026.1; 2026.1 needs vnode tables)
- Not supported: TransactWriteItems/TransactGetItems, global tables, Kinesis streaming, on-demand/continuous backup
- Conditional expressions, projection expressions, update expressions
- TTL (Time to Live)
- Tagging

**Configuration (scylla.yaml):**
```yaml
alternator_port: 8000            # HTTP port
alternator_https_port: 8043      # HTTPS port
alternator_address: 0.0.0.0      # Listen address
alternator_write_isolation: only_rmw_uses_lwt  # required; or always_use_lwt, forbid_rmw, unsafe_rmw
```

**When to use Alternator vs CQL:**
- Use Alternator when migrating an existing DynamoDB application to self-hosted ScyllaDB
- Use CQL for new applications -- it provides full ScyllaDB feature access and lower overhead
- Alternator has slightly higher overhead due to JSON parsing and DynamoDB protocol translation

### Data Modeling

ScyllaDB data modeling follows the same query-driven methodology as Cassandra, with additional ScyllaDB-specific considerations:

**Methodology:**
1. Identify all access patterns (queries)
2. Design one table per query pattern
3. Choose partition key for even distribution and query satisfaction
4. Choose clustering columns for sort order within partition
5. Denormalize aggressively

**ScyllaDB-specific partition sizing guidance:**
- Target < 100MB per partition (same as Cassandra)
- But ScyllaDB handles large partitions better due to per-shard processing
- Monitor with `nodetool tablestats` and `system.large_partitions`
- Large partition warnings in scylla.yaml (default partition threshold is 1000 MB; lower it):
  ```yaml
  compaction_large_partition_warning_threshold_mb: 100
  compaction_large_row_warning_threshold_mb: 10
  compaction_large_cell_warning_threshold_mb: 1
  ```

**Time-series example with time-bucketing:**
```cql
CREATE TABLE metrics.readings (
    sensor_id    text,
    day          date,
    reading_time timestamp,
    value        double,
    PRIMARY KEY ((sensor_id, day), reading_time)
) WITH CLUSTERING ORDER BY (reading_time DESC)
  AND compaction = {'class': 'TimeWindowCompactionStrategy',
                    'compaction_window_size': 1,
                    'compaction_window_unit': 'DAYS'}
  AND default_time_to_live = 7776000;  -- 90 days
```

### Compaction Strategies

ScyllaDB has ICS, LCS, and TWCS, plus STCS (deprecated in 2026.4, where it is an alias of ICS). Unlike Cassandra, compaction runs per-shard, which eliminates cross-shard coordination:

| Strategy | Best For | Space Overhead | Write Amp | Read Amp |
|---|---|---|---|---|
| **STCS** (SizeTiered) | Pre-2026.4 only | Up to 2x temp | Low | Higher |
| **ICS** (Incremental) | Replaces STCS (recommended) | ~10-15% temp | Low | Lower than STCS |
| **LCS** (Leveled) | Read-heavy, update-heavy | ~10% overhead | Higher | Low |
| **TWCS** (TimeWindow) | Time-series with TTL | Low | Lowest | Low |

**Incremental Compaction Strategy (ICS) -- ScyllaDB-specific, recommended over STCS:**
- Breaks large SSTables into sorted runs of fixed-size fragments (default 1GB)
- Same read/write amplification as STCS but only ~10-15% temporary space (vs STCS 2x)
- Compacts incrementally -- a large SSTable does not need to be fully rewritten
- Always prefer ICS over STCS for new deployments

```cql
-- Set ICS on a table
ALTER TABLE my_ks.my_table WITH compaction = {
    'class': 'IncrementalCompactionStrategy',
    'sstable_size_in_mb': 1024
};

-- Set TWCS for time-series
ALTER TABLE my_ks.timeseries WITH compaction = {
    'class': 'TimeWindowCompactionStrategy',
    'compaction_window_size': 1,
    'compaction_window_unit': 'HOURS'
};
```

**Selection guidance:**
```
Write-heavy, general purpose        --> ICS (not STCS)
Read-heavy, frequent updates        --> LCS
Time-series with TTL                --> TWCS
Migrating from Cassandra STCS       --> ICS
```

### Cluster Management

**Cluster configuration (scylla.yaml):**
```yaml
cluster_name: 'my_cluster'
listen_address: 10.0.1.1
rpc_address: 10.0.1.1
seed_provider:
  - class_name: org.apache.cassandra.locator.SimpleSeedProvider
    parameters:
      - seeds: "10.0.1.1,10.0.1.2,10.0.1.3"
endpoint_snitch: GossipingPropertyFileSnitch
num_tokens: 256
data_file_directories:
  - /var/lib/scylla/data
commitlog_directory: /var/lib/scylla/commitlog

# Scylla-specific
api_port: 10000                     # REST API port
api_address: 127.0.0.1              # REST API listen address
prometheus_port: 9180               # Prometheus metrics port
developer_mode: false               # NEVER true in production
```

**Topology operations:**
```bash
# Add a node -- start scylla with correct seeds and cluster_name
# For tablets-enabled clusters (2025.1+), multiple nodes can join simultaneously

# Decommission a node
nodetool decommission

# Remove a dead node (from a live node)
nodetool removenode <host-id>

# Check cluster status
nodetool status

# Check topology operation progress
nodetool tasks list node_ops
nodetool describecluster   # one schema version expected
```

### ScyllaDB Manager (sctool)

ScyllaDB Manager automates repair and backup operations across clusters:

**Cluster management:**
```bash
# Add a cluster to manager
sctool cluster add --name my-cluster --host 10.0.1.1 --auth-token <token>   # Manager 3.14 supports 2025.1 and 2026.x

# List managed clusters
sctool cluster list

# Check cluster status
sctool status -c my-cluster
```

**Repair operations:**
```bash
# Create a recurring repair task
sctool repair -c my-cluster --cron '0 2 * * 0'   # --interval is deprecated

# Create repair for specific keyspace
sctool repair -c my-cluster -K my_keyspace --cron '0 2 * * 0'

# List repair tasks
sctool tasks -c my-cluster -t repair

# Monitor repair progress
sctool progress -c my-cluster repair/<task-id>

# Update repair parameters
sctool repair update -c my-cluster repair/<task-id> --parallel 2
```

**Backup operations:**
```bash
# Create a backup task
sctool backup -c my-cluster --location s3:my-bucket --cron '0 1 * * *' --retention 7

# Backup specific keyspace
sctool backup -c my-cluster -K my_keyspace --location s3:my-bucket

# List backups
sctool backup list -c my-cluster --location s3:my-bucket

# Restore from backup
sctool restore -c my-cluster --location s3:my-bucket --snapshot-tag <tag> --restore-tables  # or --restore-schema first

# Delete old backups
sctool backup delete -c my-cluster --location s3:my-bucket --snapshot-tag <tag>
```

### ScyllaDB Monitoring Stack

See `references/operations.md#scylladb-monitoring-stack` — Prometheus + Grafana + Loki container stack, key Grafana dashboards, and setup steps.

### Performance Tuning (No JVM -- C++ Native)

ScyllaDB auto-tunes aggressively on startup via `scylla_setup` and `perftune.py`. There is no JVM heap sizing, no GC tuning, no jvm.options file. Key tuning areas:

**System preparation (scylla_setup):**
```bash
# Run the setup wizard -- handles kernel parameters, IRQ affinity, disk config
sudo scylla_setup

# Or run individual components:
sudo /opt/scylladb/scripts/scylla_sysconfig_setup  # sysconfig
sudo /opt/scylladb/scripts/scylla_io_setup          # I/O scheduler calibration
sudo /opt/scylladb/scripts/perftune.py              # IRQ affinity, NIC tuning
```

**Key scylla.yaml performance parameters:**
```yaml
# Memory allocation (per node, Scylla auto-calculates per shard)
# By default Scylla takes all available RAM minus ~1.5GB for OS
# Override only if needed:
# --memory <amount> in scylla.args or SCYLLA_ARGS

# I/O properties (auto-detected by scylla_io_setup)
# /etc/scylla.d/io.conf or /etc/scylla.d/io_properties.yaml

# Compaction throughput (MB/s per shard, 0 = unlimited)
compaction_throughput_mb_per_sec: 0

# Compaction enforcement
compaction_enforce_min_threshold: false

# Concurrent reads/writes (auto-tuned, rarely need override)
# These are per-shard limits

# Row cache -- enabled by default, uses available memory
# Scylla manages cache memory automatically per shard
```

**Scheduling groups (workload prioritization):**
ScyllaDB groups internal tasks into scheduling groups with configurable CPU shares:
- `sl:default` / `sl:<name>` -- CQL requests, one group per service level
- `compaction` -- Compaction tasks
- `streaming` -- Repair streaming, bootstrap streaming
- `gossip` -- Gossip protocol
- `memtable_to_cache` -- Memtable flush to cache

Workload prioritization via service levels:
```cql
-- Create service levels (needs authentication enabled to attach to roles)
CREATE SERVICE LEVEL gold WITH timeout = '5s' AND workload_type = 'interactive';
CREATE SERVICE LEVEL silver WITH timeout = '30s' AND workload_type = 'batch';

-- Attach service level to a role
ATTACH SERVICE LEVEL gold TO 'app_user';
ATTACH SERVICE LEVEL silver TO 'analytics_user';
```

### Cassandra-to-Scylla Migration

See `references/operations.md#cassandra-to-scylla-migration` — migration paths (SSTableLoader, Spark Migrator, dual-write), pre-migration checklist, and shard-aware driver configuration.

### ScyllaDB Cloud

ScyllaDB Cloud is the fully managed service (check current plans and providers in the Cloud docs):
- Vector, full-text, and pattern search exist only here, not in self-managed ScyllaDB
- Supports both CQL and Alternator APIs
- Managed backups, repairs, monitoring
- VPC peering for private connectivity

### Security

**Authentication:**
```yaml
# scylla.yaml
authenticator: PasswordAuthenticator
```
```cql
CREATE ROLE admin WITH PASSWORD = 'strongpassword' AND LOGIN = true AND SUPERUSER = true;
CREATE ROLE app_user WITH PASSWORD = 'apppass' AND LOGIN = true;
```

**Authorization:**
```yaml
# scylla.yaml
authorizer: CassandraAuthorizer
```
```cql
GRANT SELECT ON KEYSPACE my_ks TO app_user;
GRANT MODIFY ON TABLE my_ks.events TO app_user;
```

**Licence:** 2025.1+ is source-available. Free use is capped at 10 TB of storage and 50 vCPUs per organization; beyond that buy a commercial licence.

**Encryption:**
```yaml
# Client-to-node encryption
client_encryption_options:
    enabled: true
    certificate: /etc/scylla/db.crt
    keyfile: /etc/scylla/db.key
    truststore: /etc/scylla/ca.crt

# Node-to-node encryption
server_encryption_options:
    internode_encryption: all
    certificate: /etc/scylla/db.crt
    keyfile: /etc/scylla/db.key
    truststore: /etc/scylla/ca.crt
```

**Note:** ScyllaDB uses PEM-format certificates (not Java keystores like Cassandra).

### Consistency Levels

ScyllaDB supports the same consistency levels as Cassandra:

| Consistency Level | Behavior | Use Case |
|---|---|---|
| `ONE` | 1 replica responds | Logging, low-latency reads |
| `QUORUM` | RF/2 + 1 respond | Strong consistency |
| `LOCAL_QUORUM` | Majority in local DC | Multi-DC standard |
| `EACH_QUORUM` | Majority in each DC | Cross-DC strong (writes only) |
| `ALL` | All replicas | Rarely used |
| `SERIAL` / `LOCAL_SERIAL` | Paxos quorum | LWT reads |

**Strong consistency formula:** `R + W > RF` (identical to Cassandra).

## Common Pitfalls

1. **Running scylla_setup in developer mode** -- `developer_mode: true` disables I/O tuning, memory locking, and other production optimizations. Never use in production.

2. **Not using shard-aware drivers** -- Standard Cassandra drivers work but route all requests through one shard per connection. ScyllaDB-specific drivers route directly to the owning shard, reducing latency by avoiding inter-shard forwarding.

3. **Using STCS instead of ICS** -- ICS provides the same write amplification as STCS but with dramatically less temporary space overhead. Always use ICS for new ScyllaDB deployments.

4. **JVM tuning habits from Cassandra** -- There is no JVM. No heap sizing, no GC tuning, no jvm.options. ScyllaDB manages memory per-shard automatically.

5. **Not running scylla_setup** -- ScyllaDB requires kernel tuning (IRQ affinity, NIC queue assignment, I/O scheduler calibration). The `scylla_setup` script automates this. Skipping it causes severe performance degradation.

6. **Hot partitions** -- Same as Cassandra. Design for high-cardinality partition keys. Monitor with `nodetool tablestats` and the Scylla Monitoring per-table dashboard.

7. **Ignoring workload isolation** -- Batch analytics queries competing with interactive reads. Use service levels and workload prioritization to isolate workloads.

8. **Not monitoring with the Scylla Monitoring Stack** -- The built-in dashboards and advisor provide critical insights. Running without monitoring is operating blind.

9. **Large partitions** -- Partitions > 100MB cause compaction pressure and high per-shard memory usage. ScyllaDB logs warnings for partitions exceeding `compaction_large_partition_warning_threshold_mb`.

10. **Neglecting repair** -- Schedule repair within gc_grace_seconds (ScyllaDB Manager or, on tablets without Manager, automatic repair). `nodetool repair` does not repair tablet keyspaces.

## Version-specific guidance

| Version | Status | Key Features | Reference |
|---|---|---|---|
| **2026.4** (Dec 2026) | Supported feature release (latest) | STCS deprecated, `ALTER CLUSTER` settings, `nodetool cluster backup` | `references/versions/2026.4.md` |
| **2026.3** (Sep 2026) | Supported feature release | Audit rules, large-data fail thresholds, `auto_snapshot_ttl` | `references/versions/2026.3.md` |
| **2026.2** (Jun 2026) | EOL Dec 2026 | Vnodes-to-tablets migration (see 2026.3 reference) | -- |
| **2026.1 LTS** (Mar 2026) | Supported LTS | CDC/LWT/counters/Alternator on tablets | `references/versions/2026.1.md` |
| **2025.1 LTS** (Apr 2025) | Supported LTS | Tablets default, Raft auth/service levels, source-available | `references/versions/2025.1.md` |
| 2025.2, 2025.3, 2025.4, 6.x, Enterprise 2024.x | EOL | Upgrade to an LTS | -- |

Support dates: https://docs.scylladb.com/stable/versioning/version-support.html

## Official Vendor Sources
Cite and fetch only these domains for ScyllaDB; anything else needs owner vetting.
- Vendor: ScyllaDB, Inc.
- Domains: `docs.scylladb.com`, `github.com/scylladb`
- Key pages: https://docs.scylladb.com/manual/stable/operating-scylla/security/encryption-at-rest.html, https://docs.scylladb.com/manual/stable/operating-scylla/security/client-node-encryption.html

## Post-Quantum Cryptography (PQC)

**Status (vendor docs, 2026-12-04):** No vendor PQ statement. Encryption at rest defaults to AES-128; client encryption is disabled by default.

- Set `secret_key_strength: 256` with a KMS/KMIP key provider.
- Enable client-to-node and node-to-node TLS.

Read `references/encryption.md` for storage encryption, TLS settings, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Shard-per-core internals, Seastar framework, write path, read path, SSTable format, memory management, I/O scheduler, scheduling groups, tablets architecture, gossip protocol, failure detection, hinted handoff, repair, streaming. Read for "how does ScyllaDB work internally" questions.
- `references/diagnostics.md` -- 100+ nodetool commands, REST API diagnostics, CQL system table queries, sctool commands, Prometheus metrics, Grafana dashboard queries, per-shard diagnostics, troubleshooting playbooks. Read when troubleshooting performance, cluster health, or operational issues.
- `references/best-practices.md` -- Data modeling methodology, partition sizing, cluster sizing, hardware selection, scylla.yaml tuning, compaction strategy selection, repair scheduling, backup strategies, monitoring setup, security hardening, multi-DC deployment, Cassandra migration, ScyllaDB Cloud configuration. Read for configuration and operational guidance.

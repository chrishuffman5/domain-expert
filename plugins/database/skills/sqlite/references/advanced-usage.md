# SQLite Advanced Usage

## ATTACH DATABASE

```sql
-- Attach a second database
ATTACH DATABASE 'analytics.db' AS analytics;

-- Cross-database query
SELECT u.name, a.event_type, a.ts
FROM main.users u
JOIN analytics.events a ON u.id = a.user_id;

-- Cross-database INSERT
INSERT INTO analytics.summary
SELECT date, count(*) FROM main.events GROUP BY date;

-- List attached databases
PRAGMA database_list;

-- Detach
DETACH DATABASE analytics;
```

**Limitations:** Atomic transactions across attached databases require a rollback journal mode (not WAL), and the main database must not be `:memory:`. In WAL mode, transactions are atomic per-database but not across databases.

## SQLite WASM

SQLite compiles to WebAssembly for browser and server-side JavaScript deployment:

```javascript
// Official npm package: @sqlite.org/sqlite-wasm
import sqlite3InitModule from '@sqlite.org/sqlite-wasm';

const sqlite3 = await sqlite3InitModule();
const db = new sqlite3.oo1.DB('/mydb.sqlite3', 'ct');

db.exec("CREATE TABLE IF NOT EXISTS t(a, b)");
db.exec("INSERT INTO t(a, b) VALUES (1, 'hello')");

const rows = [];
db.exec({
  sql: "SELECT * FROM t",
  rowMode: 'object',
  callback: (row) => rows.push(row)
});

db.close();
```

`oo1.DB` as shown is not persisted in the browser. For OPFS use `sqlite3.oo1.OpfsDb` from a Worker thread (the page needs `SharedArrayBuffer`), or the SAH Pool VFS.

**Persistence options:**
- **Origin Private File System (OPFS):** Best performance, supported in Chrome, Firefox, Safari (2025+)
- **IndexedDB VFS:** Broader browser support, slower
- **In-memory only:** No persistence, fastest
- **OPFS via SAH Pool:** High-performance OPFS using SQLite Access Handle Pool VFS

## Ecosystem

**Litestream** (v0.5.21 as of December 2026; project labels itself beta) -- Streaming replication for SQLite:
- Continuously replicates WAL changes to S3, GCS, Azure Blob, SFTP, or local filesystem
- Asynchronous: commits not yet synced to the replica are lost if the host dies
- One replica per database (`replica:`); multiple replicas were removed
- VFS extension can query a replica in object storage without a local restore (its write mode is experimental)
- LTX format with hierarchical compaction for efficient storage

**rqlite** (v10.11.0, 2026-12-24) -- Fault-tolerant distributed SQLite:
- Uses Raft consensus for multi-node replication
- HTTP API for reads and writes
- Change Data Capture (CDC) for streaming changes to external systems
- Automatic leader election and failover
- Best for applications needing HA without complex infrastructure

**Turso / libSQL** -- SQLite fork and managed platform:
- libSQL: Open-contribution SQLite fork with embedded replicas, native vector search, WASM UDFs, and `BEGIN CONCURRENT` for multi-writer support
- Turso Database: SQLite-compatible database rewritten in Rust with native async, concurrent writes, and bi-directional sync
- Turso Cloud: Managed edge database service with copy-on-write branching

**Cloudflare D1** -- Managed SQLite at the edge:
- Managed databases that use SQLite's SQL semantics
- Global read replication is a distinct feature; do not assume reads are replicated unless it is set up (https://developers.cloudflare.com/d1/best-practices/read-replication/)
- Integrated with Cloudflare Workers

**SQLite tools:**
- `sqlite3` -- Command-line shell
- `.diskused` (CLI, 3.54+) -- Page-level storage analysis; replaces the deprecated `sqlite3_analyzer`
- `sqldiff` -- Database differencing tool
- `sqlite3_rsync` -- Efficient database synchronization (page-level rsync for SQLite)

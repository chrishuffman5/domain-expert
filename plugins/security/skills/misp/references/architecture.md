# MISP Architecture Reference

Describes MISP 3.0 (3.0.2 current as of December 2026). 3.0 stores each distinct attribute value once in `attribute_values`; the API, exports and sync formats are unchanged from 2.5.

## Server Architecture

### Components

```
MISP Web Application (PHP / CakePHP)
    ↓
MISP REST API (same PHP application, JSON responses)
    ↓
MariaDB 10.11+ / MySQL 8.4+ / PostgreSQL 16+
    ↓
Redis (caching, background job queue)
    ↓
Background workers (SimpleBackgroundJobs under Supervisor)
    ↓
Optional: misp-modules (Python enrichment service)
```

### Process Architecture

**Web/API process:**
- PHP-FPM running the MISP CakePHP application
- Handles all HTTP requests (web UI and API)
- Writes to the database, reads from Redis cache

**Background worker queues** (Supervisor programs):
`default`, `prio`, `email`, `cache`, `update`, `scheduler`.

**Worker monitoring:**
`Administration > Workers` shows which workers are running; restart stuck workers there or with `supervisorctl`.

### Database

**Key tables:**

| Table | Content |
|---|---|
| `events` | Event metadata (info, date, distribution, threat_level, analysis) |
| `attributes` | All attributes (type, to_ids, event_id, object_id) |
| `attribute_values` | Distinct attribute values (3.0) |
| `tags` | Tag definitions |
| `event_tags` | Mapping of tags to events |
| `attribute_tags` | Mapping of tags to attributes |
| `default_correlations` / `no_acl_correlations` | Pre-computed correlations (depending on the correlation engine) |
| `taxii_servers` | TAXII push targets |
| `objects` | MISP objects (containers for attributes) |
| `object_references` | Relationships between objects |
| `feeds` | Feed configurations |
| `sharing_groups` | Sharing group definitions |
| `organisations` | Organization registry |
| `users` | User accounts |
| `servers` | Remote MISP instance connections |

**Database sizing:** do not use fixed rules of thumb. Measure a peak workload and use the capacity method at https://circl.lu/doc/misp/requirements/

### Performance Tuning

**MariaDB/MySQL tuning for MISP (starting points, measure before keeping):**
```ini
# /etc/mysql/my.cnf
[mysqld]
innodb_buffer_pool_size = 4G
innodb_flush_log_at_trx_commit = 2  # Performance tradeoff: less durable but faster
max_connections = 200
```
**Redis:** Redis holds the background job queues as well as caches. Size memory with headroom so that nothing needs to be evicted.

**PHP-FPM:**
- `pm.max_children = 20` (adjust per available CPU/memory)
- `request_terminate_timeout = 300` (allow long API requests to complete)

---

## Correlation Engine (Internals)

### Correlation Process

When an attribute is saved, MISP looks for other attributes with the same value in other events (by value, not restricted to the same type) and stores the links. Composite types can correlate on both parts.

- Types such as `comment`, `http-method`, `counter`, `integer`, `float`, `port` never correlate
- CIDR containment and ssdeep fuzzy matching run only when `MISP.enable_advanced_correlations` is on (off by default)
- `MISP.correlation_engine`: `default` enforces access control; the No ACL engine is leaner and only for single-organisation endpoint instances

### Correlation Performance

Correlation is the most expensive operation, and high-volume feed ingestion can create a backlog.

**Optimizations:**
1. **Correlation exclusions**: exclude common benign values (public DNS resolvers, CDN addresses)
2. **Disable correlation** per attribute or event for noisy data
3. **`MISP.correlation_limit`**: stop correlating extremely frequent values
4. **Split very large events**

**Correlation exclusion management:**
`Correlation Exclusions` in the web UI

### Over-Correlation Problem

Over-correlation occurs when a very common value (e.g., a CDN IP shared by thousands of legitimate and malicious sites) correlates everything to everything.

Signs of over-correlation:
- Event showing hundreds of correlated events (suspicious -- too many)
- Performance slowdown on event view (rendering thousands of correlation links)

Solution:
1. Add the problematic value to correlation exclusions
2. For existing correlations: recorrelate (`Console/cake Admin jobGenerateCorrelation`; resource-intensive, run off-hours)

---

## Feed Architecture

### Feed Types and Data Flow

**MISP JSON feed:**
```
Remote URL (HTTPS)
  → Manifest.json (list of event UUIDs + last-modified timestamps)
  → Per-event JSON files (one per event UUID)
  → MISP parses and imports as events or caches for attribute lookup
```

**CSV feed:**
```
Remote URL (HTTPS)
  → Single CSV file (columns: value, type, comment, tags, etc.)
  → MISP creates attributes or caches for lookup
```

**Freetext feed:**
```
Remote URL (HTTPS)
  → Text document; MISP extracts indicators with the freetext parser
  → MISP creates attributes or caches for lookup
```

There is no TAXII feed type; TAXII import is a misp-modules import module (`taxii21`).

### Feed Caching Architecture

Feed caching stores attribute values locally for fast lookup without creating full events.

**Cache storage:** Redis (for fast in-memory lookup)

**Cache structure:**
- One Redis set per feed, `misp:feed_cache:<feed_id>`, holding MD5 hashes of values (internal detail; do not script against it)

**When cache is checked:**
- When viewing attributes, MISP looks the values up in the cached sets and shows which feeds contain them

**Cache refresh:**
- Manual: `Sync Actions > Feeds > [Feed] > Fetch Now`
- Automated via cron: `sudo -u www-data /var/www/MISP/app/Console/cake Server cacheFeed <user_id> all`
- Recommended: Daily cron for all feeds

---

## User and Organization Model

### Roles

| Role (default) | Permissions |
|---|---|
| admin | Site administration, all functions |
| Org Admin | Manage own organisation and its users; publish |
| User | Create and edit own organisation's events; cannot publish |
| Publisher | User rights plus publish |
| Sync user | Publish and synchronise (machine-to-machine) |
| Read Only | View only |

**Sync User accounts:** Create a dedicated Sync User account for machine-to-machine API access and server synchronization. Use role-specific API keys; do not use admin credentials for automation.

### Multi-Organization Model

MISP supports multiple organizations on one instance:

**Use case:** An ISAC host running MISP for multiple member organizations
- Each member organization has its own set of users
- Org-level isolation: Events marked "Your Organisation Only" are visible only to that org's users
- Community sharing: Events marked "This Community Only" visible to all orgs on the instance
- Sharing groups: Explicitly name which orgs can see specific events

**Global admin vs. Org admin:**
- Global admin: Can see all events on the instance (regardless of distribution)
- Org admin: Can only see events their org has access to

---

## Synchronization Protocol

### Event UUID Deduplication

Every MISP event has a UUID (RFC 4122). When syncing:
1. Source instance sends event UUIDs and modification timestamps
2. Target instance checks: "Do I have this UUID? Is my copy newer?"
3. If target has older copy (or no copy): Pull the full event
4. If target has same or newer: Skip (no update needed)

This ensures:
- Same event shared by multiple paths (A→B→C and A→C) only creates one copy
- Updates are idempotent; re-syncing doesn't duplicate events

### Push Synchronization

When a publisher triggers "Publish" on an event:
1. MISP background worker picks up the publish task
2. Worker iterates over all configured sync servers
3. For each server: Filter events by server-specific sync rules
4. If event passes filters: POST event to remote server's API
5. Remote server imports event; runs correlation

**Selective push:**
Configure per-server push filters:
`Administration > Servers > [Server] > Edit > Push Rules`
- Only push events tagged with specific tags
- Don't push events below certain threat level

### Pull Synchronization

Manual or scheduled pull:
1. MISP requests manifest from remote server (`GET /events/index.json`)
2. Compare manifest against local index
3. Pull events that are new or updated
4. Import and correlate

**Scheduled pull:**
```bash
# Root crontab: hourly pull from server ID 1 as the given MISP user
0 * * * * sudo -u www-data /var/www/MISP/app/Console/cake Server pull <user_id> 1
```

---

## STIX Export Pipeline

### Event → STIX 2.1 Conversion

MISP to STIX mapping:

| MISP | STIX 2.1 |
|---|---|
| Event | `report` (containing all objects) + `bundle` |
| Attribute (ip-dst, to_ids=true) | `indicator` (with STIX pattern) |
| Attribute (ip-dst, to_ids=false) | `observed-data` + `network-traffic` SCO |
| Object (file) | `file` observable object |
| Galaxy (Threat Actor) | `threat-actor` |
| Galaxy (ATT&CK technique) | `attack-pattern` |
| Tag (tlp:amber) | `marking-definition` (TLP:AMBER) |
| Attribute association | `relationship` |

**STIX Pattern generation:**
For `to_ids=True` attributes, MISP generates STIX patterns:
- `ip-dst: 198.51.100.42` → `[ipv4-addr:value = '198.51.100.42']`
- `domain: evil.com` → `[domain-name:value = 'evil.com']`
- `sha256: abc123...` → `[file:hashes.SHA-256 = 'abc123...']`
- `url: http://evil.com/path` → `[url:value = 'http://evil.com/path']`

### TAXII Push Setup

MISP does not host a TAXII server. It pushes STIX 2.1 to a TAXII 2.1 collection (for example on MISP/OpenTAXII):

1. Install `misp-stix` and `taxii2-client` in the Python environment named by `MISP.python_bin`
2. As site admin, add the target under TAXII Servers with its collection and filters
3. Push manually or via a scheduled task, with a running background worker

Walkthrough: https://circl.lu/doc/misp/taxii/

---

## Performance and Scaling

### Horizontal Scaling

MISP does not natively support horizontal scaling (no built-in clustering). Options:

**For high availability:**
- Database primary/replica setup with tested failover
- Load balancer with session persistence (all requests from one user go to same PHP-FPM server)
- Redis Sentinel for Redis HA

**For high ingestion throughput:**
- Increase background worker count
- Separate worker instances (dedicated VM for workers vs. web)
- Adjust Redis max memory and worker concurrency

### Feed Import Performance

Large feed imports (1M+ attributes) can saturate workers.

**Optimization strategy:**
1. Schedule large feed imports during off-hours
2. Use feed caching mode (cache-only, don't create events) for high-volume OSINT feeds
3. Increase worker processes for the relevant queue (`numprocs` in the Supervisor program)

### Large Deployments

Do not hand-partition or alter MISP tables: upgrades own the schema (3.0 tracks it in `schema_migrations`). Scale by sizing the database buffer pool and storage, separating database, Redis and workers, and using the project guide: https://www.misp-project.org/misp-performance-tuning/

---

## Security Hardening

### API Key Management

- API keys (advanced auth keys) are stored hashed in the database
- Rotate API keys regularly: `My Profile > Auth Key > Add Authentication Key`
- Create separate API keys per integration (not one shared key for all tools)
- Set key expiry dates for integration keys

### Network Hardening

MISP web interface should NOT be publicly accessible:
- Place behind VPN or IP allowlist
- TLS with valid certificate (Let's Encrypt acceptable)
- Reverse proxy (nginx recommended) in front of PHP-FPM
- Rate limiting on API endpoints (nginx rate limiting)

### Instance Hardening

```bash
# Disable unused features in MISP config
# /var/www/MISP/app/Config/config.php
'MISP' => [
    'disable_emailing' => false,  // false = e-mail is sent
    'block_event_alert' => false,
    'block_old_event_alert' => false,
]
```

Key settings to review:
- `allow_complex_filters`: If not needed, disable to reduce DoS attack surface
- `disable_emailing`: Leave `false` if you need alert notifications
- `disable_auto_logout`: Set to false (auto logout after inactivity)
- `Session.timeout`: in **minutes** (for example 60); `0` expires sessions immediately

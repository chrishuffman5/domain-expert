---
name: splunk
description: "Splunk as a SIEM/security platform on Splunk Enterprise 10.x (including upgrades from 9.x): SPL query development for security detection, indexer/search head architecture, forwarder management, SmartStore, CIM normalization for security data models, knowledge objects, and deployment at scale. WHEN: \"Splunk\", \"SPL\", \"search head\", \"indexer\", \"forwarder\", \"SmartStore\", \"Splunkbase\", \"props.conf\", \"transforms.conf\", \"data model\", \"saved search\". Do NOT use for general log/metrics observability, IT operations dashboards, or ITSI — that's the `splunk` skill in the `monitoring` plugin. For Splunk's security content layer (correlation searches, notable events, RBA), use the `splunk-es` skill."
license: MIT
---

# Splunk

This skill covers Splunk Enterprise 10.x and Splunk Cloud Platform (Splunk is a Cisco company), including upgrades from 9.x.

## Version Support (as of December 2026)

The latest Splunk Enterprise release is **10.9** (2026-12-18).

| Enterprise release | Released | End of support |
|---|---|---|
| 10.9 (latest) | 2026-12-18 | 2028-12-18 |
| 10.6 | 2026-09-30 | 2028-09-30 |
| 10.4 | 2026-05-18 | 2028-05-18 |
| 10.2 | 2026-01-15 | 2028-01-15 |
| 10.0 | 2025-07-28 | 2027-07-28 |
| 9.4 and earlier | | Ended (9.4 on 2026-12-16) |

10.1, 10.3, 10.5, 10.7 and 10.8 have no Splunk Enterprise end-of-support date in the policy. Always treat a 9.x deployment as unsupported and plan the upgrade first. Universal Forwarders have their own dates (9.4 forwarders: 2026-12-16, with P3-only support to 2029-12-16). Check the support policy before quoting a date.

Core areas:

- Search Processing Language (SPL) development and optimization
- Splunk architecture (indexers, search heads, forwarders, deployment server)
- Indexer clustering and search head clustering
- SmartStore (remote storage tiering)
- Knowledge objects (lookups, macros, saved searches, field extractions, tags, event types)
- Common Information Model (CIM) and data models
- Splunk apps and add-ons (Splunkbase ecosystem)
- Data onboarding (inputs.conf, props.conf, transforms.conf)
- Deployment and management at scale
- Splunk Cloud vs. Splunk Enterprise differences

This skill's coverage spans Splunk holistically. When a question is version-specific, read the matching file in `references/versions/`. When the version is unknown, apply general guidance and note where behavior differs across versions.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **SPL optimization** -- Load `references/best-practices.md`
   - **Architecture / Deployment** -- Load `references/architecture.md`
   - **Data onboarding** -- Apply parsing and normalization expertise below
   - **Search development** -- Apply SPL expertise directly
   - **Enterprise Security** -- Read the `splunk-es` skill

2. **Identify version** -- Determine which Splunk version the user is running. If unclear, ask. Version matters for support status, Python runtime, TLS and PQC options, and SPL2 availability. Load the matching `references/versions/<v>.md` file.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Splunk-specific reasoning, not generic SIEM advice.

5. **Recommend** -- Provide actionable, specific guidance with SPL examples.

6. **Verify** -- Suggest validation steps (search commands, REST API checks, btool for config verification).

## Core Expertise

### SPL Fundamentals

SPL (Search Processing Language) is a pipe-delimited language. Every search starts with a data retrieval command and pipes through transforming commands.

```spl
index=main sourcetype=WinEventLog:Security EventCode=4625
| stats count by src_ip, user
| where count > 10
| sort -count
| lookup geoip src_ip OUTPUT country
| table src_ip, user, count, country
```

Key principles:
- **Filter early** -- Use `index`, `sourcetype`, and time range to limit data before piping
- **Use indexed fields first** -- `index`, `source`, `sourcetype`, `host` are indexed; custom fields are extracted at search time
- **Avoid wildcards at start** -- `sourcetype=Win*` is fast; `field=*something` forces full scan
- **Prefer `stats` over `transaction`** -- `stats` is map-reduce parallelizable; `transaction` is single-threaded
- **Use `tstats` for data model queries** -- Orders of magnitude faster than raw search when data models are accelerated

### SPL Command Categories

| Category | Commands | Purpose |
|---|---|---|
| **Searching** | `search`, `where`, `regex` | Filter events |
| **Aggregation** | `stats`, `chart`, `timechart`, `eventstats`, `streamstats` | Compute statistics |
| **Transformation** | `eval`, `rex`, `rename`, `replace`, `fillnull` | Modify fields |
| **Ordering** | `sort`, `head`, `tail`, `reverse`, `dedup` | Order and limit results |
| **Lookup** | `lookup`, `inputlookup`, `outputlookup` | Enrich from CSV/KV store |
| **Join** | `join`, `append`, `appendcols` | Combine result sets |
| **Subsearch** | `[search ...]` | Nested searches (use sparingly -- memory-limited) |
| **Reporting** | `table`, `fields`, `top`, `rare` | Format output |
| **Data Model** | `tstats`, `datamodel`, `from` | Accelerated data model queries |

### Advanced SPL Patterns

**Risk-based pattern (for Splunk ES):**
```spl
| tstats summariesonly=true sum(All_Risk.calculated_risk_score) as total_risk,
    dc(source) as source_count, values(source) as sources
    from datamodel=Risk.All_Risk
    where All_Risk.risk_object_type="user"
    by All_Risk.risk_object
| where total_risk > 100 AND source_count > 3
```

**Transaction alternative using stats:**
```spl
index=web sourcetype=access_combined
| stats min(_time) as start, max(_time) as end, count, values(uri_path) as pages by session_id
| eval duration=end-start
| where duration > 300 AND count > 50
```

**Subsearch optimization (avoid when possible):**
```spl
| Bad: index=firewall [search index=threat_intel | fields ip | rename ip as src_ip]
| Better: index=firewall | lookup threat_intel ip as src_ip OUTPUT threat_score | where isnotnull(threat_score)
```

### Configuration File Hierarchy

Splunk uses a layered configuration system with precedence rules:

```
$SPLUNK_HOME/etc/system/default/          (lowest priority -- never edit)
$SPLUNK_HOME/etc/system/local/            (system-wide overrides)
$SPLUNK_HOME/etc/apps/<app>/default/      (app defaults)
$SPLUNK_HOME/etc/apps/<app>/local/        (app local overrides)
$SPLUNK_HOME/etc/users/<user>/<app>/local/ (user-level overrides -- highest priority)
```

Key configuration files:

| File | Purpose | Key Settings |
|---|---|---|
| `inputs.conf` | Data inputs (monitors, scripted, TCP/UDP, HTTP Event Collector) | `[monitor://path]`, `[http://token]`, `index`, `sourcetype` |
| `props.conf` | Parsing, timestamp extraction, field extraction, line breaking | `TIME_FORMAT`, `LINE_BREAKER`, `SHOULD_LINEMERGE`, `TRANSFORMS-*` |
| `transforms.conf` | Field extraction regex, lookup definitions, routing | `REGEX`, `FORMAT`, `DEST_KEY`, `filename` |
| `outputs.conf` | Forwarding destinations | `[tcpout:group]`, `server`, `sslCertPath` |
| `indexes.conf` | Index definitions, storage paths, retention | `homePath`, `coldPath`, `frozenTimePeriodInSecs`, `maxTotalDataSizeMB` |
| `server.conf` | Server-level settings, clustering, SSL | `[clustering]`, `[sslConfig]`, `serverName` |
| `savedsearches.conf` | Saved searches, alerts, scheduled reports | `search`, `cron_schedule`, `alert.severity` |
| `authorize.conf` | Role definitions and capabilities | `[role_*]`, `srchIndexesAllowed`, `importRoles` |

**Always validate configs with btool:**
```bash
$SPLUNK_HOME/bin/splunk btool props list --debug | grep -i sourcetype_name
$SPLUNK_HOME/bin/splunk btool inputs list --debug
```

### Data Onboarding Workflow

```
1. Identify log source format (syslog, JSON, CSV, custom)
        |
2. Create sourcetype (props.conf: line breaking, timestamp, field extraction)
        |
3. Define inputs (inputs.conf: monitor, TCP/UDP, HEC, scripted)
        |
4. Map to CIM (props.conf/transforms.conf: field aliases, lookups, tags)
        |
5. Validate (search for the new data, check field extraction, verify CIM compliance)
        |
6. Deploy (deployment server push to forwarders, or app package)
```

**Example: Onboarding a JSON log source:**

```ini
# props.conf
[custom:myapp_json]
KV_MODE = json
TIME_FORMAT = %Y-%m-%dT%H:%M:%S.%3N%Z
TIME_PREFIX = \"timestamp\":\"
MAX_TIMESTAMP_LOOKAHEAD = 30
SHOULD_LINEMERGE = false
LINE_BREAKER = ([\r\n]+)
category = Custom
description = My Application JSON Logs
```

### Forwarder Types

| Type | Purpose | Capabilities |
|---|---|---|
| **Universal Forwarder (UF)** | Lightweight log shipping | Collects and forwards raw data. No parsing, no search. Minimal resource usage. |
| **Heavy Forwarder (HF)** | Intermediate processing | Full Splunk instance. Can parse, filter, route, mask data before forwarding. |
| **HTTP Event Collector (HEC)** | Token-based HTTP/HTTPS input | Receives JSON events over HTTP. Ideal for applications, containers, serverless. |
| **Syslog** | Network-based log reception | Splunk can receive syslog on TCP/UDP. Use HF or dedicated syslog server for scale. |

### Index Design

Best practices for index architecture:

- **Separate indexes by data source type** -- `index=windows`, `index=firewall`, `index=cloud_audit`. Enables granular retention, access control, and search efficiency.
- **Separate indexes by retention requirement** -- Different compliance needs = different indexes.
- **Size indexes appropriately** -- Each index has overhead. Don't create one index per host.
- **Use `lastChanceIndex`** -- Catch misconfigured inputs instead of losing data.
- **Volume-based retention** -- Use `maxTotalDataSizeMB` as the primary retention control; `frozenTimePeriodInSecs` as secondary.

### Search Optimization

Performance tuning for expensive searches:

1. **Narrow time range** -- The single most impactful optimization. Always specify the smallest time window.
2. **Use indexed fields** -- `index`, `source`, `sourcetype`, `host` skip the raw data scan.
3. **Accelerate data models** -- `tstats` on accelerated data models is 10-100x faster than raw search.
4. **Avoid `join`** -- Use `stats` with shared keys or `lookup` instead. `join` is memory-limited.
5. **Use `fields` early** -- `| fields src_ip, dest_ip, action` reduces data passed through the pipeline.
6. **Avoid real-time search** -- Real-time searches consume persistent search slots. Use indexed real-time or scheduled searches.
7. **Parallelize with `map`** -- For iterative searches, `map` can parallelize (but use carefully).

### Common Pitfalls

**1. License violations from misconfigured inputs**
Every event indexed counts toward your license. Duplicate inputs (e.g., forwarder + monitor on same file) double your license usage. Always check:
```spl
index=_internal source=*license_usage.log type=Usage | stats sum(b) as bytes by s, st | eval GB=round(bytes/1024/1024/1024,2) | sort -GB
```
Violation rules for ingest licenses: an Enterprise stack under 100 GB/day loses search after 45 warnings in a rolling 60 days; stacks of 100 GB/day or more keep searching; Trial and Dev/Test allow 5 in 30 days, Free 3 in 30 days. Indexing continues in all cases.

**2. Search head memory exhaustion**
Searches that return millions of rows without aggregation consume search head memory. Always use `stats`, `timechart`, or `head` to limit results.

**3. Timestamp extraction failures**
Incorrect `TIME_FORMAT` or `TIME_PREFIX` causes events to cluster at parse time instead of event time. Verify with:
```spl
index=your_index sourcetype=your_st | eval _time_diff=abs(now()-_time) | where _time_diff > 86400
```

**4. Field extraction at index time vs. search time**
Index-time extraction increases indexing overhead and is irreversible. Use search-time extraction (default) unless you have a strong performance reason.

**5. Knowledge object conflicts**
Multiple apps defining the same field extraction, tag, or event type creates conflicts. Use app namespacing and check with:
```bash
$SPLUNK_HOME/bin/splunk btool props list --debug | grep EXTRACT
```

## Official Vendor Sources
Cite and fetch only these domains for Splunk; anything else needs owner vetting.
- Vendor: Splunk, a Cisco company
- Domains: `help.splunk.com`, `docs.splunk.com`, `www.splunk.com`
- Key pages: https://www.splunk.com/en_us/legal/splunk-software-support-policy.html, https://help.splunk.com/en/splunk-enterprise/release-notes-and-updates/release-notes/10.9/whats-new/welcome-to-splunk-enterprise-10.9, https://help.splunk.com/en/splunk-enterprise/release-notes-and-updates/release-notes/10.9/deprecated-features/deprecated-and-removed-in-version-10.9, https://help.splunk.com/en/data-management/splunk-enterprise-admin-manual/10.4/manage-splunk-licenses/about-license-violations, https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/install-splunk-enterprise-securely/about-tls-encryption-and-cipher-suites, https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/secure-splunk-platform-communications-with-transport-layer-security-certificates/post-quantum-cryptography-support-in-splunk-enterprise-10.4

## Post-Quantum Cryptography (PQC)

As of 2026-12, Splunk Enterprise 10.4+ supports ML-KEM key exchange on TLS 1.3 only (hybrid `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`; pure `MLKEM512/768/1024`) for HEC, S2S, splunkd management and Splunk Web, configured in `server.conf [tls1.3] groups`. Not in FIPS mode, KV Store or CLI; Go sidecars only `X25519MLKEM768`.

- Always prioritize S2S, HEC and cluster replication: raw events are the harvest-now-decrypt-later target. Upgrade indexers to 10.4+, then forwarders; a pre-10.4 peer silently negotiates classical.
- Always list a hybrid group first and keep one classical group (e.g. `X25519`) last during migration; never ship pure-`MLKEM*`-only lists while any peer is older.
- Never enable FIPS mode where PQC is required (and vice versa) until Splunk ships a validated PQC module; record the trade-off.
- Always measure adoption with Zeek `ssl.log` `curve`/`version` in SPL; TLS 1.2 sessions can never be post-quantum.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the component matrix, `server.conf` example, PQC certificate combinations, `openssl s_client` verification, SPL inventory searches and interim hardening.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| Splunk 10.9 (latest) | `references/versions/10.9.md` | Python 3.9 removed, no root on Linux, upgrade checks |
| Splunk 10.4 | `references/versions/10.4.md` | Post-quantum TLS, TLS 1.3 by default, KV Store on MongoDB 8.0 |
| Splunk 10.0 | `references/versions/10.0.md` | First 10.x release, SPL2 guidance |
| Splunk 9.4.x (out of support) | `references/versions/9.4.md` | Upgrade planning |

10.2 and 10.6 have no dedicated file; read their release notes. Skip Universal Forwarder 10.6.0 (use 10.6.1 or later) and 10.4.2 (use 10.4.3 or later).

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Indexer clustering, search head clustering, SmartStore, deployment server, data pipeline internals. Read for "how does Splunk work" or scaling questions.
- `references/diagnostics.md` -- License usage troubleshooting, search performance issues, forwarder connectivity, indexer bottlenecks, REST API diagnostics. Read when troubleshooting problems.
- `references/encryption.md` -- Storage and transport encryption (10.4 TLS 1.2+1.3 defaults, cipher/curve defaults, FIPS-approved suites, Splunk Cloud EMEK), PQ status, actions and sources. Read for encryption or TLS baseline questions.
- `references/pqc-security.md` -- Post-quantum TLS (10.4+ ML-KEM groups, component matrix, FIPS conflict, verification, SPL inventory of negotiated groups). Read for PQC, quantum-safe or TLS group questions.
- `references/best-practices.md` -- SPL optimization patterns, CIM compliance, data model acceleration, notable event management, ES correlation search tuning. Read for optimization and detection engineering questions.

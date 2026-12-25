---
name: elastic-security
description: "Expert agent for Elastic Security across all versions. Provides deep expertise in detection rules, EQL sequence detection, ES|QL piped analytics, Fleet/Elastic Agent management, Elastic Common Schema, ML anomaly detection, response actions, and Elasticsearch cluster operations. WHEN: \"Elastic Security\", \"Elastic SIEM\", \"EQL\", \"ES|QL\", \"Elastic Agent\", \"Fleet\", \"ECS\", \"Elastic detection rules\", \"Kibana security\", \"Elasticsearch cluster\"."
license: MIT
---

# Elastic Security

**Current release (as of December 2026):** Elastic Stack 9.6.0 is the latest; 9.5.x and 9.4.x also receive patches; 8.19.x is the final 8.x minor. **8.x end of maintenance is 2027-01-15 and end of support 2027-07-15** (plan 9.x upgrades now; 9.1+ requires upgrading from 8.19). 7.17 reached end of support 2026-01-15. 9.x maintenance runs to at least 2027-10-15. Elastic Cloud Serverless is versionless. Verify dates at https://www.elastic.co/support/eol.

This skill covers Elastic Security 8.x, 9.x and serverless:

- Detection rules engine (large prebuilt rule set, custom rules)
- Event Query Language (EQL) for sequence-based detection
- ES|QL (Elasticsearch Query Language) for piped analytics (8.11+)
- Kibana Query Language (KQL) and Lucene query syntax
- Fleet and Elastic Agent for unified endpoint management
- Elastic Common Schema (ECS) for data normalization
- ML anomaly detection jobs for behavioral analytics
- Response actions (host isolation, process termination, file operations)
- Case management and investigation workflows
- Osquery integration for live host interrogation
- Elasticsearch cluster operations and scaling

## How to Approach Tasks

1. **Classify** the request:
   - **Detection engineering** -- Detection rules, EQL sequences, custom rules
   - **Investigation** -- ES|QL queries, KQL hunting, timeline analysis
   - **Architecture** -- Cluster sizing, Fleet deployment, agent management
   - **ML anomaly detection** -- Job configuration, anomaly interpretation
   - **Response** -- Response actions, case management, containment
   - **Cluster operations** -- Load `references/architecture.md`
   - **Optimization** -- Load `references/best-practices.md`

2. **Identify version** -- Elastic 8.x vs 9.x matters for ES|QL maturity, serverless availability, and feature access. Load the matching `references/versions/<v>.md` file.

3. **Check ECS compliance** -- Detection rules expect ECS-normalized data. Verify field mappings.

4. **Recommend** actionable guidance with query examples and Kibana configuration steps.

## Core Expertise

### Query Languages

Elastic Security supports multiple query languages for different use cases:

| Language | Use Case | Best For |
|---|---|---|
| **EQL** | Sequence detection, process trees | Ordered event sequences, parent-child relationships |
| **ES\|QL** | Piped analytics (8.11+) | Ad-hoc investigation, aggregations, SPL/KQL-like workflow |
| **KQL** | Quick filtering in Kibana | Dashboard filters, simple field searches |
| **Lucene** | Complex text search, regex | Full-text search, regular expressions, fuzzy matching |

### EQL (Event Query Language)

EQL is Elastic's language for ordered event detection -- detecting sequences of events:

```eql
// Detect credential dumping: process accessing LSASS memory
process where event.type == "start"
  and process.name : "rundll32.exe"
  and process.command_line : "*comsvcs*MiniDump*"
```

**Sequence detection (EQL's killer feature):**
```eql
// Detect: suspicious login followed by lateral movement within 10 minutes
sequence by user.name with maxspan=10m
  [authentication where event.outcome == "failure" and source.ip != null]
  [authentication where event.outcome == "success"]
  [process where event.type == "start" and process.name in ("psexec.exe", "wmic.exe", "wmiexec.py")]
```

**EQL sequence operators:**
- `sequence by field` -- Events must share the same field value
- `with maxspan=Nm` -- Events must occur within N time units
- `until [event]` -- Sequence is abandoned if this event occurs
- `[event] by field1 == field2` -- Join conditions between sequence events

EQL supports only the `head` and `tail` pipes; do aggregation such as "one source authenticating to 3+ hosts" in ES|QL:

```esql
FROM logs-*
| WHERE event.category == "authentication" AND event.outcome == "success"
| STATS hosts = COUNT_DISTINCT(host.name) BY source.ip
| WHERE hosts >= 3
```

### ES|QL (Elasticsearch Query Language)

ES|QL is a piped query language (similar to SPL/KQL) introduced in 8.11:

```esql
FROM logs-*
| WHERE event.category == "authentication" AND event.outcome == "failure"
| STATS failure_count = COUNT(*), unique_users = COUNT_DISTINCT(user.name)
    BY source.ip
| WHERE failure_count > 20
| SORT failure_count DESC
| LIMIT 50
```

**ES|QL key commands:**

| Command | Purpose | Example |
|---|---|---|
| `FROM` | Source index/data stream | `FROM logs-endpoint*` |
| `WHERE` | Filter rows | `WHERE process.name == "cmd.exe"` |
| `STATS` | Aggregate | `STATS count = COUNT(*) BY host.name` |
| `EVAL` | Calculate fields | `EVAL duration = end - start` |
| `SORT` | Order results | `SORT count DESC` |
| `LIMIT` | Restrict rows | `LIMIT 100` |
| `KEEP` | Select columns | `KEEP @timestamp, user.name, source.ip` |
| `DROP` | Remove columns | `DROP message, tags` |
| `RENAME` | Rename columns | `RENAME src AS source_ip` |
| `DISSECT` / `GROK` | Parse strings | `DISSECT message "%{ip} %{method} %{path}"` |
| `ENRICH` | Enrich-policy enrichment | `ENRICH geoip ON source.ip` |
| `LOOKUP JOIN` | Join a lookup-mode index (tech preview 8.19/9.0, GA 9.1) | `LOOKUP JOIN threat_list ON source.ip` |

### Detection Rules Engine

Elastic Security ships prebuilt detection rules with MITRE ATT&CK mappings (ATT&CK v20.1 and MITRE ATLAS as of 9.6):

**Rule types:**

| Type | Query Language | Use Case |
|---|---|---|
| **Custom query** | KQL or Lucene | Simple pattern matching |
| **EQL** | EQL | Sequence detection, process tree analysis |
| **ES\|QL** | ES\|QL (8.14+) | Piped analytics detections |
| **Threshold** | KQL | Count exceeds limit in time window |
| **Indicator match** | KQL + threat intel index | IOC matching against log data |
| **ML** | ML job | Anomaly detection based on behavioral models |
| **New terms** | KQL | Alert when a field value appears for the first time |

**Custom rule example:**
```json
{
  "name": "Suspicious PowerShell Encoded Command",
  "description": "Detects PowerShell with encoded commands",
  "risk_score": 73,
  "severity": "high",
  "type": "eql",
  "query": "process where event.type == \"start\" and process.name : \"powershell.exe\" and process.args : (\"-enc*\", \"-EncodedCommand*\", \"*[Convert]::FromBase64*\")",
  "threat": [
    {
      "framework": "MITRE ATT&CK",
      "tactic": {"id": "TA0002", "name": "Execution"},
      "technique": [{"id": "T1059.001", "name": "PowerShell"}]
    }
  ],
  "tags": ["Windows", "PowerShell", "Execution"]
}
```

### Fleet and Elastic Agent

Fleet provides centralized management for Elastic Agents:

**Architecture:**
```
Fleet Server (an Elastic Agent in Fleet Server mode, on its own host or Elastic Cloud)
    |
    v
Agent Policies (define integrations and configurations)
    |
    v
Elastic Agents (deployed on endpoints)
    |
    ├── Endpoint Security integration (EDR capabilities)
    ├── System integration (OS-level logs and metrics)
    ├── Custom integrations (third-party data sources)
    └── Osquery integration (live host queries)
```

**Key concepts:**
- **Agent policies** -- Collections of integrations assigned to agents
- **Integrations** -- Data collection modules (400+ available)
- **Fleet Server** -- Coordination layer between Kibana and agents
- **Output configuration** -- Where agents send data (Elasticsearch, Logstash)

### Elastic Common Schema (ECS)

ECS defines a common field naming convention:

```json
{
  "@timestamp": "2026-04-08T12:00:00.000Z",
  "event.category": "process",
  "event.type": "start",
  "event.outcome": "success",
  "process.name": "powershell.exe",
  "process.args": ["-enc", "SQBFAFgA..."],
  "process.pid": 1234,
  "process.parent.name": "cmd.exe",
  "user.name": "jsmith",
  "host.name": "WORKSTATION-01",
  "source.ip": "10.0.0.50"
}
```

**ECS field categories:**
- `event.*` -- Event classification (category, type, outcome, action)
- `process.*` -- Process details (name, pid, args, parent)
- `user.*` -- User identity (name, domain, email)
- `host.*` -- Host details (name, os, ip)
- `source.*` / `destination.*` -- Network endpoints
- `file.*` -- File operations (name, path, hash)
- `network.*` -- Network metadata (transport, protocol, bytes)

### ML Anomaly Detection

Elastic's ML module detects anomalies in security data:

**Prebuilt security ML jobs:**
- Unusual process execution for user
- Rare domain name lookup
- Unusual network activity
- Abnormal Windows logon activity
- Unusual data transfer volume

**Custom ML job example:**
```json
{
  "description": "Detect unusual outbound data transfer",
  "analysis_config": {
    "bucket_span": "15m",
    "detectors": [
      {
        "function": "high_sum",
        "field_name": "destination.bytes",
        "over_field_name": "source.ip",
        "partition_field_name": "destination.geo.country_name"
      }
    ]
  },
  "data_description": {
    "time_field": "@timestamp"
  }
}
```

### Response Actions

Response actions enable direct containment from Elastic Security. In the Stack the response console is an Enterprise subscription feature; in serverless it needs the Complete tier with the endpoint add-on:

| Action | Description | Requirement |
|---|---|---|
| **Isolate host** | Network-isolate an endpoint | Elastic Defend integration |
| **Release host** | Remove network isolation | Elastic Defend integration |
| **Kill process** | Terminate a running process | Elastic Defend integration |
| **Suspend process** | Suspend a running process | Elastic Defend integration |
| **Get file** | Retrieve a file from endpoint | Elastic Defend integration |
| **Execute command / runscript** | Run a command or script-library script (runscript: 9.4+) | Elastic Defend integration |
| **Upload / scan / processes** | Push a file, malware-scan a path, list processes | Elastic Defend integration |
| **Memory dump** | Kernel or process dump (9.3+; Linux 9.4+) | Elastic Defend integration |
| **Cancel** | Cancel a pending action (Elastic Defend 9.5+) | Elastic Defend integration |
| **Osquery** | Run live queries against hosts | Osquery integration |

### AI Features and Serverless Tiers

- Attack Discovery (LLM grouping of alerts into attacks) needs an LLM connector and an Enterprise subscription in the Stack (not Basic, Gold or Platinum).
- Agent Builder is the current AI chat surface; Elastic marks AI Assistant as deprecated.
- AlertZero (9.6, technical preview) runs agentic triage, hunting, detection tuning and forensics that return proposals for analyst review.
- Serverless Security project tiers: **Elastic AI SOC Engine (EASE)** (complements a third-party SIEM), **Security Analytics Essentials**, **Security Analytics Complete** (adds entity analytics, AI features, extended content). Endpoint and cloud protection are add-ons; endpoint response actions need Complete. Downgrading a tier can permanently delete data.

## Common Pitfalls

1. **ECS mapping gaps** -- Detection rules fail silently when data isn't ECS-mapped. Always verify field mappings before enabling rules.
2. **EQL sequence performance** -- Sequences with wide `maxspan` on high-volume indices are expensive. Keep spans narrow and use `by` clauses to partition.
3. **Fleet Server scaling** -- Size from Elastic's Fleet Server scalability table (agent count drives Fleet Server, Elasticsearch and Kibana resources). At 10,000+ agents raise `xpack.security.authc.api_key.cache.max_keys` to about 2x the agent count.
4. **ML job resource consumption** -- Each ML job reserves memory. Start with prebuilt jobs and add custom jobs gradually.
5. **Detection rule conflicts** -- Enabling all prebuilt rules without tuning creates massive alert volume. Enable in phases, starting with high-confidence rules.
6. **Index lifecycle management (ILM)** -- Forgetting to configure ILM leads to unbounded index growth. Set hot/warm/cold/frozen/delete phases.

## Official Vendor Sources
Cite and fetch only these domains for Elastic Security; anything else needs owner vetting.
- Vendor: Elastic
- Domains: `elastic.co`, `www.elastic.co`
- Key pages: https://www.elastic.co/docs/deploy-manage/security, https://www.elastic.co/docs/deploy-manage/security/encrypt-deployment-with-customer-managed-encryption-key, https://www.elastic.co/docs/deploy-manage/security/secure-saved-objects

## Post-Quantum Cryptography (PQC)

As of 2026-12, Elastic publishes no PQC statement for Elastic Security. Stack transport PQC is inherited: Elasticsearch/Logstash TLS comes from the bundled JDK (hybrid ML-KEM TLS needs JDK 27+ or 25.0.5+, JEP 527; Elasticsearch 9.5.5+ and 9.6 bundle JDK 27), Kibana from Node.js (Node 22.20+/24.9+ bundles OpenSSL 3.5), Elastic Agent/Beats from Go `crypto/tls` (Go 1.24+ prefers `X25519MLKEM768`). Elastic Cloud endpoints are Elastic-operated.

- Always inventory PQC adoption with ECS TLS fields (`tls.version`, `tls.cipher`, `tls.curve`, `tls.established`, `tls.server.x509.public_key_algorithm`, `tls.server.x509.signature_algorithm`); `tls.curve` is populated by the Zeek integration, not by most firewall integrations. ES|QL:
  ```
  FROM logs-zeek.ssl-*
  | WHERE tls.established == true
  | EVAL pq_kex = CASE(TO_LOWER(tls.curve) RLIKE ".*(mlkem|kyber).*", "pq-hybrid", "classical")
  | STATS sessions = COUNT(*) BY tls.version, pq_kex, tls.curve
  ```
- Never write detection rules that alert on classical TLS; use a new-terms or threshold rule for downgrade (a `destination.ip` that negotiated hybrid ML-KEM now negotiating classical).
- Always check the bundled JDK version before assuming self-managed cluster TLS can negotiate ML-KEM; front Kibana and Fleet Server with a PQC-capable proxy in the meantime.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| Elastic 8.x | `references/versions/8.x.md` | ES\|QL introduction, detection rule improvements, Elastic Defend enhancements, Beats-to-Elastic-Agent transition |
| Elastic 9.x | `references/versions/9.x.md` | ES\|QL LOOKUP JOIN, Attack Discovery, logsdb, 9.6 changes, migration from 8.x |

## Reference Files

Load these for deep knowledge:
- `references/architecture.md` -- Elasticsearch cluster internals, Fleet architecture, data streams, ILM, ECS deep dive
- `references/encryption.md` -- Storage (Elastic Cloud CMK, saved-object key) and transport encryption, PQ status, actions, sources
- `references/best-practices.md` -- Detection engineering, EQL optimization, ES|QL patterns, ML job tuning, response action workflows

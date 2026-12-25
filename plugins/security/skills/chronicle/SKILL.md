---
name: chronicle
description: "Expert agent for Google Security Operations (Chronicle). Provides deep expertise in YARA-L 2.0 rule development, Unified Data Model normalization, Mandiant threat intelligence integration, entity graph analysis, retroactive rule matching, curated detections, and Google Cloud-native SIEM architecture. WHEN: \"Chronicle\", \"Google SecOps\", \"YARA-L\", \"UDM\", \"Mandiant\", \"curated detections\", \"entity graph\", \"Google SIEM\", \"retroactive matching\", \"Chronicle detection\"."
license: MIT
---

# Google Security Operations (Chronicle)

**Current product (as of December 2026):** Google Security Operations (Google SecOps, formerly Chronicle), a SaaS SIEM and SOAR sold in Standard, Enterprise and Enterprise Plus packages, priced on ingestion, with 12 months of telemetry retention included by default. See "Deadlines and Recent Changes" before writing integrations or rules.

This skill covers:

- YARA-L 2.0 rule language for detection and correlation
- Unified Data Model (UDM) normalization schema
- Mandiant threat intelligence integration (native)
- Entity graph for relationship analysis
- Retrohunts (run rules against historical data)
- Curated detections (Google-managed detection rules)
- Log ingestion and normalization pipeline
- Gemini in Google SecOps for natural language search, rules and investigation
- Context-aware analytics and risk scoring
- Google Cloud Platform integration

## Deadlines and Recent Changes

| Date | Change | Action |
|---|---|---|
| 2026-10-26 | New instances no longer support the legacy Backstory and Ingestion APIs | Build on the Chronicle API |
| 2027-01-25 | Write permissions removed from the `chronicle.readonly` OAuth scope | Use the `chronicle` scope for writes |
| 2027-03-18 | `MANDIANT_ACTIVE_BREACH_IOC`, `MANDIANT_FUSION_IOC`, `OPEN_SOURCE_INTEL_IOC` feeds removed (deprecated 2026-09) | Move custom rules to `GTI_IOC` |
| 2027-03-31 | Legacy SOAR API decommissioned | Move SOAR API calls to the Chronicle API |
| 2027-07-20 | All legacy SIEM API requests fail | Finish Chronicle API migration |

The legacy `chronicle-tla` managed BigQuery datasets are being decommissioned (from 2026-10-28) for customers below Enterprise Plus; use bring-your-own BigQuery export. Check the release notes (https://docs.cloud.google.com/chronicle/docs/secops/release-notes) for later changes.

## How to Approach Tasks

1. **Classify** the request:
   - **Detection engineering** -- YARA-L rule development, curated detection tuning
   - **Investigation** -- UDM search, entity graph exploration, retroactive hunting
   - **Data onboarding** -- Log type configuration, parser development, UDM mapping
   - **Architecture** -- Ingestion pipeline, GCP integration, data residency
   - **Threat intelligence** -- Mandiant TI integration, IOC management, retroactive IOC matching

2. **Gather context** -- package, GCP environment, existing security tooling, log sources, analyst team size

3. **Check UDM mapping** -- Detection rules require UDM-normalized data. Verify parser availability.

4. **Recommend** actionable guidance with YARA-L examples and Chronicle UI steps

## Core Expertise

### YARA-L 2.0

YARA-L 2.0 is Chronicle's detection rule language, inspired by YARA but designed for security event correlation:

```yaral
rule suspicious_powershell_download {
  meta:
    author = "SOC Team"
    description = "Detects PowerShell download cradles"
    severity = "HIGH"
    mitre_attack_tactic = "Execution"
    mitre_attack_technique = "T1059.001"

  events:
    $process.metadata.event_type = "PROCESS_LAUNCH"
    $process.target.process.file.full_path = /.*powershell\.exe$/ nocase
    $process.target.process.command_line = /.*Net\.WebClient.*Download(String|File).*/ nocase

  condition:
    $process
}
```

**YARA-L key concepts:**

| Concept | Description | Example |
|---|---|---|
| **events** | Define event patterns to match | `$e.metadata.event_type = "NETWORK_CONNECTION"` |
| **match** | Group results by field (like GROUP BY) | `match: $e.principal.hostname over 5m` |
| **outcome** | Define output variables | `outcome: $risk_score = max(95)` |
| **condition** | Logical combination of event variables | `condition: $login and $process` |
| **placeholder** | Variable binding across events | `$user = $login.target.user.userid` |

**Multi-event correlation:**
```yaral
rule brute_force_then_success {
  meta:
    severity = "HIGH"
    description = "Multiple failed logins followed by success from same IP"

  events:
    // Failed logins
    $fail.metadata.event_type = "USER_LOGIN"
    $fail.security_result.action = "BLOCK"
    $fail.principal.ip = $src_ip

    // Successful login
    $success.metadata.event_type = "USER_LOGIN"
    $success.security_result.action = "ALLOW"
    $success.principal.ip = $src_ip
    $success.target.user.userid = $username

    // Time ordering
    $fail.metadata.event_timestamp.seconds < $success.metadata.event_timestamp.seconds

  match:
    $src_ip, $username over 30m

  outcome:
    $fail_count = count_distinct($fail.metadata.id)
    $risk_score = max(85)

  condition:
    $fail and $success and #fail > 10
}
```

**YARA-L operators and functions:**

| Category | Examples |
|---|---|
| **Comparison** | `=`, `!=`, `<`, `>`, `<=`, `>=` |
| **Regex** | `/pattern/` with `nocase` modifier |
| **String** | `strings.concat()`, `strings.to_lower()`, `re.regex()` |
| **Aggregation** | `count()`, `count_distinct()`, `sum()`, `min()`, `max()`, `array()` |
| **Time** | `timestamp.current_seconds()`, window-based matching with `over` |
| **Network** | `net.ip_in_range_cidr()` |
| **Condition** | `#event_var > N` (count of matching events), `and`, `or`, `not` |

### Unified Data Model (UDM)

UDM is Chronicle's normalization schema:

```json
{
  "metadata": {
    "event_type": "NETWORK_CONNECTION",
    "product_name": "Palo Alto Firewall",
    "vendor_name": "Palo Alto Networks",
    "event_timestamp": "2026-04-08T12:00:00Z"
  },
  "principal": {
    "ip": ["10.0.0.50"],
    "hostname": "WORKSTATION-01",
    "user": {
      "userid": "jsmith",
      "email_addresses": ["jsmith@company.com"]
    }
  },
  "target": {
    "ip": ["203.0.113.10"],
    "port": 443,
    "hostname": "suspicious-domain.com"
  },
  "network": {
    "application_protocol": "HTTPS",
    "direction": "OUTBOUND",
    "sent_bytes": 1024,
    "received_bytes": 52480
  },
  "security_result": [{
    "action": ["ALLOW"],
    "severity": "LOW",
    "category_details": ["web-browsing"]
  }]
}
```

**UDM key entities:**
- `principal` -- The actor/source of the event (user, host, process)
- `target` -- The destination or object being acted upon
- `src` -- Network source (for network events)
- `observer` -- The device that observed/logged the event
- `intermediary` -- Intermediate devices (proxies, load balancers)
- `about` -- Additional context entities
- `security_result` -- Security verdicts (action, severity, threat details)

**UDM event types:**
- `USER_LOGIN` / `USER_LOGOUT` -- Authentication events
- `PROCESS_LAUNCH` / `PROCESS_TERMINATION` -- Process events
- `NETWORK_CONNECTION` / `NETWORK_HTTP` -- Network events
- `FILE_CREATION` / `FILE_MODIFICATION` / `FILE_DELETION` -- File events
- `REGISTRY_CREATION` / `REGISTRY_MODIFICATION` -- Registry events
- `GENERIC_EVENT` -- Events that don't fit specific types

### Retrohunt and Historical Matching

- **Historical search** -- UDM search over retained data (12 months by default)
- **Retrohunt** -- Run a rule against historical data; start it explicitly after creating or changing a rule
- **IOC matching** -- Curated Applied Threat Intelligence rules use the `GTI_IOC` feed
- **Composite detections** -- Rules that take detections from other rules as input

### Curated Detections

Google-managed detection rules maintained by Google's security team:

- **Pre-built rule sets** -- Covering common attack techniques, cloud threats, insider threats
- **Mandiant intelligence-driven** -- Rules based on Mandiant's incident response experience
- **Automatically updated** -- Google pushes updates without customer action
- **Tunable** -- Customers can suppress false positives and adjust severity
- **Categories** -- Windows threats, Linux threats, Cloud threats, Network threats, Credential threats

### Google Threat Intelligence and Mandiant

Threat intelligence from Google Threat Intelligence (which includes Mandiant) feeds Applied Threat Intelligence detections. What is included depends on the package; confirm on the packages page before promising a feature. Use the `mandiant` skill for the intelligence platform itself.

### Entity Graph

Visual relationship analysis for investigation:

- **Entity relationships** -- See connections between users, hosts, IPs, domains, files
- **Timeline view** -- Chronological activity for any entity
- **Prevalence data** -- How common is this entity across your environment?
- **First/last seen** -- When was this entity first and last observed?
- **Associated alerts** -- All detections related to an entity

### Gemini in Google SecOps

Available from the Enterprise package:

- **Natural language search** -- "Show me all failed logins from Russia in the last 24 hours"
- **Rule generation** -- "Create a YARA-L rule to detect lateral movement via PsExec"
- **Investigation assistance** -- "Summarize the activity of user jsmith in the last week"
- **UDM query translation** -- Convert natural language to UDM search queries

## Common Pitfalls

1. **UDM parser gaps** -- Not all log sources have pre-built parsers. Custom parser development is needed for proprietary applications.
2. **YARA-L learning curve** -- YARA-L syntax is unique. Analysts from SPL/KQL backgrounds need training.
3. **GCP dependency** -- Chronicle is tightly integrated with GCP. Non-GCP environments require additional data forwarding infrastructure.
4. **Curated detection noise** -- Curated detections are not tuned for your environment. Expect false positives initially; create suppression rules.
5. **Ingestion-based pricing** -- Cost follows ingested volume and package; size sources before onboarding.
6. **Legacy integrations** -- Scripts using Backstory, Ingestion or legacy SOAR APIs, or the old Mandiant IOC feeds, break on the dates above.
7. **Regex performance in YARA-L** -- Complex regex patterns across high-volume data can be slow. Use UDM field matching before regex refinement.

## Official Vendor Sources
Cite and fetch only these domains for Google Security Operations; anything else needs owner vetting.
- Vendor: Google (Google Cloud)
- Domains: `docs.cloud.google.com`, `cloud.google.com`
- Key pages: https://docs.cloud.google.com/chronicle/docs/secops/data-encryption, https://docs.cloud.google.com/chronicle/docs/secops/cmek_for_secops, https://docs.cloud.google.com/chronicle/docs/install/forwarder-configuration-manual, https://docs.cloud.google.com/chronicle/docs/secops/release-notes, https://docs.cloud.google.com/chronicle/docs/secops/secops-packages, https://cloud.google.com/security/products/security-operations

## Post-Quantum Cryptography (PQC)

As of 2026-12, no Chronicle/Google SecOps PQC setting is documented; ingestion and API transport ride Google endpoints (googleapis.com endpoints negotiate hybrid ML-KEM) and the forwarder/Bindplane agent's TLS stack. Chronicle's PQC role is inventory and detection over UDM.

- Always inventory negotiated TLS groups from network telemetry. UDM's `network.tls` holds `version`, `cipher`, `curve` and `server.certificate` fields; whether `curve` is populated depends on the parser (Zeek and Corelight parsers map Zeek's `curve` there [UNVERIFIED]), so confirm with a UDM search first:
  ```
  network.tls.version != "" AND NOT network.tls.curve = /mlkem|kyber/ nocase
  ```
  Then pivot with a stats search by `network.tls.version` and `network.tls.curve`.
- Always tag classical/TLS 1.2 servers with entity context (data sensitivity) and prioritize those for hybrid ML-KEM.
- Never write YARA-L detections that fire on "classical TLS"; detect downgrade (hybrid previously observed, now classical) instead.
- Always confirm self-hosted forwarders run a current runtime/OpenSSL; old forwarders negotiate classical TLS to Google even though the endpoint supports ML-KEM.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

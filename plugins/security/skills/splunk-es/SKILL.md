---
name: splunk-es
description: "Splunk Enterprise Security (ES), the premium SIEM app on top of Splunk: detections (formerly correlation searches), findings (formerly notable events), risk-based alerting (RBA), MITRE ATT&CK framework mapping, adaptive response actions, asset/identity correlation, threat intelligence framework, and ES content management. WHEN: \"Splunk ES\", \"Enterprise Security\", \"notable events\", \"risk-based alerting\", \"RBA\", \"correlation search\", \"adaptive response\", \"glass tables\", \"investigation workbench\", \"ES content update\". Do NOT use for core SPL/indexing/forwarder administration — that's the `splunk` skill (this plugin). Do NOT use for general log/metrics observability or ITSI — that's the `splunk` skill in the `monitoring` plugin."
license: MIT
---

# Splunk Enterprise Security (ES)

This skill covers Splunk Enterprise Security (ES), the premium SIEM application that runs on top of Splunk Enterprise or Splunk Cloud Platform. Splunk is a Cisco company.

## Current Release and Editions (as of December 2026)

- Latest release: **ES 8.9** (2026-12-14). Supported: 8.1 through 8.9, each for 24 months from release (8.1 ends 2027-06-10). ES 7.3 ended 2026-02-28 and 8.0 ended 2026-10-30.
- **Essentials edition:** ES 8, Detection Studio, exposure analytics, Threat Intelligence Management, AI assistant and agents (some are cloud only or need Splunk Cloud Connect).
- **Premier edition:** everything in Essentials plus native Splunk SOAR and UEBA, more agents, and Automated Threat Analysis (cloud only).
- ES versions are independent of Splunk platform versions. Check the compatibility matrix before upgrading either.

## Terminology (ES 8.0 and later)

| ES 7.x term | ES 8 term |
|---|---|
| Correlation search | Detection (event-based or finding-based) |
| Notable event | Finding |
| Risk event | Intermediate finding |
| Risk notable (threshold rule) | Finding-based detection, producing a finding group |
| Incident Review | Analyst queue on Mission Control |
| Comments | Notes |

Always use the terms of the user's version. Index names, data models and SPL fields such as `Risk.All_Risk` keep the older wording.

Also deprecated in 8.x: the Investigation bar, Workbench and dashboard (use Mission Control), sequence templates, and Incident Review row expansion. From 8.6 the URLHaus and Abuse SSL IP Blacklist threat intelligence sources are deprecated.

## Core Areas

- Detection development, findings and investigation lifecycle
- Risk-based alerting (RBA)
- MITRE ATT&CK mapping and coverage measurement
- Adaptive response actions and SOAR automation
- Asset and identity framework
- Threat intelligence framework
- ES Content Update and `splunk/security_content`
- CIM data model dependency and acceleration

## How to Approach Tasks

1. **Classify** the request:
   - **Detection engineering** -- Detection (correlation search) development, tuning, RBA implementation
   - **Operations** -- Finding triage, investigation workflows, SOC procedures
   - **Architecture** -- ES deployment, data model acceleration, performance tuning
   - **Content management** -- ES content updates, MITRE ATT&CK mapping, custom content
   - **Threat intelligence** -- TI framework configuration, feed integration, IOC management
   - **Core Splunk** -- Read the `splunk` skill for SPL, indexing, or infrastructure questions

2. **Determine ES version and edition** -- Terminology and features differ between 7.x and 8.x, and between Essentials and Premier.

3. **Check CIM compliance** -- Most ES functionality depends on properly CIM-mapped data. If data isn't CIM-compliant, that's the first issue to solve.

4. **Recommend** actionable guidance with SPL examples and ES configuration steps.

## Core Expertise

### Detections (Correlation Searches)

Detections are the engine of ES. Event-based detections run on a schedule over raw events and create findings or intermediate findings; finding-based detections aggregate findings per entity into finding groups. Each detection produces findings or intermediate findings, never both.

**Example event-based detection search:**
```spl
# Search logic (SPL)
| tstats summariesonly=true count from datamodel=Authentication
    where Authentication.action=failure
    by Authentication.src, Authentication.user, _time span=5m
| rename Authentication.* as *
| where count > 10
| lookup asset_lookup ip as src OUTPUT priority as asset_priority
| eval urgency=case(asset_priority=="critical","critical", asset_priority=="high","high", true(),"medium")
```

**Configuration components:**
- **Search** -- SPL query that identifies the threat pattern
- **Schedule** -- Cron expression for execution frequency (e.g., every 5 minutes)
- **Output and actions** -- What happens when the search returns results:
  - Create a finding (notable event in 7.x)
  - Create an intermediate finding that adds entity risk (RBA)
  - Send to adaptive response (API call, script, integration)
  - Log event
- **Throttling** -- Suppress duplicate alerts per field(s) and time window
- **Severity** -- Maps to `urgency` field combined with asset/identity priority

### Findings (Notable Events)

A finding represents one or more anomalies or alerts. It carries a timestamp, entity, MITRE tactic and technique, confidence, impact, threat objects and a calculated risk score. Fields commonly used in searches and triage:

| Field | Purpose |
|---|---|
| `rule_name` | Name of the detection that generated it |
| `urgency` | Priority shown to analysts, informed by severity and asset/identity priority |
| `status` | Workflow state, for example New, In Progress, Resolved, Closed |
| `owner` | Assigned analyst |
| `security_domain` | Access, Endpoint, Network, Threat, Identity, Audit |
| `rule_description` | What was detected |
| `drilldown_search` | Link to the underlying events |

Findings, finding groups and investigations are triaged in the analyst queue on Mission Control. Intermediate findings are not shown there, only nested in a finding group. Response plans give investigations of one type a standard set of steps.

**Triage workflow (ES 8):**
```
Detection fires
    |
    v
Finding or finding group created (status: New)
    |
    v
Analyst reviews (Mission Control analyst queue)
    |
    ├── True positive --> Investigate, contain, remediate, close
    ├── False positive --> Document, add exception, tune detection
    └── Needs enrichment --> Run adaptive response actions, gather context
```

### Risk-Based Alerting (RBA)

RBA shifts from individual alerts to entity-based risk accumulation:

**Traditional approach:** every detection raises an alert. 50 rules x 10 matches = 500 alerts/day to triage.

**RBA approach:** detections add risk to an entity (user or system); only the accumulated risk is triaged.

**Implementation (ES 8):**

1. **Intermediate findings** -- Configure event-based detections to produce intermediate findings with an entity field, entity type, score and message. In 7.x this is the Risk Analysis adaptive response action.

2. **Aggregation** -- A finding-based detection groups them per entity. The underlying query pattern is:
```spl
| tstats summariesonly=true sum(All_Risk.calculated_risk_score) as total_risk,
    dc(source) as source_count,
    values(source) as contributing_rules
    from datamodel=Risk.All_Risk
    where All_Risk.risk_object_type="user"
    by All_Risk.risk_object
| where total_risk > 100 AND source_count >= 3
```

3. **Finding group** -- When the threshold is crossed, one finding group is raised with all contributing intermediate findings.

**RBA benefits:**
- Far fewer items to triage than one alert per rule match
- Captures low-and-slow attacks (no single event is alarming, but the accumulation is)
- Analysts see the complete risk story, not isolated events
- Naturally prioritizes high-risk entities

**RBA risk score guidelines:**

| Event Severity | Suggested Risk Score | Example |
|---|---|---|
| Informational | 5-10 | Successful login from new location |
| Low | 10-25 | Failed login attempt |
| Medium | 25-50 | PowerShell encoded command execution |
| High | 50-75 | Credential dumping tool detected |
| Critical | 75-100 | Known malware hash executed on critical asset |

### MITRE ATT&CK Integration

ES maps detections to ATT&CK techniques through annotations:

- **ATT&CK Navigator** -- Visualize detection coverage as a heatmap
- **Technique annotations** -- Each detection tagged with ATT&CK technique IDs
- **Coverage gaps** -- Identify undetected techniques for detection engineering prioritization

```spl
# Audit ATT&CK coverage (detections are stored as saved searches)
| rest /services/saved/searches
| search disabled=0 action.correlationsearch.enabled=1
| rex field=action.correlationsearch.annotations "mitre_attack\":\"(?<techniques>[^\"]+)"
| mvexpand techniques
| stats count as detection_count, values(title) as detections by techniques
| sort techniques
```

### Asset and Identity Framework

ES correlates findings with business context. Assets and identities are the entities that carry risk:

**Assets:** IP addresses, hostnames, MAC addresses mapped to:
- Business unit, location, owner
- Priority (critical, high, medium, low, informational)
- Category (server, workstation, network device, IoT)

**Identities:** Usernames, email addresses mapped to:
- Full name, manager, department
- Priority (executive, admin, standard)
- Risk score history

**Impact on urgency calculation:**
```
Urgency = f(rule severity, asset/identity priority)

Rule Severity: Critical + Asset Priority: Critical = Urgency: Critical
Rule Severity: High    + Asset Priority: Low      = Urgency: Medium
Rule Severity: Low     + Asset Priority: Critical = Urgency: Medium
```

Populate asset and identity lookups from CMDB, AD, HR systems for maximum value.

### Threat Intelligence Framework

ES ingests and operationalizes threat intelligence:

- **TI feeds** -- STIX/TAXII, CSV, API-based feeds (Recorded Future, AlienVault OTX, MISP)
- **IOC types** -- IP addresses, domains, URLs, file hashes (MD5, SHA256), email addresses
- **Threat matching** -- Automated lookup of IOCs against indexed data
- **Threat activity detected** -- Findings generated when IOC matches are found
- **Intel management** -- Weight, confidence, expiration for each IOC

```spl
# Check threat intel matches
| tstats summariesonly=true count from datamodel=Threat_Intelligence
    where Threat_Intelligence.threat_match_field="*"
    by Threat_Intelligence.threat_match_value, Threat_Intelligence.threat_collection_key
| sort -count
```

### Adaptive Response Actions

Adaptive response actions execute automated responses when detections fire:

| Action Type | Example | Integration |
|---|---|---|
| **Finding (notable event)** | Create a triageable item | Built-in |
| **Risk modifier** | Add risk score to entity | Built-in |
| **Send to UBA** | Forward to User Behavior Analytics | Splunk UBA |
| **Run script** | Execute a custom Python script | Custom |
| **Send to SOAR** | Trigger a playbook | Splunk SOAR (included in Premier) |
| **Add to threat intel** | Block IOC across the environment | TI framework |
| **Stream to Kafka** | Forward alert to external system | Kafka add-on |

### Security Content

Splunk publishes detections, analytic stories and response playbooks in `github.com/splunk/security_content`, delivered to ES as Splunk ES Content Update. Each detection is a YAML file with a `type` (TTP, Anomaly, Hunting or Correlation), the SPL `search`, MITRE ATT&CK IDs, and either a `finding` or an `intermediate_findings` block. Start custom detection-as-code from that structure.

## ES Deployment Best Practices

1. **CIM first** -- ES is useless without CIM-compliant data. Map data models before enabling detections.
2. **Accelerate data models** -- `tstats` performance depends on acceleration. Accelerate Authentication, Network_Traffic, Endpoint at minimum.
3. **Start with RBA** -- Don't enable every shipped detection at once. Start with intermediate-finding (risk) contributors and tune.
4. **Asset/identity enrichment** -- Populate asset and identity lookups before go-live. Without business context, urgency calculation is meaningless.
5. **Tune before operationalizing** -- Run new detections as intermediate findings for 1-2 weeks before they raise findings.
6. **ES content updates** -- Apply ES content updates regularly. They include new detections, bug fixes, and ATT&CK mapping updates.

## Common Pitfalls

1. **Alert fatigue** -- Enabling all default detections creates hundreds of untuned findings. Curate ruthlessly.
2. **Data model acceleration lag** -- Acceleration runs on a schedule. New data may not appear in `tstats` results for 5-15 minutes. Not suitable for real-time detection of fast-moving threats.
3. **Urgency without asset data** -- Without asset/identity lookups, all findings default to the rule's severity. Critical assets generate the same urgency as test systems.
4. **RBA score inflation** -- Without careful score assignment, entities quickly exceed thresholds. Calibrate scores so the threshold represents genuine concern.
5. **CIM mapping gaps** -- A field alias that maps the wrong vendor field to a CIM field produces incorrect detection results. Validate CIM compliance with `| datamodel Authentication search | head 10`.
6. **ES performance** -- ES is resource-intensive. Dedicated search head(s) for ES. Don't share search heads with general user searches.

## Official Vendor Sources
Cite and fetch only these domains for Splunk Enterprise Security; anything else needs owner vetting.
- Vendor: Splunk (a Cisco company)
- Domains: `help.splunk.com`, `docs.splunk.com`, `splunk.com`, `github.com/splunk/security_content`
- Key pages: https://www.splunk.com/en_us/legal/splunk-software-support-policy.html, https://help.splunk.com/en/splunk-enterprise-security-8/enterprise-security-editions/overview-of-splunk-enterprise-security-editions, https://help.splunk.com/en/splunk-enterprise-security-8/release-notes-and-resources/8.7/splunk-enterprise-security-release-notes/release-notes-for-splunk-enterprise-security, https://help.splunk.com/en/splunk-enterprise-security-8/release-notes-and-resources/8.5/where-to-find-help/glossary, https://help.splunk.com/en/splunk-enterprise-security-8/administer/8.8/findings/monitor-your-security-operations-center-with-findings-in-splunk-enterprise-security, https://github.com/splunk/security_content, https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/secure-splunk-platform-communications-with-transport-layer-security-certificates/post-quantum-cryptography-support-in-splunk-enterprise-10.4, https://help.splunk.com/en/splunk-enterprise-security-8/administer/8.7/configuration-and-settings/pair-splunk-enterprise-security-with-splunk-soar, https://www.splunk.com/en_us/legal/splunk-cloud-security-exhibit.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, ES itself has no PQC settings; transport PQC is decided by the underlying Splunk Enterprise/Cloud platform (Splunk Enterprise 10.4+ supports hybrid ML-KEM on TLS 1.3; see the `splunk` skill). ES's PQC role is detection and inventory content.

- Always build a PQC readiness dashboard from TLS telemetry: Zeek `ssl.log` (`version`, `curve`, `cipher`, `server_name`) and `x509.log` (`certificate.key_alg`, `certificate.sig_alg`, `certificate.key_length`), or CIM `Certificates` fields where your add-ons populate them. Count sessions by negotiated group; anything not `*MLKEM*` or on TLS 1.2 is quantum-exposed.
- Always treat the inventory as an asset-framework enrichment (owner, criticality, data sensitivity) so migration is prioritized by harvest-now-decrypt-later exposure, not raw counts.
- Never alert on "classical TLS" as a finding: it is a posture metric, not a threat. Do alert on downgrade signals (a server that previously negotiated hybrid ML-KEM now negotiating classical).
- See the `splunk` skill's `references/pqc-security.md` for ready-to-adapt SPL.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/encryption.md` -- Storage/transport encryption, PQ status, actions and sources for ES.

For core Splunk knowledge:
- `../splunk/references/architecture.md` -- Splunk platform internals
- `../splunk/references/diagnostics.md` -- Troubleshooting
- `../splunk/references/best-practices.md` -- SPL optimization, CIM compliance, RBA patterns

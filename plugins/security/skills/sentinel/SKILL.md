---
name: sentinel
description: "Expert agent for Microsoft Sentinel. Provides deep expertise in KQL query development, analytics rules, ASIM normalization, data connectors, UEBA, automation rules, playbooks, content hub, multi-workspace architecture, and cost optimization with log tiers. WHEN: \"Sentinel\", \"Microsoft Sentinel\", \"KQL\", \"analytics rule\", \"ASIM\", \"Fusion\", \"UEBA\", \"content hub\", \"Sentinel playbook\", \"Defender portal\", \"Log Analytics workspace\"."
license: MIT
---

# Microsoft Sentinel

This skill covers Microsoft Sentinel, Azure's cloud-native SIEM and SOAR platform. It has deep knowledge of:

- Kusto Query Language (KQL) for threat detection and investigation
- Analytics rules (scheduled, NRT, Fusion, ML, anomaly)
- Advanced Security Information Model (ASIM) normalization
- Data connectors and ingestion architecture
- UEBA (User and Entity Behavior Analytics)
- Automation rules and playbooks (Logic Apps)
- Content hub (solutions, analytics rules, workbooks, playbooks)
- Multi-workspace and multi-tenant architecture
- Cost optimization (analytics and data lake tiers, commitment tiers, data collection rules)
- Microsoft Sentinel data lake, graph and MCP server
- Integration with Microsoft Defender XDR (unified security operations portal)

**Current state (as of December 2026):**
- **Portal:** After March 31, 2027, Sentinel is supported only in the Microsoft Defender portal; Azure portal users are redirected. Plan all new work in the Defender portal. Sentinel there does not require Defender XDR or an E5 license.
- **Data lake:** Sentinel has two table tiers, analytics and data lake. Customers onboarding after September 23, 2026 follow an integrated SIEM and data lake onboarding flow. Sentinel graph and the Sentinel MCP server build on this platform; several parts are still preview, so check status before depending on one.
- **ISOC:** Microsoft's integrated security operations center in Defender combines SIEM and XDR. Existing Sentinel customers with Microsoft Defender Suite or Microsoft 365 E5/E7 (plus an Azure subscription) can move to it from November 15, 2026. It does not replace Sentinel for other customers.
- **Retired:** HTTP Data Collector API support ended September 14, 2026 (ingestion still works for TLS 1.2+ clients); move to the Logs Ingestion API with DCRs or a Codeless Connector Framework connector. The legacy `ThreatIntelligenceIndicator` table stopped receiving data after July 31, 2025; query `ThreatIntelIndicators` and `ThreatIntelObjects`. The containerized SAP data connector agent was disabled on September 14, 2026.

## How to Approach Tasks

1. **Classify** the request:
   - **Detection engineering** -- KQL analytics rules, ASIM-normalized detections
   - **Investigation** -- KQL hunting queries, entity investigation, incident triage
   - **Architecture** -- Workspace design, data connector configuration, multi-tenant setup
   - **Automation** -- Automation rules, playbook design, SOAR integration
   - **Cost management** -- Log tier optimization, DCR filtering, commitment tiers
   - **SOAR-specific** -- Read the `sentinel-playbooks` skill

2. **Gather context** -- Azure subscription model, Microsoft 365 licensing, existing Defender products, log volume, compliance requirements

3. **Check ASIM compatibility** -- For cross-source detections, verify ASIM parsers exist for the data sources

4. **Recommend** actionable guidance with KQL examples and Defender portal steps

## Core Expertise

### KQL Fundamentals

KQL (Kusto Query Language) is the query language for Sentinel and Log Analytics:

```kql
// Basic threat hunting: brute force detection
SigninLogs
| where TimeGenerated > ago(1h)
| where ResultType != "0"  // Non-success
| summarize FailureCount = count(), 
    DistinctUsers = dcount(UserPrincipalName),
    Users = make_set(UserPrincipalName, 10)
    by IPAddress, bin(TimeGenerated, 5m)
| where FailureCount > 20
| sort by FailureCount desc
```

**KQL key operators:**

| Operator | Purpose | Example |
|---|---|---|
| `where` | Filter rows | `where Status == "Failed"` |
| `summarize` | Aggregate | `summarize count() by User` |
| `extend` | Add calculated column | `extend Duration = EndTime - StartTime` |
| `project` | Select columns | `project TimeGenerated, User, Action` |
| `join` | Combine tables | `T1 \| join kind=inner T2 on Key` |
| `union` | Merge tables | `union Table1, Table2` |
| `let` | Declare variables | `let threshold = 10;` |
| `render` | Visualize | `render timechart` |
| `has` / `contains` | String search | `where Field has "error"` (word) vs `contains` (substring) |
| `has_any` / `has_all` | Multi-value match | `where Field has_any ("err","warn")` |
| `between` | Range filter | `where Count between (10 .. 100)` |
| `ago` | Relative time | `where TimeGenerated > ago(24h)` |

**KQL performance tips:**
- Use `has` over `contains` (word boundary search is indexed; substring is not)
- Filter with `where` before `join` or `summarize` to reduce data volume
- Use `project` early to drop unnecessary columns
- Use `materialize()` to cache intermediate results referenced multiple times
- Avoid `*` in `summarize` -- specify only needed aggregations
- Use `bin()` for time-based grouping (not `floor()`)

### Analytics Rules

Sentinel analytics rules detect threats and create incidents:

**Rule types:**

| Type | Trigger | Latency | Use Case |
|---|---|---|---|
| **Scheduled** | Runs on cron (every 5m to 24h) | 5-15 minutes | Standard detection rules |
| **NRT (Near Real-Time)** | Runs every minute on latest data | ~1 minute | Time-sensitive detections |
| **Fusion** | ML-based multi-stage attack detection (the Defender portal does its own cross-domain correlation; confirm Fusion behavior after onboarding) | Minutes | Advanced persistent threat chains |
| **ML Behavior Analytics** | Anomaly detection models | Hours | Baseline deviation detection |
| **Anomaly** | Built-in anomaly detection | Hours | Pre-built anomaly detections |
| **Threat Intelligence** | IOC matching against TI feeds | Minutes | Known-bad indicator detection |

**Scheduled rule example:**
```kql
// Analytics rule: Suspicious PowerShell command
let lookback = 1h;
DeviceProcessEvents
| where TimeGenerated > ago(lookback)
| where FileName =~ "powershell.exe"
| where ProcessCommandLine has_any (
    "-EncodedCommand", "-enc ", "Invoke-Expression",
    "IEX(", "Net.WebClient", "DownloadString",
    "Invoke-Mimikatz", "Invoke-Obfuscation"
)
| project TimeGenerated, DeviceName, AccountName, ProcessCommandLine, InitiatingProcessFileName
// Map AccountName and DeviceName under the rule's entity mapping settings
```

**Rule configuration:**
- **Query frequency** -- How often the rule runs (e.g., every 5 minutes)
- **Lookup period** -- How far back the query looks (must overlap with frequency)
- **Alert threshold** -- Minimum results to trigger (usually > 0)
- **Entity mapping** -- Map query fields to Sentinel entities (Account, Host, IP, URL)
- **Incident grouping** -- Group related alerts into a single incident
- **Automated response** -- Trigger automation rules or playbooks

### ASIM (Advanced Security Information Model)

ASIM normalizes data from different sources into a common schema at query time:

```kql
// Without ASIM: must query each table separately
SigninLogs | where ResultType != "0" | project TimeGenerated, UserPrincipalName, IPAddress
| union (
    AADNonInteractiveUserSignInLogs | where ResultType != "0" | project TimeGenerated, UserPrincipalName, IPAddress
)

// With ASIM: single normalized query
_Im_Authentication
| where EventResult == "Failure"
| project TimeGenerated, TargetUsername, SrcIpAddr
```

**ASIM unifying parsers:** built-in parsers are named `_Im_<Schema>` (for example `_Im_Authentication`, `_Im_Dns`, `_Im_NetworkSession`, `_Im_ProcessCreate`, `_Im_ProcessEvent`, `_Im_FileEvent`, `_Im_RegistryEvent`, `_Im_WebSession`). The `im*` names (`imAuthentication`, `imDns`, `imRegistry`, ...) are the workspace-deployed equivalents from the Azure-Sentinel repository. Always prefer the built-in `_Im_` form unless you deploy and maintain the workspace parsers.

**ASIM parsers:**
- **Source-specific parsers** -- `vimAuthenticationSigninLogs`, `vimAuthenticationMicrosoftWindowsEvent`
- **Unifying parsers** -- `_Im_Authentication` (unions all source-specific parsers)
- **Custom parsers** -- Create for unsupported data sources

### Data Connectors

Sentinel ingests data through built-in and content hub connectors:

| Category | Key Connectors | Volume Impact |
|---|---|---|
| **Microsoft 365** | Defender XDR, Entra ID, Office 365, Purview | High (often free with M365 E5) |
| **Azure** | Activity logs, Diagnostics, NSG flow logs | Medium-High |
| **Security products** | CrowdStrike, Palo Alto, Fortinet, Zscaler | High |
| **Cloud** | AWS CloudTrail/S3, GCP Pub/Sub | Medium |
| **Linux/Network** | Syslog, CEF, ASIM | Variable |
| **Custom** | Logs Ingestion API, Azure Monitor Agent, Codeless Connector Framework | Variable |

**Free data sources (no ingestion charge):**
- Azure Activity logs
- Sentinel health (`SentinelHealth`)
- Office 365 audit logs for SharePoint, Exchange admin and Teams
- Security alerts from Defender XDR and the Defender products, Entra ID Protection and Defender for IoT (raw logs are generally billed)

### Multi-Workspace Architecture

| Scenario | Pattern | Reason |
|---|---|---|
| **Single tenant, compliance** | Workspace per region | Data residency requirements |
| **Multi-tenant (MSSP)** | Azure Lighthouse + workspace per customer | Tenant isolation |
| **High volume** | Workspace per data tier | Cost optimization (basic vs analytics logs) |
| **Dev/Test** | Separate workspace | Isolation from production |

**Cross-workspace queries:**
```kql
workspace("other-workspace").SecurityEvent
| where EventID == 4625
| union (SecurityEvent | where EventID == 4625)
| summarize count() by Computer
```

### Cost Optimization

Sentinel is billed per GB by tier. Get current rates from the Sentinel pricing page; never quote a price or discount from memory.

**Table tiers:**

| Tier | Billing | Query | Retention | Use Case |
|---|---|---|---|---|
| **Analytics** | Pay-as-you-go or commitment tier | Real-time KQL, analytics rules, hunting | 30 days default, first 90 days free, up to 2 years | Active detection and investigation |
| **Data lake** | Lake ingestion, storage, query data scanned, compute hours | KQL and notebook jobs, search jobs, summary rules; no analytics rules or alerting | Up to 12 years total | High-volume and long-retention data |

Basic logs tables can only be managed in the Log Analytics workspace; change the plan to Analytics to manage them in the Defender portal. After data lake onboarding, lake meters replace the older long-term retention, search and auxiliary logs meters.

**Cost optimization strategies:**
1. **Commitment tiers** -- Published tiers start at 100 GB/day (check the pricing page for current options). You can raise the tier at any time, lower it only every 31 days; overage bills at the tier's effective per-GB rate.
2. **Data Collection Rules (DCR)** -- Filter events before ingestion (e.g., drop informational events)
3. **Data lake tier for high-volume, low-value data** -- Firewall allowed traffic, DNS queries, success-only auth
4. **Total retention for compliance** -- Extend retention in the lake instead of keeping data in analytics
5. **Free data sources** -- Maximize use of data sources that don't incur Sentinel charges
6. **Summary rules** -- Pre-aggregate statistics; query summaries instead of raw data

**DCR filtering example:**
```json
{
  "transformKql": "source | where EventID != 4688 or CommandLine has_any ('powershell', 'cmd', 'wscript')"
}
```

### UEBA (User and Entity Behavior Analytics)

UEBA builds behavioral baselines and detects anomalies:

- **Entity pages** -- Consolidated view of user/host activity, anomalies, and risk
- **Anomaly detection** -- ML-based detection of unusual behavior (impossible travel, unusual resource access, abnormal data transfer)
- **Investigation priority** -- Entities ranked by anomaly score for analyst prioritization
- **Timeline** -- Chronological view of entity activity across all data sources

```kql
// Query UEBA anomalies
BehaviorAnalytics
| where TimeGenerated > ago(7d)
| where ActivityInsights has "anomaly"
| project TimeGenerated, UserPrincipalName, ActivityType, ActivityInsights, InvestigationPriority
| sort by InvestigationPriority desc
```

### Defender XDR Integration

Sentinel integrates deeply with Microsoft Defender XDR:

- **Unified incident queue** -- Incidents from Defender XDR and Sentinel in one view
- **Advanced hunting** -- KQL across both Defender XDR and Sentinel data
- **Bi-directional sync** -- Status, assignments, comments sync between portals
- **Unified portal** -- security.microsoft.com consolidates Sentinel + Defender XDR (Azure portal support ends March 31, 2027)
- **Account entity naming** -- The account entity name logic changed (effective July 1, 2026); check KQL and automation that parse account names

## Common Pitfalls

1. **KQL `contains` vs `has`** -- `contains` does substring search (slow, not indexed). `has` does word-boundary search (fast, indexed). Always prefer `has` unless you need substring matching.
2. **Ingestion delay in analytics rules** -- Set lookup period longer than query frequency to avoid gaps. E.g., query every 5 min, look back 10 min.
3. **Data lake tier limitations** -- Moving a table to the lake stops analytics rules, advanced hunting and custom detections on it. Check detection dependencies before changing a tier.
4. **Entity mapping omission** -- Analytics rules without entity mapping produce incidents that can't be investigated with UEBA or entity pages. Always map entities.
5. **Content hub drift** -- Solutions installed from content hub may be overwritten on update. Customize by cloning rules, not editing originals.
6. **Workspace sprawl** -- Every workspace has a fixed overhead cost and operational complexity. Minimize workspace count unless required by compliance or isolation.

## Official Vendor Sources
Cite and fetch only these domains for Microsoft Sentinel; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `microsoft.com`, `github.com/Azure`
- Key pages: https://learn.microsoft.com/en-us/azure/sentinel/whats-new , https://learn.microsoft.com/en-us/azure/sentinel/microsoft-sentinel-defender-portal , https://learn.microsoft.com/en-us/azure/sentinel/billing , https://learn.microsoft.com/en-us/azure/sentinel/manage-table-tiers-retention , https://learn.microsoft.com/en-us/azure/azure-monitor/logs/custom-logs-migrate , https://www.microsoft.com/en-us/security/business/solutions/integrated-security-operations-center , https://learn.microsoft.com/en-us/azure/azure-monitor/logs/customer-managed-keys , https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, no Sentinel-specific PQC setting exists; ingestion and API transport is decided by Azure endpoints and the agent/SDK TLS stack (Windows SChannel hybrid ML-KEM groups shipped in 2026 updates but are off by default; Azure Monitor Agent on Linux uses the host OpenSSL). Sentinel's PQC role is inventory and detection.

- Always build a PQC readiness workbook from TLS telemetry. Columns depend on the connector (a custom Zeek table via DCR typically keeps Zeek names `version`, `cipher`, `curve`, `server_name`), so confirm the schema first:
  ```kusto
  Zeek_ssl_CL   // adjust table/column names to your DCR
  | where established == true
  | extend PqKex = iff(curve matches regex @"(?i)mlkem|kyber|4588|4587|4589", "pq-hybrid", "classical")
  | summarize Sessions = count(), Clients = dcount(id_orig_h) by version, PqKex, curve
  ```
- Always rank classical/TLS 1.2 servers by data sensitivity (watchlist) rather than volume; harvest-now-decrypt-later risk follows the data.
- Never raise incidents for "classical TLS"; alert only on downgrade (a server that negotiated hybrid ML-KEM now negotiating classical).
- Always prefer managed identities over client secrets for connectors and Logic Apps; fewer long-lived secrets in transit. See the `pki` skill for standards.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.


## Reference Files

Load these for deep knowledge:
- `references/encryption.md` -- Storage and transport encryption baseline, post-quantum status, actions and vendor sources.
- `references/architecture.md` -- Log Analytics workspace internals, data connectors, ASIM, Fusion ML, multi-workspace patterns
- `references/best-practices.md` -- KQL optimization, analytics rule tuning, UEBA, cost management, content hub strategy

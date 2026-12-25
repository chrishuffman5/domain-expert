---
name: solarwinds-npm
description: "Expert coverage of SolarWinds Network Performance Monitor on the SolarWinds (Orion) Platform: SNMP/WMI/ICMP polling, Orion architecture, polling engines, NetPath, PerfStack, NTA flow analysis, NCM config management, custom alerts, SWQL queries, and Orion SDK automation. Use for \"SolarWinds\", \"NPM\", \"Orion\", \"NetPath\", \"PerfStack\", \"SWQL\", \"NTA\", \"NCM\", \"SAM\", \"Orion SDK\", \"polling engine\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `network-monitoring` skill."
license: MIT
---

# SolarWinds NPM

This skill covers SolarWinds Network Performance Monitor (NPM) on the SolarWinds Platform (formerly the Orion Platform; "Orion" survives in SWIS entity names).

**Current release (as of December 2026):** SolarWinds Platform and NPM 2026.4.1, released October 27, 2026. The bundled suite is **SolarWinds Observability Self-Hosted** (formerly Hybrid Cloud Observability). SolarWinds has been owned by Turn/River Capital since 2025 ([announcement](https://www.solarwinds.com/company/newsroom/press-releases/turnriver-completes-acquisition-of-solarwinds)).

Areas of expertise include:

- SolarWinds Platform architecture (Web Console, SQL Server, polling engines)
- SNMP v1/v2c/v3 polling, WMI, ICMP monitoring
- Additional Polling Engines (APE) for distributed monitoring
- NetPath hop-by-hop path analysis
- PerfStack cross-domain performance correlation
- NTA (NetFlow Traffic Analyzer) for flow-based traffic analysis
- NCM (Network Configuration Manager) for config backup and compliance
- Custom alert engine with multi-condition logic
- SWQL (SolarWinds Query Language) for ad-hoc data queries
- Orion SDK and SWIS REST API for automation and integration

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Identify specific NPM/Orion component, check polling status, alert configuration, node state
   - **Architecture** -- Load `references/architecture.md` for Orion internals, polling engine design, SQL schema
   - **Alerting** -- Multi-condition alert design, notification channels, escalation
   - **Reporting** -- PerfStack, custom reports, SWQL queries
   - **Automation** -- Orion SDK, REST API, SWQL

2. **Identify NPM version and license** -- Features vary by release, and Observability Self-Hosted tiers bundle different modules than standalone module licenses.

3. **Load context** -- Read the reference file for deep knowledge.

4. **Analyze** -- Apply SolarWinds-specific reasoning. Understand the licensing model (standalone modules such as NPM, NTA, NCM and SAM, or an Observability Self-Hosted tier that bundles them).

5. **Recommend** -- Provide guidance with Web Console paths, SWQL queries, or SDK examples.

## Orion Platform Architecture

### Components
- **Orion Web Console** -- IIS-hosted HTTPS web application; role-based access control (RBAC)
- **SQL Server Backend** -- Microsoft SQL Server stores all configuration, polling data, events. Supports SQL Always On AG for HA.
- **Main Polling Engine** -- Primary service on the Orion Server; collects data from monitored nodes
- **Additional Polling Engines (APE)** -- Scale-out pollers for large environments or remote sites; communicate back to main Orion via HTTPS
- **Agent** -- Optional lightweight agent for Windows/Linux systems (WMI alternative, script execution, process monitoring)
- **Orion SDK** -- .NET/REST SDK for custom integrations

### Module Ecosystem
| Module | Function |
|---|---|
| NPM | Core device/interface monitoring; bandwidth, availability, latency |
| NCM | Configuration backup, compliance checking, change detection |
| NTA | Flow-based traffic analysis (NetFlow/IPFIX/J-Flow/sFlow) |
| SAM | Application and server monitoring (process, service, URL, script) |
| IPAM | IP address tracking, DHCP/DNS integration, subnet management |
| UDT | User Device Tracker (switch port mapping) |

### Licensing
- **Observability Self-Hosted** is node-based. ICMP-only monitoring does not consume a license; polling interfaces or adding monitors does.
  - **Essentials**: NPM, SAM, Log Analyzer, IPAM, UDT, VNQM and more
  - **Advanced**: adds NTA, NCM, VMAN, SCM, ML anomaly-based alerting and a security vulnerability dashboard
  - **Premier**: adds SRM, WPM and SaaS observability options
  - **Enterprise**: available from 500 nodes, required above 1,500; adds polling engines, High Availability and Enterprise Operations Console
- **Standalone modules** are still sold individually with their own charge metrics ([licensing model](https://documentation.solarwinds.com/en/success_center/orionplatform/content/orion_platform_licensing_model.htm)).

### Polling Methods
- **SNMP v1/v2c/v3** -- Primary device polling; configurable interval (60s default); bulk OID walks
- **WMI** -- Windows monitoring (CPU, memory, processes, events) without agent
- **ICMP** -- Availability and response time (ping-based)
- **API** -- REST API integration for cloud-managed infrastructure (Aruba Central, Meraki)
- **Syslog** -- Inbound message collection and alerting
- **SNMP Trap** -- Trap collection; triggers alerts and logs

## Release 2026.4.1 Highlights

- **API authentication** -- OAuth for on-premises connectors and SWQL Studio, plus user API tokens
- **Network discovery** -- Redesigned workflow (SD-WAN devices still need the legacy wizard)
- **SLA Mute** -- Maintenance state that keeps polling but excludes the period from SLA calculations
- **Coverage** -- F5 VELOS and rSeries monitoring, Versa SD-WAN, improved Cisco Catalyst SD-WAN vEdge dashboards
- **Platform** -- Services run on .NET 10 and .NET Framework 4.8; deployments without High Availability move from RabbitMQ to the SolarWinds Message Bus
- **Security** -- Fixes CVE-2026-28328 (broken authorization, 8.8), CVE-2026-28329 (SSRF) and CVE-2026-28330 (stored XSS), plus third-party CVEs. Upgrade to 2026.4.1 or later
- **Removed/deprecated** -- SQL Server 2016 blocks installs and upgrades. Windows Server 2016, the Unmanage Scheduling Utility (use Manage Schedules) and Network Atlas (use Intelligent Maps) are deprecated

Release notes: https://documentation.solarwinds.com/en/success_center/orionplatform/content/release_notes/solarwinds_platform_2026-4-1_release_notes.htm

## NetPath

Hop-by-hop TCP path analysis:

- Discovers and visualizes network path between probe and destination
- Works for TCP services (HTTP, HTTPS, custom TCP port)
- Detects path changes, latency anomalies, routing shifts over time
- Works across internet paths (not limited to internal network)
- Requires NetPath probe (agent or NPM server)
- Historical path data for trend analysis and correlation

## PerfStack

Cross-domain performance correlation dashboard:

- Drag-and-drop metrics from NPM, NTA, SAM, APM onto shared timeline
- Visually correlate network events with application performance
- Time-synchronized across all metric sources
- Save and share PerfStack layouts as reusable views
- Essential for cross-team troubleshooting (network + application + server)

## Alerting

### Alert Engine
- **Condition types**: Threshold, baseline deviation, state change, complex condition
- **Multi-condition**: AND/OR logic combining multiple metrics and states
- **Dampening**: Require condition to persist for N polling intervals (prevents flapping alerts)
- **Reset conditions**: Define when alert clears (automatic or manual)
- **Scope**: Per-node, per-group, per-custom-property

### Notification Methods
- Email, SMS, Slack, Microsoft Teams, PagerDuty, OpsGenie
- Webhook (generic HTTP POST)
- Script execution (PowerShell, Python)
- SNMP trap forwarding
- Log to Orion event log

### Alert Best Practices
- Use multi-condition alerts to reduce noise (e.g., interface down AND parent node up = real issue; parent down = expected)
- Leverage custom properties for alert routing (site, team, priority)
- Set appropriate dampening (2-3 polling cycles minimum)
- Create escalation alerts (if not acknowledged in 30 min, notify manager)
- Review zero-trigger alerts quarterly; disable or tune

## SWQL (SolarWinds Query Language)

SQL-like query language for all Orion data:

```sql
-- Top 10 interfaces by utilization
SELECT TOP 10 n.Caption, i.Caption, i.InPercentUtil, i.OutPercentUtil
FROM Orion.NPM.Interfaces i
JOIN Orion.Nodes n ON i.NodeID = n.NodeID
WHERE i.InPercentUtil > 50
ORDER BY i.InPercentUtil DESC

-- Nodes with high CPU
SELECT Caption, CPULoad, PercentMemoryUsed
FROM Orion.Nodes
WHERE CPULoad > 80
ORDER BY CPULoad DESC

-- Unacknowledged active alerts
SELECT TOP 20 AlertObjectID, TriggeredDateTime
FROM Orion.AlertActive
WHERE ISNULL(Acknowledged,0)!=1
ORDER BY TriggeredDateTime DESC

-- Custom property filter
SELECT Caption, IP_Address, CustomProperties.Site
FROM Orion.Nodes
WHERE CustomProperties.Site = 'New York'
```

### SWQL Access
- **SWQL Studio** -- Desktop application for interactive queries (part of Orion SDK)
- **REST API** -- `GET /SolarWinds/InformationService/v3/Json/Query?query=<SWQL>` (or `POST` with a JSON body holding `query` and `parameters`)
- **Web Console** -- Custom report builder uses SWQL under the hood

## Orion SDK / REST API

### Authentication
- Windows authentication or Orion account credentials; 2026.4 adds OAuth and user API tokens
- Base URL: `https://<orion-server>:17774/SolarWinds/InformationService/v3/Json/` (port 17778 is the legacy REST port)

### Common Operations
```
# Query
GET /Query?query=SELECT+Caption,+IP_Address+FROM+Orion.Nodes

# Add node
POST /Create/Orion.Nodes
Body: {"Caption": "switch01", "IPAddress": "10.1.1.1", ...}

# Update node
POST /swis://localhost/Orion/Orion.Nodes/NodeID=123/CustomProperties
Body: {"Site": "New York"}

# Invoke action (unmanage node)
POST /Invoke/Orion.Nodes/Unmanage
Body: ["N:123", "2027-01-08T12:00:00Z", "2027-01-08T14:00:00Z", false]
```

### Use Cases
- Automated node onboarding from CMDB
- Custom dashboards pulling Orion data
- Alert-triggered automation (auto-remediation scripts)
- ITSM integration (create ServiceNow tickets from alerts)

## Capacity Planning

### Polling Engine Sizing
- Size by monitored elements. SolarWinds states that extra polling engines for capacity are only relevant above 12,000 elements; also use them for remote sites and WAN-separated networks
- SQL Server 2017, 2019, 2022 (CU1 or later) or 2025; Express is for evaluation only. Server and polling engines run on Windows Server 2016 (deprecated) through 2025 ([system requirements](https://documentation.solarwinds.com/en/success_center/orionplatform/content/system_requirements/solarwinds_platform_2026-4_system_requirements.htm))
- Disk I/O is the most common bottleneck (SQL writes during polling)

### Data Retention
- Default: 365 days detailed, hourly/daily summaries retained longer
- Adjust per module in Settings > All Settings > Database Settings
- Larger retention = larger SQL database = more disk/memory

## Common Pitfalls

1. **SQL Server undersized** -- NPM is SQL-intensive. Underpowered SQL causes slow Web Console, delayed alerts, and polling failures. Size SQL Server generously (SSD storage, adequate RAM).

2. **SNMP v2c in production** -- Community strings are cleartext. Use SNMPv3 with authPriv for production environments.

3. **Too many custom pollers** -- Each custom SNMP poller adds load. Consolidate OIDs into bulk polls where possible.

4. **Alert noise from flapping** -- Interfaces that flap generate rapid alerts. Add dampening (minimum 3 polling cycles) and deduplication.

5. **NetPath agent placement** -- NetPath measures path from the probe location. Place agents at the source of user traffic, not at the data center.

6. **Module licensing confusion** -- NPM, NTA, NCM, SAM are separate licenses unless bought as an Observability Self-Hosted tier. NTA requires flow-exporting devices. NCM requires SSH/Telnet access to devices.

7. **Ignoring PerfStack** -- PerfStack is the most powerful Orion feature for cross-domain troubleshooting. Train teams to use it.

## Official Vendor Sources
Cite and fetch only these domains for SolarWinds NPM; anything else needs owner vetting.
- Vendor: SolarWinds
- Domains: `documentation.solarwinds.com`, `support.solarwinds.com`, `www.solarwinds.com`, `github.com/solarwinds`
- Key pages: https://documentation.solarwinds.com/en/success_center/orionplatform/content/core-secure-configuration.htm , https://documentation.solarwinds.com/en/success_center/orionplatform/content/core-encrypt-database-connections-with-ssl.htm
- Not citable: THWACK community (forum)

## Post-Quantum Cryptography (PQC)

As of 2026-12, no PQC statement was found in SolarWinds documentation. The Orion Web Console (IIS), SWIS API (17778) and polling-engine links run on Windows, so SChannel decides key exchange. Windows hybrid groups (`X25519_MLKEM768` and others) arrived in 2026 updates and are off by default, so expect classical ECDHE. SNMPv3 polling is symmetric.

- **Never enable Windows hybrid groups on Orion servers without testing.** SolarWinds has not documented support, and agents, additional polling engines and browsers must all interoperate.
- **Put a PQC-capable reverse proxy in front of the web console** if it is exposed beyond the management network. Keep APE, agent and SQL Server traffic on private networks.
- **Always use SNMPv3 authPriv (AES).** Keep TLS 1.2+ only on IIS, prefer AES-256-GCM suites, and track Windows Server and SolarWinds releases for PQ support.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- Orion platform, polling engines, modules, NetPath, PerfStack, SQL schema. Read for "how does X work" questions.
- `references/encryption.md` -- SQL Server at rest (TDE), Web Console HTTPS, database SSL, FIPS mode, SChannel TLS, PQ status, actions, sources.

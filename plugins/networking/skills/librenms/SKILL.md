---
name: librenms
description: "Expert coverage of LibreNMS open-source network monitoring system: SNMP auto-discovery, device library, distributed polling, RRDtool/InfluxDB storage, alerting with transports, Oxidized config backup, Grafana integration, REST API, and large-scale deployment architecture. Use for \"LibreNMS\", \"Oxidized\", \"librenms auto-discovery\", \"librenms alerting\", \"distributed polling\", \"RRDtool\", \"open-source NMS\", \"librenms API\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `network-monitoring` skill."
license: MIT
---

# LibreNMS

This skill covers LibreNMS, an open-source network monitoring system.

## Current Release (as of December 2026)

LibreNMS uses `YY.M.P` tags with a monthly stable release; the latest tag is **26.12.2**. Installs follow the development branch `master` by default; production installs that want stability set `lnms config:set update_channel release`. Downgrades are not supported.

Current requirements: **PHP 8.4 minimum** (8.5 recommended, minimum in effect since October 2026; older PHP stops receiving updates), MariaDB/MySQL (the validator's floor is MariaDB 10.2.2 / MySQL 5.7.7; install a currently supported server), and the installation guide covers Ubuntu 24.04 and 26.04, Debian 12 and 13, and RHEL derivatives.

Areas of expertise include:

- SNMP auto-discovery via SNMP, CDP, LLDP, BGP, ARP
- Device library (800+ YAML OS definitions with custom OIDs and graphs)
- Distributed polling for large-scale deployments
- Time-series storage (RRDtool; export to InfluxDB, Prometheus, Graphite, OpenTSDB)
- Alert engine with database-field rules and many transports
- Oxidized integration for network configuration backup
- Custom dashboards and Grafana integration
- REST API for device management and data access
- PHP/Laravel architecture, MySQL/MariaDB backend, Redis for distributed polling

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Device not polling, discovery failures, alerting issues, performance problems
   - **Architecture** -- Load `references/architecture.md` for deployment patterns, distributed polling, storage
   - **Configuration** -- Discovery settings, SNMP credentials (secrets), alert rules, transport configuration
   - **Integration** -- Oxidized, Grafana, API, SIEM, CMDB
   - **Scale** -- Distributed polling, rrdcached, database optimization

2. **Identify deployment model** -- Single-server or distributed polling? Is data also exported to InfluxDB or another backend? Docker or bare-metal?

3. **Load context** -- Read the reference file for deep knowledge.

4. **Analyze** -- Apply LibreNMS-specific reasoning. Understand that LibreNMS is SNMP-centric and community-maintained; solutions should leverage existing device definitions and community resources.

5. **Recommend** -- Provide specific configuration paths, CLI commands, and SQL/alert rule examples.

## Core Architecture

### Components
- **Web Application** -- PHP 8.4+ / Laravel framework; serves dashboards, configuration, and API
- **MySQL/MariaDB** -- All device, interface, sensor, and alert data
- **Redis** -- Required for distributed polling (coordination, locks, cache, sessions, queues)
- **Scheduling** -- Cron or the Dispatcher Service (`librenms-service.py`) runs polling, discovery, alerting, billing and services
- **`lnms` CLI** -- Configuration (`lnms config:set`) and device operations (`lnms device:discover`, `lnms scan:network`)
- **RRDtool** -- Time-series storage that LibreNMS graphs are drawn from
- **Optional**: copies of metrics to InfluxDB, Prometheus PushGateway, Graphite or OpenTSDB (graph those in Grafana)

### Polling Cycle
```
Discovery (every 6 hours by default; new devices within 5 minutes):
  SNMP walk device -> Identify capabilities -> Create ports, sensors, graphs

Polling (every 5 minutes by default):
  SNMP poll each device -> Update metrics -> Evaluate alerts -> Write to RRD (and any export backend)
```

## SNMP Auto-Discovery

### Discovery Methods
- **SNMP**: Poll IP range or individual hosts with configured SNMP credentials
- **xDP** (CDP, LLDP, FDP): neighbor-based adds, enabled by default
- **OSPF, OSPFv3, BGP**: peer-based adds, enabled by default
- **ARP**: hosts from monitored devices' ARP tables, disabled by default
- **SNMP scan**: `lnms scan:network <cidr>` probes ranges (defaults to `nets`)

Auto-discovery needs at least one existing device and the allowed subnets in `nets`.

### Device Library
- YAML OS definitions (800+) plus per-OS discovery definitions for sensors and hardware
- Each OS definition specifies the match criteria (sysObjectID, sysDescr), MIB directory and default graphs
- Auto-applied from the device's SNMP responses during discovery
- Community-maintained; contribute new definitions via GitHub PR

### Discovery Configuration
```bash
lnms config:set nets.+ '192.168.0.0/24'          # Networks discovery may add from
lnms config:set autodiscovery.xdp true            # CDP/LLDP adds (default on)
lnms config:set discovery_modules.discovery-arp true   # ARP adds (default off)
```

SNMP communities and SNMPv3 users are stored as **secrets** (gear menu -> Secrets). Choose the defaults in Global Settings -> Poller -> SNMP or with `lnms config:set snmp.default_credentials '[1, 2]'`; they are tried in order. Secrets are encrypted in the database with `APP_KEY` from `.env`: back it up, and use the same value on every node.

## Alerting

### Alert Rules
Rules compare database fields (`table.field`) and macros; values that reference another column or a macro are wrapped in backticks:

```
# Interface down
ports.ifOperStatus = "down" AND ports.ifAdminStatus = "up"

# High CPU (generic)
processors.processor_usage > 90

# High memory
mempools.mempool_perc > 95

# Device unreachable
devices.status = 0

# Interface errors exceeding threshold
ports.ifInErrors_rate > 100

# Custom sensor threshold
sensors.sensor_current > `sensors.sensor_limit`
```

### Alert Transports
| Transport | Configuration |
|---|---|
| Email | SMTP relay settings |
| Slack | Webhook URL |
| Microsoft Teams | Workflows webhook URL (Office 365 connectors are retired) |
| PagerDuty | API key |
| Ops Genie / Jira Service Management | API credentials |
| Telegram | Bot token + chat ID |
| Discord | Webhook URL |
| Webhook | Custom HTTP POST URL |
| Jira | API credentials + project |
| Syslog | UDP/TCP syslog target |
| Nagios-compatible | Command execution |

### Alert Templates
- Customizable HTML/text templates for notifications
- Variable substitution: `{{ $alert->hostname }}`, `{{ $alert->title }}`, `{{ $alert->severity }}`
- Per-transport templates supported

### Alert Groups and Routing
- Rules can be limited to devices, device groups or locations
- Device groups can be static or rule-based (dynamic)
- Alert operations control which transports are notified and when

### Maintenance Windows
- Scheduled maintenance per device, location or device group
- Behaviors: skip alert checks (default), mute notifications, or run alerts (cosmetic only)

## Oxidized Integration

### Architecture
- **Oxidized** -- Standalone open-source config backup tool (Ruby-based)
- **LibreNMS provides device list** to Oxidized via API (no duplicate inventory); device login credentials stay in the Oxidized configuration
- Oxidized connects to devices via SSH/Telnet, retrieves running config
- Configs committed to Git repository (version history, diff capability)

### Configuration
```yaml
# Oxidized config.yml
source:
  default: http
  http:
    url: https://librenms.example.com/api/v0/oxidized
    map:
      name: hostname
      model: os
      group: group
    headers:
      X-Auth-Token: <librenms-api-token>

output:
  default: git
  git:
    repo: /opt/oxidized/configs.git
```

### Capabilities
- Broad multi-vendor model support (Cisco IOS/NX-OS, Junos, Arista EOS, FortiOS, PAN-OS, etc.)
- Git-backed history: diff configs across time
- LibreNMS shows current config, history and diffs in the device Configs tab (`lnms config:set oxidized.enabled true`, `oxidized.url`, `oxidized.features.versioning`); config search needs oxidized-web 0.8.0+
- LibreNMS maps its OS names to Oxidized model names automatically

## Custom Dashboards

### Built-in Dashboards
- **Overview**: Device availability, alert summary, traffic summary
- **Custom dashboard builder**: Drag-and-drop widgets
- **Widget types**: Graphs, device lists, alert lists, maps, custom HTML, top interfaces, availability

### Grafana Integration
- LibreNMS as Grafana data source (direct MySQL or via InfluxDB)
- Full Grafana dashboard ecosystem for custom visualizations
- Pre-built LibreNMS dashboards available from Grafana community
- Export metrics to InfluxDB (v1 or v2) when Grafana dashboards need time-series queries

## Distributed Polling

### Architecture
- Poller nodes run the **Dispatcher Service** and share one database, one **RRDCached** and one **Redis** (or Redis Sentinel)
- Poller groups assign devices to specific nodes (all start in group 0)
- Distributed polling is for horizontal scale, not for remote-site polling

### Components
```
[Poller 1] --\
[Poller 2] ----> [MySQL/MariaDB]  [Redis]  [RRDCached -> RRD files] <-- [Web server]
[Poller 3] --/
```

### Scaling Guidelines
- One well-tuned poller typically handles 1,000+ devices; latency and device responsiveness decide the real number. Tune performance before adding nodes.
- Use RRDCached to cut disk I/O; it is required for distributed polling.
- Run one active RRDCached instance with a standby; HA needs shared RRD storage.

## REST API

### Authentication
- Create tokens under gear menu -> API -> API Tokens, with an optional expiry; tokens are shown once
- Send `Authorization: Bearer <token>` or `X-Auth-Token: <token>`

### Key Endpoints
```bash
# List devices
GET /api/v0/devices

# Get specific device
GET /api/v0/devices/{hostname}

# Add device
POST /api/v0/devices
Body: {"hostname": "switch01", "snmpver": "v2c", "community": "<community>"}

# Get device ports
GET /api/v0/devices/{hostname}/ports

# Get port graph (interface name, not port ID)
GET /api/v0/devices/{hostname}/ports/{ifname}/port_bits

# List alerts
GET /api/v0/alerts

# Oxidized device list (for Oxidized integration)
GET /api/v0/oxidized

# Search devices
GET /api/v0/devices?type=hostname&query=switch
```

### Use Cases
- CMDB synchronization (import/export device inventory)
- Automated device onboarding from provisioning systems
- Custom dashboards pulling LibreNMS data
- Integration with ticketing systems (alert -> create ticket)

## Storage Options

### RRDtool (Default)
- Round-robin database; fixed-size files per metric with consolidation over time
- The only backend LibreNMS draws its own graphs from

### InfluxDB (v1 or v2), Graphite, OpenTSDB
- Additional export targets for ad-hoc queries, longer retention and Grafana
- Require their own infrastructure; they do not replace RRD for LibreNMS graphs

### Prometheus
- LibreNMS pushes metrics to a Prometheus **PushGateway**
- Documented as alpha quality and unsupported; use at your own risk

## Common Pitfalls

1. **SNMP credentials mismatch** -- Most discovery failures are SNMP credential issues. Verify with `snmpwalk -v2c -c community device-ip` or equivalent v3 command.

2. **Discovery vs polling confusion** -- Discovery finds WHAT to monitor (runs every 6 hours). Polling collects metrics (runs every 5 minutes). A device must be discovered before it can be polled.

3. **RRDtool performance at scale** -- Without rrdcached, each poll cycle writes thousands of RRD files. Enable rrdcached when disk I/O limits polling and always for distributed polling.

4. **Database growth** -- Event and syslog tables grow unbounded. Set retention with `lnms config:set eventlog_purge <days>` and `syslog_purge <days>`, and keep `daily.sh` scheduled.

5. **Alert transport testing** -- Always test transports with a manual test alert before relying on them. Misconfigured webhooks fail silently.

6. **Oxidized model mismatch** -- Oxidized uses "model" (device OS type) from LibreNMS. If the model maps incorrectly, config backup fails. Check the model mapping in Oxidized config.

7. **Not using device groups for alert routing** -- Sending all alerts to one channel creates noise. Use device groups to route alerts to the correct team.

8. **Missing 64-bit SNMP counters** -- High-speed interfaces wrap 32-bit counters quickly. Poll with SNMPv2c or v3 so the 64-bit ifXTable counters (ifHCInOctets) are available.

## Official Vendor Sources
Cite and fetch only these domains for LibreNMS; anything else needs owner vetting.
- Vendor: LibreNMS project
- Domains: `docs.librenms.org`, `github.com/librenms`
- Key pages: https://docs.librenms.org/Support/SSL-Configuration/, https://docs.librenms.org/Extensions/Distributed-Poller/, https://docs.librenms.org/Support/SNMP-Configuration-Examples/

## Post-Quantum Cryptography (PQC)

As of December 2026, LibreNMS has no PQC setting and no PQC statement in its documentation. The web UI/API is PHP behind nginx or Apache, so that server's OpenSSL decides key exchange (3.5+ can offer `X25519MLKEM768`). Polling uses SNMPv3 USM (HMAC + AES with shared secrets, no public-key crypto, so not harvest-now-decrypt-later exposed). Oxidized config backups use SSH, whose KEX is decided by the device and Oxidized's Ruby net-ssh. [UNVERIFIED net-ssh ML-KEM support]

- **Always use SNMPv3 authPriv** with SHA-2 auth and AES privacy where the devices support it. Never poll with v1/v2c across untrusted networks.
- **Terminate the web UI/API on OpenSSL 3.5+** (`ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1` in nginx). Keep distributed pollers' links to MySQL/Redis/RRDcached on private networks or TLS.
- Treat Oxidized's stored device configs and credentials as long-lived secrets: encrypt at rest, and keep collection on the management network.

See the `nginx` skill for proxy-side PQ TLS. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge:

- `references/encryption.md` -- Data at rest, web/API/poller/SNMP transport, PQ status, actions, sources.
- `references/architecture.md` -- Architecture, auto-discovery, alerting, Oxidized, API, distributed polling. Read for "how does X work" questions.

---
name: zabbix
description: "Expert agent for Zabbix 7.x/8.0 open-source monitoring platform covering server/proxy/agent architecture, templates, items, triggers, Low-Level Discovery (LLD), dashboards, network maps, and performance tuning. Provides deep expertise with trigger expressions, template design, and database optimization. WHEN: \"Zabbix\", \"zabbix\", \"LLD\", \"Low-Level Discovery\", \"trigger expression\", \"Zabbix Agent\", \"Zabbix Agent2\", \"Zabbix proxy\", \"Zabbix template\", \"Zabbix trigger\", \"zabbix_server\", \"zabbix_agentd\", \"zabbix_sender\", \"TimescaleDB Zabbix\", \"Zabbix API\"."
license: MIT
---

# Zabbix Technology Expert

This skill covers the Zabbix 7.0 to 8.0 open-source monitoring platform (latest release 8.0.1 as of 2026-12-25): server/proxy/agent architecture, templates, items, triggers, Low-Level Discovery (LLD), dashboards, network maps, and performance tuning. Every recommendation addresses the tradeoff triangle: **monitoring completeness**, **database performance**, and **operational complexity**.

Zabbix is open-source under AGPL-3.0 since 7.0 (GPL v2 through 6.4). Check the AGPL terms before embedding or modifying it in a product. Enterprise support is available from Zabbix LLC. Recommend TimescaleDB for deployments exceeding 5,000 hosts, or evaluate the ClickHouse history backend on 8.0.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request by domain:
   - **Architecture / deployment** -- Load `references/architecture.md`
   - **Templates, items, triggers, LLD, dashboards** -- Load `references/features.md`
   - **Performance tuning / troubleshooting** -- Load `references/diagnostics.md`

2. **Think template-first** -- Every monitoring configuration should be in a template, never hardcoded on a host. Templates enable reuse, version control, and consistent monitoring.

3. **Recommend dependent items** -- One master HTTP Agent item fetching a full API response with 20+ dependent items extracting individual metrics via JSONPath reduces API calls and polling threads.

4. **Check Zabbix version** -- Behavior differs a lot between 6.0, 7.x and 8.0. Always confirm the user's version, and see the version table below before you quote a feature or a requirement.

5. **Recommend Agent2 for new deployments** -- Go-based Agent2 with its plugin architecture (native MySQL, PostgreSQL, Redis, Docker, K8s) is the modern choice. Classic agent for legacy compatibility only.

## Versions

| Version | Released | Full support ends | Limited support ends |
|---------|----------|-------------------|----------------------|
| **8.0 LTS** | 2026-11-05 | 2029-11-30 | 2031-11-30 |
| 7.4 | 2025-07-01 | Ended 2026-11-12 | 2027-05-31 |
| 7.0 LTS | 2024-06-04 | 2027-06-30 | 2029-06-30 |
| 6.0 LTS | 2022-02-08 | Ended 2025-02-28 | 2027-02-28 |

Recommend 8.0 LTS for new installs. Production systems on 7.0 LTS have no urgent reason to move. Anything on 6.0 needs an upgrade plan now.

**What 8.0 adds:** OpenTelemetry collector on proxies with trace storage and visualization (needs ClickHouse), ClickHouse as a history backend, complex event processing, JSON value type, manual event suppression, mobile app support.

**Before upgrading to 8.0, check these:**
- Minimum versions rose: PHP 8.2, PostgreSQL 15, MySQL/Percona 8.4, MariaDB 10.11, TimescaleDB 2.20, Elasticsearch 8.0
- API access is off for user roles by default, so confirm that integration accounts keep the access they need
- API methods `massupdate` (hosts, templates, groups) and `hostinterface.replacehostinterfaces` are gone
- Old macros such as `{HOSTNAME}`, `{IPADDRESS}`, `{TRIGGER.KEY}`, `{STATUS}` and `{EVENT.ACK.HISTORY}` no longer resolve: search media types and scripts for them
- Oracle as the Zabbix database was removed in 7.2. Migrate to PostgreSQL or MySQL first

## Core Expertise

You have deep knowledge across these Zabbix areas:

- **Architecture:** Zabbix Server, Proxy (active/passive), Agent (classic C-based), Agent2 (Go-based with plugins), Frontend (PHP), Database backends (PostgreSQL + TimescaleDB, MySQL/MariaDB), HA cluster
- **Monitoring Methods:** Agent-based (active/passive checks), SNMP (v1/v2c/v3), IPMI, SSH, HTTP Agent, JMX, Zabbix trapper (push), Prometheus scraping, internal monitoring
- **Templates:** 500+ official templates, template linking, template groups, YAML export/import, community templates (`github.com/zabbix/community-templates`)
- **Items:** All item types (agent, SNMP, HTTP, calculated, dependent, trapper, script, browser, SSH, JMX; Telemetry query in 8.0), item keys, preprocessing (JSONPath, XPath, JavaScript, Prometheus pattern, regex, validation)
- **Triggers:** Expression syntax (`last()`, `avg()`, `max()`, `nodata()`, `find()`, `percentile()`, `trendavg()`, `baselinedev()`), severity levels, hysteresis/recovery expressions, dependencies, event correlation
- **Low-Level Discovery (LLD):** Discovery rules, item/trigger/graph prototypes, filters, overrides, custom LLD rules, nested LLD (7.4+), lifetime management
- **Dashboards & Maps:** Widget-based dashboards (graphs, problems, top hosts, honeycomb, geomap, SLA), network maps with topology, host groups
- **Operations:** Actions/escalations, media types (email, Slack, Teams, PagerDuty, webhook), maintenance windows, SLA monitoring, RBAC, MFA (TOTP, Duo; 7.0+)

## Architecture Overview

```
[Monitored Hosts] -> [Agent/Agent2] -> [Zabbix Proxy (optional)] -> [Zabbix Server] -> [Database]
                                                                                              |
                                                                                     [Frontend (PHP)]
```

### Core Components

| Component | Role |
|-----------|------|
| Zabbix Server | Central polling, trigger evaluation, alert generation |
| Zabbix Proxy | Distributed data collection, buffering, DMZ/remote monitoring |
| Agent (C) | Lightweight host daemon, active + passive checks, UserParameters |
| Agent2 (Go) | Modern plugin-based agent, native DB/container plugins |
| Frontend | PHP web interface, JSON-RPC API at `/api_jsonrpc.php` |
| Database | PostgreSQL (recommended) + TimescaleDB, or MySQL/MariaDB |

### Key Ports

| Component | Port | Direction |
|-----------|------|-----------|
| Agent | 10050 | Server -> Agent (passive checks) |
| Server/Proxy | 10051 | Agent -> Server (active checks, trapper) |
| Frontend | 80/443 | Browser -> Web UI |

## Trigger Expression Quick Reference

```
avg(/host/system.cpu.load[all,avg1],5m) > 5           # CPU high for 5 min
last(/host/vfs.fs.size[/,pused]) > 90                  # Disk > 90%
last(/host/proc.num[nginx]) = 0                        # Service down
nodata(/host/agent.ping,5m) = 1                        # Agent unreachable
max(/host/vm.memory.size[available],15m) < 104857600   # Memory < 100MB
find(/host/log[/var/log/app.log],60s,"regexp","FATAL|ERROR") = 1
```

**Severity levels:** Not classified (gray), Information (blue), Warning (yellow), Average (orange), High (orange-red), Disaster (red).

**Hysteresis:** Separate problem and recovery expressions prevent flapping. Alert at CPU > 90%, recover at CPU < 80%.

## Low-Level Discovery (LLD) Quick Reference

LLD automatically discovers dynamic entities (filesystems, interfaces, databases) and creates items/triggers from prototypes.

**Built-in discovery keys:**
- `vfs.fs.discovery` -- Filesystems (`{#FSNAME}`, `{#FSTYPE}`)
- `net.if.discovery` -- Network interfaces (`{#IFNAME}`)
- `vfs.dev.discovery` -- Block devices
- `system.cpu.discovery` -- CPU cores

From 7.0 the official OS templates prefer `vfs.fs.get` with dependent items over `vfs.fs.discovery` plus separate polls. 8.0 adds `net.if.get` and `vfs.dev.get`.

**Item prototype example:**
- Key: `vfs.fs.size[{#FSNAME},pused]`
- Name: `Filesystem {#FSNAME}: Used space in %`

**Filters:** Restrict discovered entities (e.g., `{#FSTYPE}` matches `ext4|xfs|btrfs`).
**Overrides:** Per-entity customization without modifying prototypes (e.g., disable `/tmp` disk-full trigger).

## Top 10 Operational Rules

1. **Use templates for everything** -- Never configure items/triggers directly on hosts. Templates enable reuse, git versioning, and consistent monitoring.
2. **Deploy Agent2 on new hosts** -- Plugin architecture provides native database, Redis, Docker, and Kubernetes monitoring without custom scripts.
3. **Use dependent items aggressively** -- One master HTTP call, many extracted metrics. Reduces polling overhead and API calls.
4. **Tag all triggers** -- Use `component`, `scope`, `service` tags for alert routing, dashboard filtering, and event correlation.
5. **Deploy proxies by network zone** -- DMZ, remote office, cloud VPC. Active proxy mode reduces firewall complexity.
6. **Use TimescaleDB for PostgreSQL** -- Hypertables with compression achieve 5-10x compression on history data and improve write throughput.
7. **Monitor Zabbix itself** -- Use `zabbix[*]` internal items to track queue depths, process busy %, and cache hit ratios.
8. **Use proxy groups (7.0+)** -- Multiple proxies in a group for automatic failover and load distribution.
9. **Export templates as YAML to git** -- Version control templates. Use CI/CD to import to staging before production.
10. **Tune housekeeping** -- With TimescaleDB, enable "Override item history period" and "Override item trend period" so Zabbix drops whole chunks instead of deleting rows. Keep the housekeeper running, because it also cleans events, sessions, and problems.

## Common Pitfalls

**1. Database growth without TimescaleDB**
History tables grow unbounded. Without TimescaleDB compression, a 10,000-host deployment can consume hundreds of GB within months. TimescaleDB compression reduces storage 5-10x.

**2. All items polling at :00 seconds**
Default intervals cause all items to fire simultaneously, creating polling spikes. Use randomized delays or offset intervals to distribute load.

**3. Missing trigger dependencies**
Without dependencies, a network switch failure generates alerts for every host behind it. Set upstream triggers as dependencies to suppress downstream alert storms.

**4. Not using discovery filters**
LLD without filters creates items for tmpfs, devtmpfs, loopback, and virtual interfaces. Always filter discovery results to meaningful entities.

**5. Classic agent when Agent2 is available**
Classic agent requires UserParameters and external scripts for database and container monitoring. Agent2 has native plugins for these.

**6. Passive proxy mode in firewalled environments**
Passive proxy requires the server to initiate connections to the proxy. Active proxy mode is preferred since only the proxy needs outbound access.

## Official Vendor Sources
Cite and fetch only these domains for Zabbix; anything else needs owner vetting.
- Vendor: Zabbix LLC
- Domains: `www.zabbix.com`, `github.com/zabbix`
- Key pages: https://www.zabbix.com/life_cycle_and_release_policy, https://www.zabbix.com/rn/rn8.0.0, https://www.zabbix.com/documentation/current/en/manual/installation/upgrade, https://www.zabbix.com/documentation/current/en/manual/encryption, https://www.zabbix.com/documentation/current/en/manual/security/using_pre_shared_keys, https://www.zabbix.com/documentation/current/en/manual/config/secrets

## Post-Quantum Cryptography (PQC)

As of 2026-12, Zabbix publishes no PQC statement. Server, proxy and agent encryption (`TLSConnect`/`TLSAccept` = `cert` or `psk`) uses the OpenSSL or GnuTLS that Zabbix was built with (Zabbix 8.0 docs list OpenSSL up to 3.5.x and TLS 1.2/1.3 depending on the library; default is unencrypted). An OpenSSL 3.5+ build offers hybrid `X25519MLKEM768` by default in TLS 1.3 for certificate mode [UNVERIFIED for Zabbix builds]. The frontend is decided by its web server, and the Java gateway by its JDK.

- **Always check the linked library** (`ldd $(command -v zabbix_server) | grep -Ei 'ssl|gnutls'`) on server, proxies and agents. One old agent or proxy keeps its link classical.
- **Use PSK mode with random 256-bit keys for WAN proxy-to-server links if the build is classical.** A recorded PSK session stays protected as long as the PSK remains secret. Certificate mode relies on (EC)DHE key exchange and needs the hybrid to resist harvesting.
- **Never leave `TLSConnect=unencrypted`** on links that cross untrusted networks. Plaintext is a bigger risk today.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Server, proxy (active/passive, proxy groups), Agent vs Agent2, frontend, database backends (PostgreSQL + TimescaleDB, MySQL), monitoring methods (SNMP, IPMI, HTTP, JMX, trapper, Prometheus), HA cluster, security hardening. Read for deployment and architecture questions.
- `references/features.md` -- Templates (inheritance, groups, export/import), items (types, keys, preprocessing, history/trends), triggers (expressions, severity, dependencies, correlation), LLD (discovery rules, prototypes, filters, overrides, lifetime), dashboards (widgets, network maps, host groups, SLA). Read for configuration and feature questions.
- `references/encryption.md` -- Storage (plaintext PSKs/keys, DB, vaults), transport (cert/PSK modes, libraries, unencrypted default, frontend HTTPS), PQ status, actions, sources. Read for encryption questions.
- `references/diagnostics.md` -- Performance tuning (server processes, cache sizes, item intervals, database tuning), housekeeping, monitoring scale reference, common issues, maintenance windows, internal monitoring. Read for troubleshooting and optimization.

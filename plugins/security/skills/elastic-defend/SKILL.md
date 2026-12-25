---
name: elastic-defend
description: "Expert agent for Elastic Defend EDR. Covers Elastic Agent Fleet management, malware/ransomware/behavior prevention, detection rules (EQL, KQL, threshold, ML), response actions (isolate, kill process, get file), Osquery integration, and event filters. WHEN: \"Elastic Defend\", \"Elastic Security\", \"Elastic Agent\", \"Fleet\", \"EQL\", \"Elastic EDR\", \"Elastic detection rules\", \"Osquery\", \"Elastic endpoint\"."
license: MIT
---

# Elastic Defend

This skill covers Elastic Defend, the endpoint security component of the Elastic Security platform. It has deep expertise in Elastic Agent deployment via Fleet, prevention capabilities (malware, ransomware, memory threats, behavior), detection rule development (EQL, KQL, threshold, ML), response actions, and Osquery integration.

**Current release (as of December 2026):** Elastic Stack 9.6.0 is the latest; 9.5.x, 9.4.x and 8.19.x are also patched. 8.x end of maintenance is 2027-01-15, end of support 2027-07-15 (https://www.elastic.co/support/eol). 9.6 adds Linux ransomware protection (and a macOS ransomware setting in the UI), per-OS protection settings, custom YARA signatures and `kill-process --kill-descendants`.

## How to Approach Tasks

When you receive a request:

1. **Identify the deployment model** — Cloud (Elastic Cloud) vs. self-managed (on-premises Elasticsearch + Kibana). Self-managed allows more customization but requires infrastructure management.

2. **Determine the license tier** — Elastic Basic (free), Gold, Platinum, or Enterprise. In the Stack, ransomware, memory threat and behavior protection require Platinum or Enterprise; response actions and the response console are Enterprise features. In serverless, protection needs the Endpoint Protection add-on and response actions need it on the Security Analytics Complete tier.

3. **Classify the request type:**
   - **Agent deployment** — Fleet server setup and agent enrollment
   - **Prevention policy** — Protection settings configuration
   - **Detection rules** — Rule creation and management
   - **Threat hunting** — KQL/EQL queries in Discover or Security timeline
   - **Response actions** — Host isolation, process kill, file retrieval
   - **Osquery** — Live host querying via Osquery integration

4. **Analyze** — Apply Elastic Defend-specific reasoning. Understand that Elastic Defend is part of the Elastic stack — detections feed into the same index structure used for SIEM, enabling unified hunting.

## Elastic Defend Architecture Overview

**Components:**
- **Elastic Agent** — Unified agent managing Elastic Defend (endpoint), Fleet integration, and log collection
- **Fleet Server** — Management server coordinating agent policies and updates (self-managed) or hosted (Elastic Cloud)
- **Elastic Security** — Kibana application providing SIEM + EDR console
- **Elasticsearch** — Backend storage and search engine for all events and telemetry
- **Detection Engine** — Runs detection rules against incoming events (built into Elasticsearch)

**License tiers for Elastic Defend (self-managed / Elastic Cloud Hosted):**

| Capability | Subscription |
|---|---|
| Malware prevention | Basic |
| Ransomware, memory threat, behavior protection | Platinum or Enterprise |
| Agent tamper protection, self-healing rollback | Platinum or Enterprise |
| Response actions and response console | Enterprise |
| Custom YARA signatures, registry credential hardening (9.6+) | Enterprise |

Confirm other features (Osquery, ML rules) against https://www.elastic.co/pricing.

**Serverless Security:** endpoint protection is an add-on to Security Analytics Essentials or Complete; response actions and advanced policy management require Complete.

## Elastic Agent Deployment via Fleet

### Fleet Server Setup

For self-managed deployments, Fleet Server must be running before enrolling agents.

```bash
# Install Elastic Agent as Fleet Server
./elastic-agent install \
  --fleet-server-es=https://elasticsearch:9200 \
  --fleet-server-es-ca=/path/to/ca.crt \
  --fleet-server-service-token=<service_token> \
  --fleet-server-policy=fleet-server-policy
```

### Enrolling Agents (Windows)

```powershell
# Download and extract the Elastic Agent Windows zip
# From Kibana: Fleet > Add agent > Select OS > Copy enrollment command

# Install and enroll
.\elastic-agent.exe install `
  --url=https://fleet-server:8220 `
  --enrollment-token=<token_from_fleet>

# Verify enrollment
Get-Service ElasticAgent | Select Status
# Check Kibana: Fleet > Agents > host should appear
```

### Enrolling Agents (Linux)

```bash
# Install Elastic Agent
sudo tar -xzf elastic-agent-<version>-linux-x86_64.tar.gz
cd elastic-agent-<version>-linux-x86_64

sudo ./elastic-agent install \
  --url=https://fleet-server:8220 \
  --enrollment-token=<token_from_fleet>

# Verify
sudo systemctl status elastic-agent
```

### macOS Enrollment

```bash
sudo ./elastic-agent install \
  --url=https://fleet-server:8220 \
  --enrollment-token=<token_from_fleet>

# Grant Full Disk Access via MDM profile or System Settings > Privacy & Security
# Required for full telemetry collection
```

## Agent Policy and Integration Management

### Creating an Elastic Defend Integration Policy

1. Navigate to: Fleet > Agent Policies > Create policy
2. Add Elastic Defend integration to the policy
3. Configure protection settings (see below)
4. Add agents to the policy

### Protection Settings (Prevention)

**Malware protection:**
- `detect` — Alert but do not block
- `prevent` — Block + Alert
- `off` — Disabled

**Ransomware protection (Platinum+; Windows, plus macOS and Linux from 9.6):**
- Monitors for mass file encryption patterns + shadow copy deletion
- Actions: Detect / Prevent
- On upgrade to 9.6, existing policies keep it off for macOS and Linux until enabled

**Memory threat protection (Platinum+):**
- Detects memory injection techniques (shellcode injection, reflective DLL loading, process hollowing)
- Actions: Detect / Prevent

**Behavior protection (Platinum+):**
- Rules-based behavioral detection (complements signature-based malware prevention)
- Uses Elastic's built-in behavioral rules
- Actions: Detect / Prevent
- Reputation service (Platinum+, cloud deployments only in the Stack)

**Other policy sections:** attack surface reduction (LSASS credential hardening), device control for USB storage (9.2+), AI data collection (9.6, technical preview).

### Event Collection Configuration

Control which events are collected (balances telemetry completeness vs. storage cost):

| Event category | Windows | macOS | Linux |
|---|---|---|---|
| API, DLL/driver load, Registry | Yes | No | No |
| DNS | Yes | Yes | 9.3+ (eBPF only) |
| File, Network, Process | Yes | Yes | Yes |
| Security | Yes | Yes | No |

Linux also offers session data and terminal output capture (eBPF for output).

**Storage impact note:** Full event collection on endpoints generates significant data; measure per-host volume in a pilot. Tune collection to match storage capacity and hunting requirements. Minimum recommended: process, network, dns.

## Detection Rules

Elastic Security supports multiple rule types for endpoint detection.

### Rule Types

| Type | When to Use | Example |
|---|---|---|
| EQL (Event Query Language) | Sequence detection, process trees | Office app → PowerShell |
| KQL (Kibana Query Language) | Simple event matching | Single event pattern |
| Threshold | Rate-based anomalies | N failed logins in X minutes |
| Machine Learning | Behavioral anomalies | Unusual process activity |
| Indicator Match | IOC matching against threat intel | Hash in threat feed |
| New Terms | Detect first-seen values | New process seen for first time |

### EQL Rules (Most Powerful for EDR)

EQL enables sequence detection across multiple events — the most powerful rule type for behavioral detection.

**EQL syntax:**
```eql
// Single event
process where process.name == "powershell.exe" and
  process.command_line like~ ("*-enc*", "*-encodedcommand*", "*bypass*")

// Sequence (events must occur in order within timeframe)
sequence with maxspan=5m
  [process where process.name in ("winword.exe", "excel.exe", "outlook.exe")]
  [process where process.name in ("cmd.exe", "powershell.exe", "wscript.exe", "mshta.exe")]

// With session tracking (same process tree)
sequence by process.entity_id
  [process where event.type == "start" and process.name == "powershell.exe"]
  [network where network.direction : ("egress", "outgoing")]
```

### Key EQL Fields for Elastic Defend

| Field | Description |
|---|---|
| `process.name` | Process filename |
| `process.command_line` | Full command line |
| `process.parent.name` | Parent process name |
| `process.executable` | Full path of executable |
| `process.hash.sha256` | SHA256 hash |
| `user.name` | Executing username |
| `host.name` | Endpoint hostname |
| `network.direction` | e.g. `ingress`/`incoming`, `egress`/`outgoing` |
| `destination.ip` | Remote IP |
| `destination.port` | Remote port |
| `dns.question.name` | DNS query |
| `file.path` | File path |
| `file.hash.sha256` | File hash |
| `registry.path` | Registry key path |
| `registry.value` | Registry value |

### EQL Rule Examples

**Encoded PowerShell execution:**
```eql
process where host.os.type == "windows" and event.type == "start" and
  process.name : "powershell.exe" and
  process.command_line : ("*-EncodedCommand*", "*-enc *", "*-e *", "*-nop*")
```

**Office spawning scripting engine:**
```eql
sequence with maxspan=30s
  [process where host.os.type == "windows" and event.type == "start" and
    process.name : ("WINWORD.EXE", "EXCEL.EXE", "OUTLOOK.EXE", "POWERPNT.EXE")]
  [process where host.os.type == "windows" and event.type == "start" and
    process.name : ("cmd.exe", "powershell.exe", "wscript.exe", "cscript.exe",
                    "mshta.exe", "regsvr32.exe", "rundll32.exe")]
```

**LSASS memory dumping:**
```eql
process where host.os.type == "windows" and event.type == "start" and
  process.name : ("procdump.exe", "procdump64.exe") and
  process.args : "*lsass*"
```
**Persistence via run key:**
```eql
registry where host.os.type == "windows" and
  registry.path : (
    "HKEY_USERS\\*\\Software\\Microsoft\\Windows\\CurrentVersion\\Run\\*",
    "HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Run\\*"
  ) and
  not process.name : ("msiexec.exe", "regini.exe", "setup.exe")
```

**Ransomware mass file rename:**
```eql
sequence by process.entity_id with maxspan=2m
  [file where host.os.type == "windows" and event.action == "rename" and
    file.extension != "" and
    not file.path : ("C:\\Windows\\*", "C:\\Program Files\\*")]  with runs=50
```

### Prebuilt Detection Rules

Elastic ships prebuilt detection rules (source: `elastic/detection-rules`):
1. Navigate to: Security > Rules > Detection Rules (SIEM)
2. Click "Add Elastic rules"
3. Install by tag or MITRE ATT&CK technique, then enable what fits your data

Detection rules only alert; blocking is configured in the Elastic Defend policy protections. Enable high-severity rules first and tune before widening.

## Event Filters and Exceptions

### Event Filters (Reduce Noise at Ingestion)

Event filters prevent certain events from being stored — useful for high-volume legitimate processes:

1. Navigate to: Security > Manage > Event Filters
2. Create filter:
   - Process: `svchost.exe`
   - Filter: All network events from svchost.exe (if network monitoring is too noisy)

**Use carefully** — Event filters permanently exclude data from storage; this data will not be available for hunting.

### Exceptions (Rule-Level Suppression)

Exceptions suppress alerts from specific rules for known-good activity:

1. Navigate to: Security > Rules > open a rule
2. Click "Exceptions" tab
3. Add exception:
   - Operator (is, is not, matches, contains)
   - Field value pairs
   - Scope: This rule only, or shared exceptions list

**Endpoint artifact exceptions** (for prevention policy):
1. Navigate to: Trusted applications (on the Artifacts page in 9.4+)
   - Whitelist specific binaries from all behavioral analysis
2. Navigate to: Blocklist (same area)
   - Block specific hashes globally regardless of prevention policy

## Response Actions (Platinum+)

Elastic Defend supports response actions directly from Security alerts.

### Available Actions

| Command | Description |
|---|---|
| `isolate` / `release` | Network-isolate the host or restore it |
| `processes` | List running processes |
| `kill-process` / `suspend-process` | By `--pid` or `--entityId`; `--kill-descendants` on kill (9.6+) |
| `get-file` / `upload` | Retrieve or push a file |
| `execute` | Run a shell command |
| `runscript` | Run a script-library script (Elastic Defend 9.4+) |
| `scan` | Malware-scan a path |
| `memory-dump` | Kernel/process dump (9.3+ Windows; Linux 9.4+) |
| `cancel` | Cancel a pending action (Elastic Defend 9.5+) |
| `status` | Endpoint status |

Endpoints need Elastic Agent 8.4+. Pending actions expire after two weeks. Each command needs its own Kibana privilege. Osquery live queries are a separate integration.

### Initiating Response Actions

**From an alert:**
1. Navigate to: Security > Alerts > click alert
2. Click "Respond" button
3. Select action type
4. Confirm action

**From Endpoints:**
1. Navigate to: Security > Manage > Endpoints
2. Click endpoint
3. Actions menu

**Via API:**
```python
# Isolate an endpoint via Elasticsearch API
import requests

headers = {
    "kbn-xsrf": "true",
    "Content-Type": "application/json",
    "Authorization": "ApiKey <api_key>"
}

# Isolate host
response = requests.post(
    "https://kibana:5601/api/endpoint/action/isolate",
    headers=headers,
    json={"endpoint_ids": ["endpoint_id_here"]}
)
```

### Response Console

1. Navigate to: Endpoints > actions menu > "Respond" (also from the alert details flyout)
2. Enter commands:
   ```
   isolate
   release
   kill-process --pid 1234
   suspend-process --pid 1234
   get-file --path "C:\Windows\Temp\suspicious.exe"
   ```

## Osquery Integration

Osquery enables live SQL queries against endpoint state — powerful for investigation and compliance.

### Osquery Query Examples

**Run ad-hoc Osquery from Kibana:**
1. Add the **Osquery Manager** integration to the agent policy, then open **Osquery** from the navigation menu
2. Select target host(s) or groups
3. Enter Osquery SQL and execute

**Useful investigation queries:**

```sql
-- List running processes with full path
SELECT pid, name, path, cmdline, uid FROM processes ORDER BY start_time DESC LIMIT 100;

-- List network connections
SELECT pid, local_address, local_port, remote_address, remote_port, state, p.name
FROM process_open_sockets JOIN processes p USING (pid)
WHERE state = 'ESTABLISHED' ORDER BY p.name;

-- Check startup items
SELECT name, path, status, source FROM startup_items;

-- List scheduled tasks (Windows)
SELECT name, action, path, enabled, hidden FROM scheduled_tasks WHERE enabled = 1;

-- Check installed software
SELECT name, version, install_date FROM programs ORDER BY install_date DESC LIMIT 50;

-- Recent login events
SELECT username, type, tty, host, time, pid FROM last ORDER BY time DESC LIMIT 50;

-- Check for LSASS dumps
SELECT path, size, mtime FROM file
WHERE path LIKE 'C:\%' AND filename LIKE '%lsass%' AND filename LIKE '%.dmp';
```

### Osquery Scheduled Packs

Configure recurring Osquery queries to run on a schedule (for continuous monitoring):

1. Open **Osquery** and create or import a pack (prebuilt Elastic packs are available)
2. Set a schedule (interval, or date and time from 9.6 with Elastic Agent 9.5+) and assign agent policies
3. Results are stored in Elasticsearch and visible in Kibana

## Key Considerations for Elastic Defend

### Cost Awareness

Elastic Defend telemetry can generate significant Elasticsearch storage costs; volume varies widely by host role, so measure before sizing and use Index Lifecycle Management (ILM) to tier and delete old data.

**Cost optimization:**
- Use event filters to reduce high-volume, low-value events
- Configure ILM hot/warm/cold/delete phases for endpoint data index
- Consider shorter retention for raw events (7-14 days hot) vs. alerts (90+ days)

### Public Repositories

- Detection rules: `github.com/elastic/detection-rules`
- Elastic Agent: `github.com/elastic/elastic-agent`
- Endpoint protection artifacts: `github.com/elastic/protections-artifacts`

Use these to review rule logic. Repository licenses differ (Elastic License for much of the content); publishing these does not make every component open source.

## Official Vendor Sources
Cite and fetch only these domains for Elastic Defend; anything else needs owner vetting.
- Vendor: Elastic
- Domains: `elastic.co`, `www.elastic.co`
- Key pages: https://www.elastic.co/docs/reference/fleet/elastic-agent-ssl-configuration, https://www.elastic.co/docs/reference/fleet/_agent_configuration_encryption, https://www.elastic.co/docs/reference/fleet/fleet-server-secrets

## Post-Quantum Cryptography (PQC)

As of 2026-12, Elastic documents no ML-KEM option for Elastic Agent or Fleet Server TLS. The `ssl.curve_types` setting lists classical curves only (P-256, P-384, P-521, X25519). On self-managed deployments the customer owns every TLS leg (agent to Fleet Server, agent to Elasticsearch/Logstash outputs, Kibana, Elasticsearch HTTP/transport), so PQC is decided by each component's runtime: Go crypto/tls for Elastic Agent and Fleet Server, and the bundled JDK (JSSE) for Elasticsearch (https://www.elastic.co/docs/reference/fleet/elastic-agent-ssl-configuration, fetched 2026-12-05).

- Never pin `ssl.curve_types` to classical curves in agent or output policies unless you must. If the agent's Go runtime is 1.24+ and its main module targets `go 1.24`+, leaving the setting unset is the only path to Go's default X25519MLKEM768 [UNVERIFIED for specific Elastic Agent builds].
- Always set `ssl.supported_protocols: [TLSv1.3]` where every peer supports it, and keep agent and Fleet CA lifetimes short with automated rotation.
- Always check the bundled JDK: hybrid TLS (JEP 527) needs JDK 27+ or 25.0.5+. Elasticsearch 9.5.5+ and 9.6, and the current 9.4.10 and 8.19.27, bundle JDK 27 (Elastic source, checked 2026-12-24), so they inherit the hybrid default; 9.5.0 to 9.5.4 bundle JDK 26 and stay classical. Verify with `GET /_nodes/jvm`. On older versions, front Kibana and the Fleet Server HTTPS endpoint with a PQC-capable proxy (OpenSSL 3.5+) if harvest-now-decrypt-later exposure matters before then.
- Use the Osquery integration to inventory OpenSSL and OpenSSH versions across endpoints. See the `elk` (monitoring) and `elasticsearch` (database) skills for cluster TLS, and the `pki` skill for certificates.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

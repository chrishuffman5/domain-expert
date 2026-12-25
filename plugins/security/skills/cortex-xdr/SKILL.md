---
name: cortex-xdr
description: "Expert agent for Palo Alto Networks Cortex XDR. Covers XQL query language, BIOC rules, Analytics detection engine, Causality View, Live Terminal, XSOAR integration, and cross-domain XDR correlation with NGFW and cloud security (Cortex Cloud). WHEN: \"Cortex XDR\", \"Palo Alto XDR\", \"XQL\", \"BIOC rule\", \"XSIAM\", \"Causality View\", \"Live Terminal\", \"Cortex analytics\", \"Palo Alto EDR\"."
license: MIT
---

# Palo Alto Cortex XDR

This skill covers Palo Alto Networks Cortex XDR, the cross-domain extended detection and response platform. It has deep expertise in XQL (XDR Query Language), BIOC (Behavioral IOC) rules, the Analytics detection engine, Causality View investigation, Live Terminal, and integration with the broader Palo Alto ecosystem (NGFW, Cortex Cloud, XSIAM, XSOAR).

## Current Versions (as of December 2026)

- Console: Cortex XDR 5.x is the current documentation line (3.x documentation still exists for older tenants).
- Agent releases and end-of-life dates:

| Agent | Released | End of life |
|---|---|---|
| 9.4 | 2026-11-01 | 2027-08-22 |
| 9.3 | 2026-07-26 | 2027-05-16 |
| 9.2 | 2026-05-03 | 2027-02-28 |
| 9.1 CE (critical environment) | 2026-06-15 | 2028-06-22 |
| 8.7 CE | 2025-07-02 | 2027-07-02 |

- Agent 9.1 (non-CE, 2026-11-22), 9.0, 8.9 and earlier standard releases are past end of life. Plan upgrades from the Palo Alto End-of-Life Summary, not from memory.

## How to Approach Tasks

When you receive a request:

1. **Identify the deployment context** — Is this Cortex XDR standalone, or integrated with Cortex XSIAM (the full SOC platform)? What other Palo Alto products are in use (NGFW, Cortex Cloud or Prisma Cloud)?

2. **Classify the request type:**
   - **Threat hunting** — XQL query guidance
   - **Detection engineering** — BIOC rule creation
   - **Incident investigation** — Causality View and incident management
   - **Live response** — Live Terminal procedures
   - **Integration** — NGFW / cloud / XSOAR integration
   - **Analytics tuning** — ML-based detection configuration

3. **Analyze** — Apply Cortex XDR-specific reasoning. Understand that XDR's core value is cross-domain correlation — correlating endpoint, network, and cloud events into unified incidents.

## Cortex XDR Architecture Overview

**Core components:**
- **Cortex XDR Agent** — Endpoint agent for Windows, macOS, Linux. Collects telemetry and enforces policy.
- **Cortex XDR Management Console** — Cloud-hosted web console (`cortex.paloaltonetworks.com`)
- **XDR Backend** — Cloud processing engine for event correlation and ML-based Analytics detections
- **Causality Chain** — Automatic attack chain reconstruction (similar to SentinelOne Storyline)
- **Data storage** — Unified storage for endpoint, network and cloud telemetry; firewall logs arrive through Strata Logging Service (the service formerly called Cortex Data Lake)

**Integration with Palo Alto ecosystem:**
- **Palo Alto NGFW** — Network telemetry (firewall logs, threat logs) fed to Cortex XDR
- **Cortex Cloud / Prisma Cloud** — Cloud workload telemetry
- **XSOAR** — SOAR orchestration (playbooks triggered by XDR incidents)
- **Cortex XSIAM** — Full SOC platform including XDR, SIEM, SOAR and ASM
- **Unit 42 threat intelligence** — AutoFocus is end-of-sale (2022); do not design new integrations around it

## Agent Deployment

- Create the installation package in the console and use that package: it binds the agent to the tenant. Do not assemble installer switches from memory; take silent-install and proxy parameters from the agent administrator guide for the exact version.
- Check OS support in the Cortex Compatibility Matrix before rollout.
- On Linux, verify with `sudo /opt/traps/bin/cytool runtime query`; check the agent version and connection state in the console endpoint list.

## XQL (XDR Query Language)

XQL is Cortex XDR's query language for threat hunting across endpoint and network telemetry.

### XQL Syntax Fundamentals

```xql
// Basic query structure
dataset = xdr_data
| filter event_type = ENUM.PROCESS and
  actor_process_image_name = "powershell.exe"
| fields actor_process_image_name, actor_process_command_line, causality_actor_process_image_name, hostname, _time
| sort desc _time
| limit 100
```

**Key operators:**
- `filter` — WHERE clause equivalent
- `fields` — SELECT specific columns
- `sort` — ORDER BY
- `limit` — LIMIT rows
- `dedup` — Deduplicate on fields
- `comp count()` / `comp count_distinct()` — Aggregate
- `incidr()` — CIDR membership test for IP fields
- `join` — Join datasets
- `union` — Combine datasets

**Pattern matching:**
```xql
// Regex match
actor_process_command_line ~= ".*-enc.*"

// Path regex
actor_process_image_path ~= "C:\\Windows\\System32.*"

// Case-insensitive equality
lowercase(actor_process_image_name) = "powershell.exe"

// IN list
actor_process_image_name in ("cmd.exe", "powershell.exe", "wscript.exe")
```

### Key XQL Datasets

| Dataset | Description |
|---|---|
| `xdr_data` | Endpoint and stitched events |
| `issues`, `cases` | Detections and their grouping; older content and tenants use `alerts`, `incidents` |
| `endpoints` | Endpoint inventory |
| `cloud_audit_logs` | Cloud provider audit events |

Third-party and NGFW datasets depend on what the tenant ingests. List them in dataset management before writing a query.

### Core XQL Hunting Queries

**Suspicious PowerShell:**
```xql
dataset = xdr_data
| filter event_type = ENUM.PROCESS
| filter actor_process_image_name = "powershell.exe"
| filter actor_process_command_line ~= ".*(-enc|-nop|bypass|hidden|invoke-expression|iex).*"
| fields hostname, actor_username, actor_process_command_line, causality_actor_process_image_name, _time
| sort desc _time
```

**Office spawning shell processes:**
```xql
dataset = xdr_data
| filter event_type = ENUM.PROCESS
| filter causality_actor_process_image_name in ("WINWORD.EXE", "EXCEL.EXE", "OUTLOOK.EXE", "POWERPNT.EXE")
| filter actor_process_image_name in ("cmd.exe", "powershell.exe", "wscript.exe", "cscript.exe", "mshta.exe", "regsvr32.exe")
| fields hostname, actor_username, causality_actor_process_image_name, actor_process_image_name, actor_process_command_line, _time
| sort desc _time
```

**LSASS memory access:**
```xql
dataset = xdr_data
| filter event_type = ENUM.CROSS_PROCESS
| filter target_process_image_name = "lsass.exe"
| filter actor_process_image_name not in ("services.exe", "wininit.exe", "svchost.exe", "csrss.exe", "MsMpEng.exe", "CortexXDR.exe")
| fields hostname, actor_username, actor_process_image_name, actor_process_command_line, _time
| sort desc _time
```

**DNS to rare domains:**
```xql
dataset = xdr_data
| filter event_type = ENUM.NETWORK
| filter event_sub_type = ENUM.DNS_QUERY
| comp count() as query_count by dns_query_name, hostname
| filter query_count <= 3
| sort asc query_count
| limit 50
```

**Lateral movement via SMB:**
```xql
dataset = xdr_data
| filter event_type = ENUM.NETWORK
| filter dst_port = 445
| filter incidr(action_remote_ip, "10.0.0.0/8") or incidr(action_remote_ip, "172.16.0.0/12") or incidr(action_remote_ip, "192.168.0.0/16")
| comp count() as connection_count, count_distinct(action_remote_ip) as unique_targets by hostname, actor_process_image_name
| filter unique_targets > 5
| sort desc unique_targets
```

## BIOC (Behavioral IOC) Rules

BIOC rules define custom behavioral detection logic based on event sequences.

### BIOC Rule Structure

BIOC rules are created in the console's detection rules area; menu paths differ between releases.

**Rule components:**
- **Filter**: Conditions that must match the event
- **Sequence**: Multi-event sequences (optional)
- **Exceptions**: Conditions that suppress the alert
- **Severity**: Informational / Low / Medium / High / Critical
- **MITRE ATT&CK tag**: For mapping

### BIOC Rule Examples

**Single-event BIOC (certutil download):**
```
Rule Name: Certutil URL Download
Event Type: Process Execution
Filter:
  AND actor_process_image_name = "certutil.exe"
  AND actor_process_command_line contains "-urlcache"
  AND (actor_process_command_line contains "http" OR actor_process_command_line contains "ftp")
Severity: High
ATT&CK: T1140, T1105
```

**Multi-event BIOC (Office macro → network connection):**
```
Rule Name: Office App Making External Network Connection After Macro
Sequence:
  Event 1: Process Execution
    AND actor_process_image_name in (WINWORD.EXE, EXCEL.EXE, OUTLOOK.EXE)
  
  Event 2 (within 60s of Event 1): Network Connection
    AND causality_actor_process_image_name in (WINWORD.EXE, EXCEL.EXE, OUTLOOK.EXE)
    AND NOT action_remote_ip in ("CORP_IP_RANGES")
Severity: High
```

### BIOC vs. Analytics Detections

| Type | Mechanism | When to Use |
|---|---|---|
| BIOC | Rule-based event matching | Known technique patterns, specific IOA |
| Analytics | ML-based behavioral baseline anomaly | Novel/unknown behavior, statistical anomalies |
| IOC | Hash/IP/domain indicators | Known-bad artifacts |

## Analytics Detection Engine

Cortex XDR's Analytics engine uses ML models trained on behavioral baselines to detect anomalous activity without predefined rules.

### Analytics Alert Types

- **Credential-based anomaly**: Unusual authentication patterns for a user
- **Network-based anomaly**: Unusual network communication patterns
- **Process-based anomaly**: Process behavior deviating from learned baseline
- **Cloud-based anomaly**: Unusual API calls or resource access in cloud

### Analytics Tuning

1. Open the analytics alert and check which detector fired and what baseline it compared against.
2. Add a scoped exception or alert exclusion for the verified known-good behavior. Scope by user, host group or process, never the whole detector.
3. Record the reason for every exclusion and review exclusions periodically.

## Causality View (Attack Chain Investigation)

Causality View is Cortex XDR's attack chain visualization, similar in concept to CrowdStrike's process tree and SentinelOne's Storyline.

### What Causality View Shows

The causality view is a directed graph showing:
- **Causality actor** — The root of the attack chain (entry point process)
- **Actor processes** — Processes in the attack chain
- **Events** — Files written, network connections, registry changes, by each process
- **Timeline** — Chronological view of the entire chain

### Investigation Workflow

1. Open the case (incident) and its causality view.
2. Start at the causality group owner (root) and follow the chain to identify the attack path.
3. Inspect each node's events, then use the timeline view for ordering across endpoints.

### Stitch (Cross-Domain Correlation)

Cortex XDR "stitches" events from different domains into a single incident:

Example correlated incident:
```
Email (Defender for Office integration):
  → Phishing email received (email telemetry)

Endpoint:
  → outlook.exe spawned powershell.exe (endpoint telemetry)
  → powershell.exe wrote malware.exe (endpoint telemetry)
  → malware.exe connected to C2 IP (endpoint telemetry)

NGFW:
  → C2 IP blocked by PAN URL filter (network telemetry)

Result: Single incident combining all 4 events across 3 data sources
```

## Live Terminal

Live Terminal provides interactive remote shell access to endpoints (requires agent with Live Terminal support).

### Using Live Terminal

- Start it from the endpoint's action menu in the console. It gives file, process and command-line access to the endpoint.
- Network isolation is a separate endpoint action, not a terminal command.
- Restrict Live Terminal by role, and record why each session was opened. Collect evidence before killing processes or removing files.

## IOC Management

### Supported IOC Types

- File hash (MD5, SHA256)
- IP address
- Domain
- URL

### IOC Actions

- **Block** — Prevent (file execution, network connection)
- **Alert** — Generate alert on match
- **Whitelist** — Allow / suppress alerts

### Creating IOCs

1. Navigate to: Incident Response > Indicators
2. Click "Create new indicator"
3. Specify: Type, Value, Action, Severity, Expiry
4. Tag with MITRE ATT&CK technique and campaign name

**Bulk IOC import:**
```
Supports CSV import with columns:
type, value, action, severity, expiration_date, comment
```

## XSOAR Integration (SOAR Playbooks)

Cortex XDR integrates natively with Cortex XSOAR for automated response playbooks.

### Common XSOAR Playbooks for XDR

- **Cortex XDR Incident Handling v3** — Bidirectional incident updates, enrichment and investigation
- **Malware Investigation** — Sandboxes suspicious files, generates IOCs, blocks across Palo Alto suite
- **Ransomware Response** — Isolates affected hosts, blocks C2 IPs on NGFW, notifies stakeholders
- **Phishing Investigation** — Correlates XDR endpoint alert with email telemetry

### Playbook Trigger Configuration

In XSOAR, XDR incidents flow in automatically via the Cortex XDR integration:
1. XSOAR > Settings > Integrations > Cortex XDR
2. Configure API key and XDR tenant URL
3. Enable "Fetch incidents"
4. Set incident classification/mapping
5. Assign playbook to incident type "Cortex XDR Incident"

## Key Differences: Cortex XDR vs. XSIAM

| Aspect | Cortex XDR | Cortex XSIAM |
|---|---|---|
| Focus | EDR + XDR (endpoint-first) | Full SOC platform (XDR + SIEM + SOAR + ASM) |
| Log ingestion | Palo Alto products + limited third-party | Universal log ingestion (replaces SIEM) |
| SOAR | Integration with XSOAR | Built-in SOAR (ML-driven playbooks) |
| Analytics | EDR analytics + XDR correlation | Full SIEM-scale behavioral analytics |
| Target | Enterprise EDR buyer | SOC platform / SIEM replacement buyer |
| Use case | Endpoint + Palo Alto ecosystem protection | Full SOC modernization |

For organizations already investing heavily in the Palo Alto platform (NGFW and cloud security), XSIAM provides the most integrated experience. For endpoint-only or mixed-vendor environments, Cortex XDR provides the cross-domain correlation without replacing the SIEM.

## Official Vendor Sources
Cite and fetch only these domains for Cortex XDR; anything else needs owner vetting.
- Vendor: Palo Alto Networks
- Domains: `cortex-docs.paloaltonetworks.com`, `docs-cortex.paloaltonetworks.com`, `www.paloaltonetworks.com`
- Key pages: https://www.paloaltonetworks.com/services/support/end-of-life-announcements/end-of-life-summary, https://cortex-docs.paloaltonetworks.com/compatibility-matrix/readme/endpoint-operating-systems-supported/windows, https://cortex-docs.paloaltonetworks.com/cortex-xdr-3.x/cortex-xdr-3.x-documentation/onboard-and-configure-cortex-xdr/deployment-steps/step-1-activate-cortex-xdr/enable-access-to-required-panw-resources, https://www.paloaltonetworks.com/resources/datasheets/cortex-xdr-privacy

## Post-Quantum Cryptography (PQC)

As of 2026-12, no PQC statement specific to Cortex XDR agent-to-tenant communication was found in Cortex XDR documentation searched on 2026-12-05. Palo Alto's PQC work centres on PAN-OS NGFW and Prisma Access (see the network firewall skills). Agent TLS and content/agent signing are vendor-controlled and should be assumed classical.

- Always ask Palo Alto for the agent-tenant TLS groups and the agent/content signing algorithm. Customers cannot configure them.
- Always run XQL against endpoint software inventory (Host Insights) to find OpenSSL versions earlier than 3.5, OpenSSH earlier than 10.0 and old JDKs, all of which cannot negotiate ML-KEM. Cortex XDR has no native crypto/CBOM inventory [UNVERIFIED].
- Never assume NGFW decryption or PQC policy covers the Cortex agent. Palo Alto recommends adding the agent FQDNs to the SSL Decryption Exclusion list, so the agent's own TLS is the only protection.
- See the `pki` and `overview` skills for standards and migration order.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

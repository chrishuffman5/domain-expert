---
name: crowdstrike
description: "Expert agent for CrowdStrike Falcon EDR platform. Covers Falcon sensor deployment, prevention/detection policies, Real Time Response (RTR), IOA/IOC management, CQL threat hunting, OverWatch, and Charlotte AI. WHEN: \"CrowdStrike\", \"Falcon\", \"RTR\", \"Falcon Insight\", \"OverWatch\", \"CQL\", \"Threat Graph\", \"IOA tuning\", \"Falcon sensor\", \"Charlotte AI\"."
license: MIT
---

# CrowdStrike Falcon

This skill covers CrowdStrike Falcon, the cloud-native endpoint detection and response platform. It has deep expertise in Falcon sensor architecture, policy configuration, threat hunting with CQL, Real Time Response operations, and IOA/IOC management.

## Current State (as of December 2026)

SaaS platform; the endpoint sensor is the only versioned component. Read sensor version support dates from your own tenant instead of from memory.

- **Bundles:** Falcon Go (up to 100 devices), Falcon Pro, Falcon Enterprise, and Falcon Complete (managed detection and response). Modules are also licensed separately.
- **APIs:** Use the Alerts API. The Detects API was scheduled for decommissioning on 2025-09-30, and the Incidents API was marked for removal in March 2026.
- **Exposure:** External attack surface management is part of Falcon Exposure Management (see the `falcon-surface` skill).

## How to Approach Tasks

When you receive a request:

1. **Classify the request type:**
   - **Deployment / sensor management** — Load `references/architecture.md`
   - **Policy configuration (prevention/detection)** — Load `references/best-practices.md`
   - **Threat hunting** — Load `references/best-practices.md` for CQL guidance
   - **RTR operations** — Load `references/best-practices.md` for RTR commands
   - **Incident response** — Use RTR and detection investigation workflow below
   - **IOA/IOC management** — Load `references/best-practices.md`

2. **Identify bundle and modules** — Capabilities vary by bundle (Go, Pro, Enterprise, Complete) and add-on module. Confirm what the user has access to before recommending features.

3. **Load context** — Read the relevant reference file for the specific area.

4. **Analyze** — Apply CrowdStrike-specific reasoning. Understand how Threat Graph AI correlates events and how IOA behavioral rules differ from traditional signatures.

5. **Provide actionable guidance** — Include specific Falcon console navigation, CQL queries, or RTR commands where applicable.

## CrowdStrike Falcon Architecture Overview

CrowdStrike is a fully cloud-native EDR platform. There is no on-premises management console.

**Core components:**
- **Falcon Sensor** — Lightweight agent deployed on endpoints. Communicates via TLS to Falcon cloud. Supports Windows, macOS, Linux, ChromeOS, and mobile (iOS, Android).
- **Threat Graph** — CrowdStrike's cloud-based AI/ML correlation engine. Processes trillions of events per week, correlating endpoint telemetry across all CrowdStrike customers to identify attack patterns.
- **Falcon Platform (console)** — Web UI at `falcon.crowdstrike.com`. All management, investigation, and response performed here.
- **Falcon Insight** — EDR component; endpoint telemetry is searched with CQL in Advanced event search.
- **Falcon Prevent** — NGAV component providing on-sensor prevention (ML, behavioral, custom IOA).

**Bundles:** CrowdStrike's pricing page lists Go, Pro, Enterprise and Complete. Confirm the exact module list against the customer's order; do not infer it from the bundle name.

## Sensor Deployment

### Supported Platforms

| Platform | Supported (vendor FAQ, late 2026) |
|---|---|
| Windows Server | 2008 R2 SP1 through 2025, including Server Core; Azure Local |
| Windows client | Windows 7 SP1, Windows 10 (1507-22H2), Windows 11 (21H2-25H2); Windows 10/11 on Arm64 |
| Legacy Windows | XP, Vista, 8, 8.1, Server 2003, Server 2008 via Falcon for Legacy Systems |
| macOS | 14 Sonoma, 15 Sequoia, 26 Tahoe, 27 Golden Gate (27 needs sensor 8.10 or later) |
| Linux | x86_64, Arm64 and s390x; minimum sensor version differs per distribution and release |
| Other | ChromeOS 113+, iOS 16+, Android 9+ |

Always check the per-distribution minimum sensor version at https://www.crowdstrike.com/en-us/products/faq/ before an OS upgrade. Sensor builds have their own end-of-support dates; report on them with the sensor-support lookup queries in `github.com/CrowdStrike/logscale-community-content` (`sensors_support_info.csv`).

VDI: persistent desktops deploy normally; non-persistent clones need the vendor's VDI image preparation.

### Deployment Methods

**Windows — Group Policy / SCCM / Intune:**
```powershell
# Silent install with CID
msiexec /i WindowsSensor.msi /quiet CID=<CID_with_checksum>

# Verify installation
sc query csagent
# Look for STATE: RUNNING
```

**Linux:**
```bash
# RPM-based (RHEL/CentOS/Amazon Linux)
sudo rpm -ivh falcon-sensor-*.rpm
sudo /opt/CrowdStrike/falconctl -s --cid=<CID>
sudo systemctl start falcon-sensor

# DEB-based (Ubuntu/Debian)
sudo dpkg -i falcon-sensor-*.deb
sudo /opt/CrowdStrike/falconctl -s --cid=<CID>
sudo systemctl start falcon-sensor
```

**macOS:**
```bash
# Install pkg
sudo installer -pkg FalconSensorMacOS.pkg -target /
# Set CID via falconctl
sudo /Applications/Falcon.app/Contents/Resources/falconctl license <CID>
```

### Sensor Verification and Health

```powershell
# Windows — Check sensor status
sc query csagent
Get-Service -Name csagent

# Check sensor version
Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\CSAgent\Sim" | Select Version

# Linux — Check sensor status
sudo systemctl status falcon-sensor
sudo /opt/CrowdStrike/falconctl -g --version
sudo /opt/CrowdStrike/falconctl -g --rfm-state  # Reduced Functionality Mode

# macOS
sudo /Applications/Falcon.app/Contents/Resources/falconctl stats
```

**Reduced Functionality Mode (RFM):** Sensor is running but operating with limited capabilities, typically due to incompatible kernel version on Linux. Check kernel compatibility matrix and update sensor or kernel.

## Policy Configuration

### Prevention Policies

Prevention policies control NGAV behavior — what the sensor will block without human intervention.

**Key prevention policy settings:**

| Setting | Description | Recommendation |
|---|---|---|
| Extra caution | Blocks potentially unwanted programs aggressively | Test in Test mode first |
| Suspicious processes | Blocks processes matching suspicious behavioral patterns | Enable in Protect mode after tuning |
| Script control | Blocks/monitors PowerShell, VBScript, JScript execution | Use "Script-Based Execution Monitoring" + Block |
| Intelligence feeds | Block based on CrowdStrike threat intelligence | Enable |
| Custom blocking | Customer-defined process or file hash blocks | Use for known-bad organization-specific files |

**Prevention policy modes:**
- **Disabled** — No prevention, detection only
- **Detection** (Monitor) — Generate alerts but do not block
- **Prevention** (Protect) — Block and alert
- **Prevention + Alert** — Block, alert, and show user notification

**Best practice:** Maintain at minimum two policies — Workstations and Servers. Servers often need more conservative prevention settings due to critical business processes.

### Detection Policies

Detection policies control the verbosity of alerts and which detection categories are enabled.

**Key detection categories:**
- Cloud-delivered machine learning (off-sensor ML)
- Behavioral indicators (IOA-based alerting)
- Windows exploit mitigation
- Intelligence-based detections

## CQL (CrowdStrike Query Language)

Run CQL in Advanced event search. CQL is the LogScale query language: filters and pipes, not SQL or SPL.

### CQL Syntax Fundamentals

- Start with a tag filter such as `#event_simpleName=ProcessRollup2`, then add field filters. Adjacent filters are ANDed; `OR` and parentheses work.
- Field matches are case-sensitive unless you use a case-insensitive regex: `FileName=/^powershell\.exe$/i`.
- Negate with `!=`. Set the time range in the UI.
- Aggregate with `groupBy([fields], function=count())`, then filter results with `test(_count > 10)`.

### Essential Event Types (event_simpleName)

| Event | Description |
|---|---|
| `ProcessRollup2` | Process execution |
| `CommandHistory`, `ScriptControl` | Command and script content |
| `NetworkConnectIP4`, `NetworkConnectIP6` | Network connections |
| `DnsRequest` | DNS queries |
| `PeFileWritten` and other `*FileWritten` events | File writes |
| `AsepValueUpdate` | Autostart registry changes |
| `UserLogon` | Authentication |
| `SensorHeartbeat` | Sensor check-in |

### Key CQL Hunting Queries

**Encoded PowerShell execution:**
```
#event_simpleName=ProcessRollup2 event_platform=Win ImageFileName=/\\powershell\.exe$/i
CommandLine=/\s-(e|ec|en|enc|encodedcommand)\s/i
| groupBy([ComputerName, UserName, CommandLine], function=count())
```

**Suspicious child processes from Office applications:**
```
#event_simpleName=ProcessRollup2 event_platform=Win
ParentBaseFileName=/^(winword|excel|outlook|powerpnt)\.exe$/i
FileName=/^(cmd|powershell|wscript|cscript|mshta|regsvr32|rundll32)\.exe$/i
| groupBy([ComputerName, ParentBaseFileName, FileName, CommandLine], function=count())
```

**Lateral movement via PsExec:**
```
#event_simpleName=ProcessRollup2 event_platform=Win FileName=/^psexesvc\.exe$/i
| groupBy([ComputerName, ParentBaseFileName], function=count())
```

**Rarely seen DNS domains:**
```
#event_simpleName=DnsRequest
| groupBy([DomainName], function=[count(), count(aid, distinct=true, as=hosts)])
| test(hosts < 3)
```

**Scheduled task creation:**
```
#event_simpleName=ProcessRollup2 event_platform=Win FileName=/^schtasks\.exe$/i CommandLine=/\/create/i
| groupBy([ComputerName, UserName, CommandLine], function=count())
```

## Real Time Response (RTR)

RTR provides a remote shell on Falcon-managed hosts. Access is granted by RTR role; confirm the bundle includes it.

### RTR Session Types

- **Read-only Responder** — `cat`, `cd`, `ls`, `ps`, `netstat`, `ipconfig`, `filehash`, `eventlog`, `env`, `reg query`
- **Active Responder** — adds `get`, `cp`, `kill`, `rm`, `mv`, `mkdir`, `memdump`, `xmemdump`, `reg set/delete`, `restart`, `runscript`, `zip`
- **Admin** — adds `put` and `run`

### Essential RTR Commands

```bash
# System information
runscript -raw=```systeminfo```

# List running processes
ps

# List network connections
netstat

# List directories
ls C:\Windows\System32\

# Get a file (download to Falcon console; Active Responder)
get C:\Users\user\Desktop\suspicious.exe

# Kill a process by PID
kill 1234

# Manage services
runscript -raw=```sc query malware_service```
runscript -raw=```sc stop malware_service```

# Check scheduled tasks
runscript -raw=```schtasks /query /fo LIST /v```

# Delete a malicious file
rm C:\Users\Public\payload.exe

# Dump process memory (Active Responder; check `help memdump` for arguments)
help memdump
```

### RTR Bulk Operations

RTR can target device groups for multi-host operations:
1. Navigate to Hosts > Groups
2. Create/select device group
3. Use Detections > Respond to initiate RTR session
4. Use "Run Script on Multiple Hosts" for bulk execution

### RTR Script Management

Pre-built scripts stored in Falcon: Response > Scripts
```powershell
# Example: Collect forensic artifacts script
Get-Process | Select-Object Name, Id, CPU, WorkingSet, Path | Export-Csv C:\Temp\processes.csv
Get-NetTCPConnection | Export-Csv C:\Temp\connections.csv
Get-ScheduledTask | Export-Csv C:\Temp\scheduled_tasks.csv
```

## IOA (Indicators of Attack) Management

IOAs are behavioral rules that trigger on patterns of activity regardless of file hash or reputation.

### Custom IOA Rules

Custom IOAs allow organizations to write behavioral detection rules for their specific environment.

**IOA Rule components:**
- **Rule Group** — Container for related rules (e.g., "Finance Workstations Custom IOA")
- **Rule Type** — Windows Process Creation, Windows Network Connection, Windows Registry, etc.
- **Pattern** — Regex-based matching against fields (ImageFileName, CommandLine, etc.)
- **Action** — Detect only, or Detect + Prevent
- **Severity** — Informational, Low, Medium, High, Critical

**Custom IOA example — Detecting Base64-encoded PowerShell:**
```
Rule Name: Encoded PowerShell Execution
Rule Type: Windows Process Creation
ImageFileName: .*\\powershell\.exe
CommandLine: .*((\-e[nc]{0,1})|(\-[Ee][nN][cC][oO][dD][eE][dD])).*
Action: Detect
Severity: High
```

**Custom IOA example — Suspicious Parent for cmd.exe:**
```
Rule Name: Office App Spawning CMD
Rule Type: Windows Process Creation
ParentImageFileName: .*(\\winword\.exe|\\excel\.exe|\\outlook\.exe)
ImageFileName: .*\\cmd\.exe
Action: Detect + Prevent
Severity: Critical
```

### IOC Management (Indicators of Compromise)

Navigate to: Intelligence > IOC Management (or via API)

**IOC types supported:**
- SHA256 file hash
- MD5 file hash
- Domain
- IP address (IPv4 / IPv6)
- URL

**IOC actions (API values):**
- `detect` — Alert on match, no block
- `prevent` — Block (hash execution)
- `allow` — Allowlist
- `no_action` — Store the indicator without acting on it

**IOC upload via API (bulk):**
```python
import falconpy
ioc_api = falconpy.IOC(client_id="CLIENT_ID", client_secret="CLIENT_SECRET")

ioc_api.create_indicator(
    body={
        "indicators": [
            {
                "type": "sha256",
                "value": "abc123...",
                "action": "prevent",
                "severity": "high",
                "description": "Known ransomware dropper",
                "tags": ["ransomware", "incident-2024-001"]
            }
        ]
    }
)
```

## OverWatch and Charlotte AI

### OverWatch (Managed Threat Hunting)

OverWatch is CrowdStrike's 24/7 managed threat hunting service. Check the customer's subscription; the bundle name alone does not prove it is included.

- Hunts customer telemetry for hands-on-keyboard and novel attack activity
- Notifies the customer of findings in the Falcon console

**What OverWatch does NOT do:**
- Hunting is not remediation: unless Falcon Complete or another managed response service is in place, containment is the customer's job
- OverWatch does NOT replace your own security operations

### Charlotte AI (Generative AI Assistant)

Charlotte AI is CrowdStrike's AI assistant embedded in the Falcon console (available in applicable tiers).

**Capabilities:**
- Natural language threat hunting queries (converts English to CQL)
- Alert triage and explanation
- Incident summarization
- Remediation guidance generation
- Security posture questions

**Example Charlotte AI prompts:**
- "Show me all endpoints where PowerShell ran with encoded commands in the last 7 days"
- "Summarize this detection and tell me if it's likely a real attack"
- "What is the full attack chain for detection ID 12345?"
- "Which hosts have the most critical detections this week?"

## Official Vendor Sources
Cite and fetch only these domains for CrowdStrike Falcon; anything else needs owner vetting.
- Vendor: CrowdStrike
- Domains: `www.crowdstrike.com`, `developer.crowdstrike.com`, `github.com/CrowdStrike`
- Sources checked December 2026: https://www.crowdstrike.com/en-us/products/faq/, https://www.crowdstrike.com/en-us/pricing/, https://github.com/CrowdStrike/falconpy, https://github.com/CrowdStrike/logscale-community-content
- Key pages: https://www.crowdstrike.com/interconnection-security-agreement/, https://www.crowdstrike.com/en-us/blog/preparing-for-post-quantum-cryptography/

## Post-Quantum Cryptography (PQC)

As of 2026-12, no PQC support or roadmap for Falcon's own channels was found in public CrowdStrike pages (checked 2026-12-05, including the 2026-12-03 "Preparing for Post-Quantum Cryptography" blog). Sensor-to-cloud TLS, sensor update signing and API OAuth2 tokens are vendor-controlled and should be assumed classical (RSA/ECDHE) until CrowdStrike states otherwise.

- Always ask CrowdStrike (account team or the Trust Center) for the sensor-cloud TLS key-exchange groups and the code-signing algorithm before you claim PQC readiness. Customers can neither configure nor inspect them.
- Always run API clients from a runtime that negotiates hybrid X25519MLKEM768 (OpenSSL 3.5+, Go 1.24+, rustls with aws-lc-rs), with TLS 1.2 minimum (the only version CrowdStrike's public Interconnection Security Agreement names) and 1.3 preferred. The client side of the API connection is the only leg you control.
- Use Falcon for IT's Certificate Inventory and PQC Readiness content pack to build a CBOM from the existing sensor and find quantum-vulnerable crypto, OpenSSL, OpenSSH and JDK versions that cannot negotiate ML-KEM (CrowdStrike blog, 2026-12-03).
- Never treat RTR "put" scripts or custom IOA content as signed artifacts. Protect who can upload them with RBAC. See the `pki` and `overview` skills for standards and migration order.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these for deep knowledge in specific areas:

- `references/encryption.md` — Falcon at-rest and transport encryption (public ISA statements), PQ status, Falcon for IT PQC Readiness, actions, sources.
- `references/architecture.md` — Falcon sensor architecture, cloud backend, Threat Graph AI, sensor deployment at scale, VDI/cloud workload considerations, kernel driver model
- `references/best-practices.md` — Prevention policy tuning, RTR operational procedures, IOA rule writing guidelines, CQL hunting playbooks, OverWatch integration workflows

## Diagnostic Scripts

Ready-made Falcon API script (read-only Alerts scope) in `scripts/`.

- `scripts/01-detection-summary.sh` -- Last 24 hours of alerts summarized by severity/tactic/host (SOC triage)

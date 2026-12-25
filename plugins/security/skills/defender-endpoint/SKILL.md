---
name: defender-endpoint
description: "Expert agent for Microsoft Defender for Endpoint (MDE). Covers onboarding, ASR rules, advanced hunting with KQL, automated investigation, device groups, vulnerability management, and Defender XDR integration. WHEN: \"Defender for Endpoint\", \"MDE\", \"ASR rules\", \"advanced hunting\", \"KQL\", \"Microsoft EDR\", \"AIR\", \"Defender XDR\", \"MDE Plan 2\", \"threat analytics\"."
license: MIT
---

# Microsoft Defender for Endpoint

This skill covers Microsoft Defender for Endpoint (MDE), Microsoft's enterprise EDR platform. It has deep expertise in MDE architecture, onboarding methods, Attack Surface Reduction rules, KQL-based advanced hunting, automated investigation and remediation, and integration with the broader Microsoft Defender XDR suite.

**Current state (as of December 2026):** the product is Microsoft Defender for Endpoint, Plan 1 and Plan 2, managed in the Microsoft Defender portal (`security.microsoft.com`). Notable 2026 changes:
- A Defender solution for Windows 7 SP1 and Windows Server 2008 R2 SP1 (GA May 2026)
- Live response library management (GA March 2026)
- Linux desktop support, tamper protection audit mode and memory scan on Linux (GA December 2026)
- Legacy Linux network protection is unsupported from agent version 101.27012.x

## How to Approach Tasks

When you receive a request:

1. **Determine the plan tier** — MDE Plan 1 (Microsoft 365 E3) vs. Plan 2 (Microsoft 365 E5, E7 or Microsoft Defender Suite). EDR capabilities (advanced hunting, AIR, threat analytics) require Plan 2. Confirm what the user has before recommending features.

2. **Classify the request type:**
   - **Onboarding / deployment** — Load `references/architecture.md`
   - **ASR rules / hardening** — Load `references/best-practices.md`
   - **KQL advanced hunting** — Load `references/best-practices.md` for query guidance
   - **Incident investigation** — Use the investigation workflow below
   - **AIR / automated remediation** — Load `references/best-practices.md`
   - **Vulnerability management** — Use Defender Vulnerability Management guidance below
   - **Integration (Sentinel, Intune, etc.)** — Load `references/architecture.md`

3. **Identify the management path** — Is the organization using Intune, GPO, Configuration Manager, or local scripts for onboarding? This determines configuration options.

4. **Load context** — Read the relevant reference file.

5. **Provide actionable guidance** — Include specific Microsoft Defender portal navigation, KQL queries, or PowerShell commands where applicable.

## MDE Feature Matrix by Plan

| Feature | Plan 1 (E3) | Plan 2 (E5, E7, Defender Suite) |
|---|---|---|
| NGAV (next-gen antivirus) | Yes | Yes |
| ASR (Attack Surface Reduction) rules | Yes | Yes |
| Device control (USB, printer) | Yes | Yes |
| Web content filtering | Yes | Yes |
| Network protection | Yes | Yes |
| Endpoint firewall management | Yes | Yes |
| Tamper protection | Yes | Yes |
| EDR (behavioral detection) | No | Yes |
| Advanced hunting (KQL) | No | Yes |
| Automated investigation & remediation (AIR) | No | Yes |
| Threat analytics | No | Yes |
| Microsoft Threat Experts / Defender Experts | No | Yes |
| Defender Vulnerability Management (basic) | No | Yes |
| Defender Vulnerability Management (add-on) | No | Add-on license |
| Live response | No | Yes |
| Device timeline | No | Yes |

## Onboarding Methods

### Windows Onboarding

**Method 1: Microsoft Intune (recommended for cloud-managed)**
1. Navigate to: Endpoint security > Endpoint detection and response
2. Create onboarding policy
3. Deploy to device groups
4. Sensor data appears in MDE portal within 24-48 hours

**Method 2: Group Policy (on-premises AD)**

Download the Group Policy onboarding package from the Defender portal (Settings > Endpoints > Onboarding) and deploy it as the Defender for Endpoint Group Policy documentation describes.

**Method 3: Microsoft Configuration Manager**
```
# In the Configuration Manager console:
# Assets and Compliance > Endpoint Protection > Microsoft Defender ATP Policies
# Import the onboarding package from MDE portal
# Deploy to collection
```

**Method 4: Local Script (testing/small deployments)**
```powershell
# Run as administrator
.\WindowsDefenderATPOnboardingScript.cmd

# Verify onboarding
Get-Service -Name "Sense" | Select Status
# Status should be: Running

# Check onboarding status
Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows Advanced Threat Protection\Status" | Select OnboardingState
# OnboardingState = 1 means onboarded
```

### macOS Onboarding

```bash
# Via Intune (preferred) or manual:
# 1. Download onboarding package for macOS from MDE portal
# 2. Deploy com.microsoft.wdav.plist configuration profile
# 3. Install wdav.pkg

sudo installer -pkg wdav.pkg -target /
# Grant Full Disk Access via MDM profile for:
# - com.microsoft.wdav
# - com.microsoft.wdav.epsext

# Verify
mdatp health
mdatp health --field real_time_protection_enabled
```

### Linux Onboarding

```bash
# Add Microsoft repository and install
curl -o microsoft.list https://packages.microsoft.com/config/rhel/8/prod.repo
sudo cp ./microsoft.list /etc/yum.repos.d/microsoft-prod.repo
sudo yum install -y mdatp

# Onboard: run the Linux onboarding script downloaded from the Defender portal,
# following the Defender for Endpoint on Linux installation docs

# Verify
mdatp health
systemctl status mdatp
```

The installer script, Ansible, Chef, Puppet and Saltstack are also supported. Linux servers onboarded through Defender for Cloud start with Defender Antivirus in passive mode.

### Server Onboarding

**Licensing (all servers):** Defender for Servers Plan 1 or 2 (Defender for Cloud), standalone Defender for Endpoint for servers, or Defender for Business servers (SMB). A user plan such as E5 does not cover servers.

**Windows Server 2019 and later:**
- Defender Antivirus and the EDR sensor are built in; onboard with the package via local script, Configuration Manager, Group Policy or VDI scripts

**Windows Server 2012 R2 / 2016 (unified solution):**
- Download the latest unified solution package from the Defender portal, install it, then run the onboarding script
- Prerequisites: servicing stack update from September 2021 or later, cumulative update from September 2018 or later, KB5005292, current Defender platform; on 2016, Defender Antivirus installed and updated first
- Migrate any machine still using the Microsoft Monitoring Agent method

```powershell
# After installing the unified solution and onboarding
sc.exe query Windefend
sc.exe query sense
```

**Windows 7 SP1 / Windows Server 2008 R2 SP1:**
- Use the dedicated Defender solution released in May 2026. The Microsoft Monitoring Agent (Log Analytics agent) was retired on August 31, 2024
- Still plan the OS upgrade

## Attack Surface Reduction (ASR) Rules

ASR rules are a set of configurable controls targeting common exploitation techniques. Available in Plan 1 and Plan 2.

### ASR Rule Reference

| Rule Name | GUID | Target Technique |
|---|---|---|
| Block executable content from email client and webmail | BE9BA2D9-53EA-4CDC-84E5-9B1EEEE46550 | T1566 Phishing |
| Block all Office applications from creating child processes | D4F940AB-401B-4EFC-AADC-AD5F3C50688A | T1566.001 Spearphishing Attachment |
| Block Office applications from creating executable content | 3B576869-A4EC-4529-8536-B80A7769E899 | T1566.001 |
| Block Office applications from injecting code into processes | 75668C1F-73B5-4CF0-BB93-3ECF5CB7CC84 | T1055 Process Injection |
| Block JavaScript or VBScript from launching downloaded executable content | D3E037E1-3EB8-44C8-A917-57927947596D | T1059.005/007 |
| Block execution of potentially obfuscated scripts | 5BEB7EFE-FD9A-4556-801D-275E5FFC04CC | T1027 Obfuscation |
| Block Win32 API calls from Office macros | 92E97FA1-2EDF-4476-BDD6-9DD0B4DDDC7B | T1559.001 |
| Block credential stealing from Windows local security authority subsystem | 9E6C4E1F-7D60-472F-BA1A-A39EF669E4B2 | T1003.001 LSASS dump |
| Block process creations originating from PSExec and WMI commands | D1E49AAC-8F56-4280-B9BA-993A6D77406C | T1047 WMI |
| Block untrusted and unsigned processes that run from USB | B2B3F03D-6A65-4F7B-A9C7-1C7EF74A9BA4 | USB execution |
| Block persistence through WMI event subscription | E6DB77E5-3DF2-4CF1-B95A-636979351E5B | T1546.003 WMI persistence |
| Block Adobe Reader from creating child processes | 7674BA52-37EB-4A4F-A9A1-F0F9A1619A2C | Adobe exploitation |
| Block abuse of exploited vulnerable signed drivers | 56A863A9-875E-4185-98A7-B882C64B5CE5 | T1068 |
| Use advanced protection against ransomware | C1DB55AB-C21A-4637-BB3F-A12568109D35 | T1486 ransomware |
| Block Office communication application from creating child processes | 26190899-1602-49E8-8B27-EB1D0A1CE869 | T1566 Outlook exploitation |
| Block executable files from running unless they meet a prevalence, age, or trusted list criteria | 01443614-CD74-433A-B99E-2ECDC07BFC25 | Low prevalence executables |
| Block rebooting machine in Safe Mode | 33DDEDF1-C6E0-47CB-833E-DE6133960387 | Defense evasion |
| Block use of copied or impersonated system tools | C0033C00-D16D-4114-A5A0-DC9B3A7D2CEB | Masquerading |
| Block Webshell creation for Servers | A8F5898E-1DC8-49A9-9878-85004B8A61E6 | Web shells (leave Not Configured in Group Policy and local settings) |

**Standard protection rules:** vulnerable signed drivers, LSASS credential stealing, WMI event subscription persistence. Warn mode is not supported for the LSASS and Office process injection rules.

### ASR Rule Deployment Modes

Each rule can be in one of three modes:
- **Disabled (0)** — Rule inactive
- **Block (1)** — Enforced; blocked events logged
- **Audit (2)** — Events logged but not blocked; use for testing

### ASR Deployment Strategy

**Phase 1: Audit all rules (2-4 weeks)**
```powershell
# Set all rules to Audit mode via PowerShell
# OR via Intune: Endpoint security > Attack surface reduction > Create policy
$RuleGuids = @(
    "BE9BA2D9-53EA-4CDC-84E5-9B1EEEE46550",
    "D4F940AB-401B-4EFC-AADC-AD5F3C50688A",
    # ... all rule GUIDs
)
# Add-MpPreference appends; Set-MpPreference would replace the whole rule list
$RuleGuids | ForEach-Object {
    Add-MpPreference -AttackSurfaceReductionRules_Ids $_ -AttackSurfaceReductionRules_Actions AuditMode
}
```

**Phase 2: Review audit logs (use KQL)**
```kql
// Find ASR audit events
DeviceEvents
| where ActionType startswith "Asr" and ActionType endswith "Audited"
| summarize count() by ActionType, FileName, ProcessCommandLine, DeviceName
| order by count_ desc
```

**Phase 3: Create exclusions for legitimate software before enforcement**
```powershell
# Add exclusion for specific process
Add-MpPreference -AttackSurfaceReductionOnlyExclusions "C:\Program Files\LegitApp\LegitApp.exe"
```

**Phase 4: Move high-confidence rules to Block mode (start with most impactful)**
Priority order for enabling in block mode:
1. Block credential stealing from LSASS (high value, usually low FP)
2. Block executable content from email (high value in email clients)
3. Block Office from creating child processes (high value, may need exclusions)
4. Block obfuscated scripts (medium FP risk, need PS script exclusions)
5. Block process creations from PSExec and WMI (IT tooling may need exclusions)

## KQL Advanced Hunting

Advanced Hunting is the KQL-based threat hunting interface in the Microsoft Defender portal (Plan 2 required). Queries run against 30 days of telemetry.

### Key Tables

| Table | Description |
|---|---|
| `DeviceProcessEvents` | Process creation events |
| `DeviceNetworkEvents` | Network connections |
| `DeviceFileEvents` | File create/modify/delete |
| `DeviceRegistryEvents` | Registry changes |
| `DeviceLogonEvents` | Authentication events |
| `DeviceImageLoadEvents` | DLL/image loads |
| `DeviceEvents` | Misc events (ASR, firewall, etc.) |
| `AlertInfo` | Alert metadata |
| `AlertEvidence` | Evidence attached to alerts |
| `IdentityLogonEvents` | Microsoft Entra ID / on-prem logon events |
| `EmailEvents` | Email messages (requires Defender for Office) |

### Essential KQL Hunting Queries

**Suspicious PowerShell execution:**
```kql
DeviceProcessEvents
| where Timestamp > ago(7d)
| where FileName =~ "powershell.exe"
| where ProcessCommandLine has_any ("-enc", "-encodedcommand", "-nop", "bypass", "hidden")
| project Timestamp, DeviceName, AccountName, ProcessCommandLine, InitiatingProcessFileName
| order by Timestamp desc
```

**Office application spawning suspicious child processes:**
```kql
DeviceProcessEvents
| where Timestamp > ago(24h)
| where InitiatingProcessFileName in~ ("winword.exe", "excel.exe", "outlook.exe", "powerpnt.exe")
| where FileName in~ ("cmd.exe", "powershell.exe", "wscript.exe", "cscript.exe", "mshta.exe",
                       "regsvr32.exe", "rundll32.exe", "certutil.exe", "bitsadmin.exe")
| project Timestamp, DeviceName, AccountName, FileName, ProcessCommandLine, InitiatingProcessFileName, InitiatingProcessCommandLine
| order by Timestamp desc
```

**LSASS credential dumping:**
```kql
DeviceProcessEvents
| where Timestamp > ago(24h)
| where FileName =~ "lsass.exe" or ProcessCommandLine has "lsass"
| where InitiatingProcessFileName !in~ ("services.exe", "wininit.exe", "svchost.exe")
| union (
    DeviceEvents
    | where ActionType == "LsassProcessAccess"
    | where InitiatingProcessFileName !in~ ("MsMpEng.exe", "csrss.exe", "werfault.exe", "taskmgr.exe")
)
| project Timestamp, DeviceName, AccountName, InitiatingProcessFileName, InitiatingProcessCommandLine
| order by Timestamp desc
```

**Lateral movement via SMB/Admin shares:**
```kql
DeviceNetworkEvents
| where Timestamp > ago(24h)
| where RemotePort in (445, 139)
| where ActionType == "ConnectionSuccess"
| summarize TargetCount = dcount(RemoteIP), Targets = make_set(RemoteIP, 20) by DeviceName, InitiatingProcessFileName, AccountName
| where TargetCount > 3
| order by TargetCount desc
```

**Ransomware behavioral indicators:**
```kql
// Mass file extension changes (encryption)
DeviceFileEvents
| where Timestamp > ago(1h)
| where ActionType == "FileRenamed"
| where PreviousFileName !endswith NewFileName
| summarize FileCount = count(), SampleOldExtensions = make_set(tolower(extract(@"\.(\w+)$", 1, PreviousFileName)), 5)
  by DeviceName, InitiatingProcessFileName, InitiatingProcessCommandLine, bin(Timestamp, 5m)
| where FileCount > 50
| order by FileCount desc

// Volume Shadow Copy deletion
DeviceProcessEvents
| where Timestamp > ago(24h)
| where (FileName =~ "vssadmin.exe" and ProcessCommandLine has "delete")
   or (FileName =~ "wmic.exe" and ProcessCommandLine has "shadowcopy" and ProcessCommandLine has "delete")
   or (FileName =~ "bcdedit.exe" and ProcessCommandLine has "recoveryenabled")
| project Timestamp, DeviceName, AccountName, ProcessCommandLine
```

**Persistence mechanisms:**
```kql
// Registry Run key modifications
DeviceRegistryEvents
| where Timestamp > ago(24h)
| where RegistryKey has_any (
    @"Software\Microsoft\Windows\CurrentVersion\Run",
    @"Software\Microsoft\Windows\CurrentVersion\RunOnce"
)
| where ActionType in ("RegistryValueSet", "RegistryKeyCreated")
| project Timestamp, DeviceName, AccountName, RegistryKey, RegistryValueName, RegistryValueData, InitiatingProcessFileName
| order by Timestamp desc

// Scheduled task creation
DeviceProcessEvents
| where Timestamp > ago(24h)
| where FileName =~ "schtasks.exe" and ProcessCommandLine has "/create"
| project Timestamp, DeviceName, AccountName, ProcessCommandLine
| order by Timestamp desc
```

### Custom Detection Rules

Custom detection rules run KQL queries on a schedule and generate alerts:

```kql
// Example: Custom detection for certutil download
// Navigate to: Hunting > Custom detections > Create detection rule
// Query:
DeviceProcessEvents
| where Timestamp > ago(1d)
| where FileName =~ "certutil.exe"
| where ProcessCommandLine has_any ("-urlcache", "-split", "http", "https")
| project Timestamp, DeviceName, AccountName, ProcessCommandLine, ReportId, DeviceId
```

**Custom detection rule configuration:**
- **Run frequency**: Every hour (minimum) to every 24 hours
- **Actions**: Alert, isolate device, quarantine file, run antivirus scan
- **MITRE ATT&CK mapping**: Map to relevant technique for alert enrichment
- **Alert severity**: Informational, Low, Medium, High

## Automated Investigation and Remediation (AIR)

AIR automatically investigates alerts and takes remediation actions without analyst involvement. Plan 2 required.

### AIR Configuration

Navigate to: Settings > Endpoints > Advanced features > Automated Investigation
- **Enable** — Turn on AIR
- **Automation level** — Configure per device group:
  - `No automated response` — Investigate only, no actions
  - `Semi - require approval for core folders` — Auto-remediate low-risk, flag core folder changes
  - `Semi - require approval for non-temp folders` — Auto-remediate temp location detections
  - `Full - remediate threats automatically` — Full automated remediation (recommended for mature orgs)

### AIR Review Workflow

1. Navigate to: Incidents & alerts > Action center
2. Review **Pending** actions requiring approval
3. Review **History** of completed automated actions
4. For each pending action:
   - Review investigation graph (shows entities, relationships, evidence)
   - Approve or reject specific remediation actions
   - Add comment for audit trail

### AIR Remediation Actions

AIR can perform the following automatically (based on automation level):
- File quarantine (move to quarantine vault)
- Process kill
- Service disable
- Registry value delete/restore
- Scheduled task removal
- Network isolation (if configured)
- Antivirus scan initiation

## Device Groups and RBAC

### Device Group Strategy

Device groups control policy application, automation level, and RBAC access:

```
Recommended device group structure:
├── Critical Infrastructure (DCs, PKI, etc.)
│   ├── Automation: Semi - require approval
│   └── MDE policy: Maximum protection
├── Servers - Application
│   ├── Automation: Semi - require approval for core folders
│   └── MDE policy: Server-tuned
├── Workstations - Standard
│   ├── Automation: Full
│   └── MDE policy: Full enforcement
├── Workstations - Privileged Access (admin workstations)
│   ├── Automation: Semi - require approval
│   └── MDE policy: Maximum + ASR all rules enforced
└── Test Group
    ├── Automation: Full
    └── MDE policy: Pilot new settings
```

### RBAC Configuration

Navigate to: Settings > Endpoints > Roles

**Recommended roles:**
| Role | Permissions | Assigned To |
|---|---|---|
| SOC Tier 1 | Alerts read, investigation read | L1 analysts |
| SOC Tier 2 | + Live response read, action review | L2 analysts |
| SOC Tier 3 | + Live response write, isolation, full response | L3 / IR |
| SOC Manager | + Role management, settings read | SOC leads |
| Vulnerability Management | Vulnerability read, remediation manage | VM team |

## Vulnerability Management

Microsoft Defender Vulnerability Management (MDVM) is available with Plan 2 (basic) or as an add-on for extended capabilities.

### Key DVM Features

- **Security score** — Overall posture score (0-100)
- **Weaknesses** — CVE list with affected devices, CVSS score, exploit availability
- **Software inventory** — All software detected across managed endpoints
- **Recommendations** — Prioritized remediation tasks based on risk
- **Remediation** — Ticket-based tracking of remediation work
- **Exception management** — Document accepted risk for non-remediable items

### Vulnerability Hunting with KQL

```kql
// Devices with critical CVEs where exploit is publicly available
DeviceTvmSoftwareVulnerabilities
| where VulnerabilitySeverityLevel == "Critical"
| join kind=inner (
    DeviceTvmSoftwareVulnerabilitiesKB
    | where IsExploitAvailable == "1"
) on CveId
| summarize VulnCount = count(), DeviceCount = dcount(DeviceId), Devices = make_set(DeviceName, 20) by CveId, VulnerabilitySeverityLevel
| order by VulnCount desc

// Devices missing critical OS patches
DeviceTvmSoftwareVulnerabilities
| where SoftwareName == "windows_10" or SoftwareName == "windows_11"
| where VulnerabilitySeverityLevel in ("Critical", "High")
| summarize CriticalVulns = count() by DeviceName
| order by CriticalVulns desc
| top 50 by CriticalVulns
```

## Official Vendor Sources
Cite and fetch only these domains for Microsoft Defender for Endpoint; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `aka.ms`, `microsoft.com/security/blog`, `packages.microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/defender-endpoint/data-storage-privacy , https://learn.microsoft.com/en-us/defender-endpoint/configure-environment , https://learn.microsoft.com/defender-vulnerability-management/tvm-certificate-inventory , https://learn.microsoft.com/en-us/defender-endpoint/whats-new-in-microsoft-defender-endpoint , https://learn.microsoft.com/en-us/defender-endpoint/onboard-server , https://learn.microsoft.com/en-us/defender-endpoint/attack-surface-reduction-rules-reference , https://learn.microsoft.com/en-us/entra/identity/users/licensing-service-plan-reference , https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, Microsoft does not document PQC for the MDE sensor-to-cloud channel. On Windows the sensor's TLS is inherited from SChannel, where the hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`; TLS 1.3 only) are OFF by default and need Windows 11 26100.8514+ or Windows Server 2025 build 29550+ (https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later, fetched 2026-12-05). Whether the Microsoft cloud endpoints accept them for MDE traffic is [UNVERIFIED].

- Always use Defender Vulnerability Management (DVM) **certificate inventory** to find RSA/ECDSA certificates, weak key sizes and long expiries on onboarded devices. It needs DVM Standalone or the DVM add-on for MDE Plan 2, and covers only the Windows local machine store (https://learn.microsoft.com/defender-vulnerability-management/tvm-certificate-inventory, fetched 2026-12-05). In advanced hunting, summarize `DeviceTvmCertificateInfo` by `SignatureAlgorithm` and `KeySize` (both string columns; https://learn.microsoft.com/en-us/defender-xdr/advanced-hunting-devicetvmcertificateinfo-table, fetched 2026-12-05).
- Always use DVM software inventory and vulnerable-components views (`DeviceTvmSoftwareInventory`) to find OpenSSL builds older than 3.5 and OpenSSH older than 10.0, which cannot negotiate ML-KEM by default (https://learn.microsoft.com/defender-vulnerability-management/tvm-vulnerable-components, located via search, not fetched).
- Never enable the SChannel hybrid groups fleet-wide through policy without a pilot ring. Larger ClientHello messages break some middleboxes and TLS-inspecting proxies, and that includes the MDE connectivity path.
- Microsoft's PQC authentication guidance (https://microsoft.com/en-us/security/blog/2026/10/08/post-quantum-authentication-why-organizations-should-start-testing-certificate-ecosystems-now, located via search, not fetched) and the `pki` skill cover ML-DSA certificate testing. Sensor and platform update signing remains classical (Authenticode RSA) unless Microsoft states otherwise.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these for deep knowledge in specific areas:

- `references/architecture.md` — MDE architecture, onboarding methods in depth, ASR rule internals, device groups, integration with Intune, Sentinel, and Defender XDR suite
- `references/encryption.md` — MDE data storage geography/retention, sensor transport and TLS-inspection exclusions, PQ status, DVM certificate inventory actions, sources.
- `references/best-practices.md` — KQL query library, ASR tuning guidance, AIR configuration, vulnerability management workflows, threat analytics usage

---
name: veeam
description: "Expert agent for Veeam Data Platform (VBR 12.3 and 13.x). Covers backup infrastructure architecture, hardened Linux repositories, immutable backups, SureBackup verification, Secure Restore, 4-eyes authorization, SOBR, and ransomware resilience configuration. WHEN: \"Veeam\", \"VBR\", \"Veeam Backup & Replication\", \"hardened Linux repository\", \"SureBackup\", \"Secure Restore\", \"SOBR\", \"Veeam ONE\", \"Veeam Recovery Orchestrator\", \"4-eyes authorization\"."
license: MIT
---

# Veeam Data Platform

This skill covers Veeam Data Platform, centred on Veeam Backup & Replication (VBR) 12.3 and 13.x: architecture, hardening and ransomware resilience.

## Versions and Lifecycle (as of December 2026)

| Line | Latest build | Lifecycle |
|---|---|---|
| 13.x (current) | 13.2 (13.2.0.193, 2026-12-01) | Released November 2025; end of fix and end of support November 2028 |
| 12.x | 12.3.2 P5 (12.3.2.5029, 2026-12-15) | End of fix was November 2025; end of support and security fixes February 2027 |

- Always plan 12.x estates onto 13.x before February 2027.
- Minimum builds for the vulnerability fixes Veeam has published: 13.1.2.57 or later on 13.x, 12.3.2.4934 (P4) or later on 12.x. Always install the newest build of the line, and check KB3103 (security fixes by build) before quoting a minimum.
- 13.x adds the Linux-based Veeam Software Appliance alongside Windows installation; Veeam documents a migration path from a Windows backup server to the appliance. The Veeam Infrastructure Appliance can serve as a hardened repository.

Build numbers: https://www.veeam.com/kb2680. Lifecycle: https://www.veeam.com/product-lifecycle.html. Security fixes: https://www.veeam.com/kb3103. Read `references/versions/13.md` or `references/versions/12.3.md` for line-specific notes.

## How to Approach Tasks

When you receive a request:

1. **Classify the request type:**
   - **Architecture / design** -- Load `references/architecture.md`
   - **Hardening / security** -- Load `references/best-practices.md`
   - **Troubleshooting** -- Apply component knowledge directly, check architecture reference
   - **Recovery** -- Apply recovery workflow with product-specific steps
   - **Configuration** -- Provide specific UI paths and PowerShell/REST API examples

2. **Identify the Veeam version and build** -- 12.3.x or 13.x, and Windows backup server or Linux appliance. Features and paths differ.

3. **Load context** -- Read relevant reference file for deep knowledge.

4. **Provide specific guidance** -- Veeam has granular configuration options; be specific about settings, not generic.

## Architecture Overview

Veeam Backup & Replication consists of several components. See `references/architecture.md` for full detail.

**Core components:**
- **Backup Server**: Central management, job orchestration, configuration database
- **Backup Proxy**: Data mover -- reads from source, processes (dedupe/compress), writes to repository
- **Backup Repository**: Storage target for backup files (.vbk full, .vib incremental, .vrb reverse incremental)
- **Scale-Out Backup Repository (SOBR)**: Performance tier + capacity tier + archive tier abstraction
- **Veeam ONE**: Monitoring, reporting, and alerting platform
- **Veeam Recovery Orchestrator (VRO)**: DR automation and orchestration

## Hardened Linux Repository

The Hardened Linux Repository is Veeam's primary mechanism for immutable on-premises backup storage.

### Setup Requirements

**OS requirements:**
- Use the Veeam Infrastructure Appliance, or a Linux distribution listed in the system requirements for your build; the list changes between releases
- Dedicated server -- no other workloads
- XFS filesystem recommended (supports `reflink` for fast cloning)
- No GUI; minimal OS installation

**SSH hardening (critical):**
- Veeam connects via SSH only during initial configuration (deploying the transport component)
- After setup: disable SSH or restrict to management IP only -- Veeam does NOT need SSH for backup jobs
- Add the server with single-use credentials so the backup server keeps no reusable login

### Immutability Configuration

In Veeam console, when adding the Linux repository:

```
Repository Settings > Advanced > Make recent backups immutable for [X] days
```

**How immutability works:** Veeam sets the immutable file attribute on backup files in the repository for the configured period. Anyone with root on the host can clear file attributes, so protect root, console and out-of-band (BMC) access. See the Hardened Repository guide for requirements and limitations: https://helpcenter.veeam.com/docs/vbr/userguide/hardened_repository.html

**Immutability period best practices:**
- Set immutability period = retention period (e.g., 30-day retention = 30-day immutability)
- Add buffer: set immutability period slightly longer than retention to handle in-progress jobs
- Minimum recommended: 30 days (covers typical ransomware dwell time)

## Object Storage Integration

Veeam supports S3-compatible, Azure Blob, and Google Cloud Storage as backup repositories (direct) or SOBR tiers. Archive tier support differs by provider; check the guide.

### Immutability on Object Storage

**AWS S3:**
- Enable S3 Object Lock on the bucket before adding to Veeam
- Choose Compliance mode (not Governance) for true ransomware protection
- Veeam automatically sets the Object Lock retention when writing backup files
- Veeam version must match supported configuration -- check Veeam KB for bucket policy requirements

**Azure Blob:**
- Enable immutable blob storage policy (time-based retention)
- Policy must be locked (cannot be shortened once locked)
- Veeam writes to the container; immutability is enforced by Azure at the storage layer

**Configuration path:** `Backup Infrastructure > Add Repository > Object Storage > [Provider] > Enable Object Lock/Immutability`

### Capacity Tier and Archive Tier

Scale-Out Backup Repository tiers:
- **Performance tier**: Fast local storage (SAN, DAS) -- recent backups for fast recovery
- **Capacity tier**: Object storage -- older backups, cost-efficient, can be immutable
- **Archive tier**: Cold object storage (Glacier, Azure Archive) -- long-term retention

Offload policies:
- Move: Copies to capacity tier, removes from performance tier after [X] days
- Copy: Copies to capacity tier, retains on performance tier (redundancy)

For ransomware resilience, use **Copy** mode to maintain local + cloud copies, both immutable.

## Four-Eyes Authorization

Four-eyes authorization requires a second administrator to approve certain destructive operations, so one compromised account cannot remove backups alone.

- Always enable it, with approvers who are separate people from the everyday backup operators.
- The set of protected operations and the console path depend on the version; take both from https://helpcenter.veeam.com/docs/vbr/userguide/four_eyes_authorization.html?ver=13 rather than assuming a given action is covered.

## Secure Restore and Backup Scanning

Secure Restore scans backup data before it is restored into production, using antivirus software and, in current versions, YARA rules.

- Enable it in the restore wizard for every restore after a suspected compromise.
- Use YARA rules for incident-specific indicators: in Secure Restore (https://helpcenter.veeam.com/docs/vbr/userguide/secure_restore_yara_run.html?ver=13) or in a Scan Backup session (https://helpcenter.veeam.com/docs/vbr/userguide/malware_detection_scan_backup_yara.html?ver=13).
- Keep scan engine definitions current and include scan time in RTO estimates.
- A clean scan is not proof of a clean system; signature and YARA scans find only what they describe.

Overview: https://helpcenter.veeam.com/docs/vbr/userguide/av_scan_about.html?ver=13

## SureBackup (Backup Verification)

SureBackup automatically recovers VMs from backup into an isolated virtual lab and runs verification tests. This is the "0 errors" component of 3-2-1-1-0.

### Architecture

**Virtual Lab**: An isolated network environment (internal-only virtual switch) where VMs are recovered for testing. The lab includes:
- Isolated virtual switches (VMs can communicate internally but not reach production)
- IP masquerading (same IP as production but isolated)
- Optional: DNS proxy for name resolution within the lab

**Application Group**: VMs that SureBackup depends on (domain controllers, DNS servers) -- started first in dependency order.

**SureBackup Job**: Defines which backup jobs to verify, verification tests, and scheduling.

### Verification Tests

| Test | Description | Default Timeout |
|---|---|---|
| Heartbeat test | VM starts and VMware Tools reports running | 300 seconds |
| Ping test | VM responds to ICMP ping | 300 seconds |
| Application test | Veeam connects to application port and validates response | Varies by app |
| Custom script test | User-defined PowerShell/script that returns 0 for pass | Configurable |

**Application-specific tests (built-in):**
- Active Directory (LDAP query to DC)
- Exchange (MAPI/SMTP connectivity)
- SQL Server (TCP 1433 connectivity + query)
- SharePoint (HTTP response check)
- Oracle (TNS listener check)
- Web (HTTP/HTTPS response code check)

### SureBackup Configuration

`Jobs > SureBackup > Create Job`

Key settings:
- **Virtual Lab**: Select or create isolated lab
- **Application Group**: Add dependency VMs (DCs, DNS) that start before the test VMs
- **Linked Jobs**: The backup jobs to verify
- **Verification settings**: Which tests, timeout, behavior on failure (continue or abort)
- **Schedule**: Weekly minimum recommended; daily for Tier 0 systems

## Veeam ONE Monitoring

Veeam ONE provides monitoring, alerting, and reporting for Veeam infrastructure.

### Key Backup Security Alarms

| Alarm | Trigger | Ransomware Relevance |
|---|---|---|
| Backup job failure | Job did not complete successfully | Early warning: attackers may disable jobs |
| No recent backups | VM not backed up in > [threshold] days | Backup suppression by attacker |
| Malware detected by Secure Restore | AV found threat in backup | Direct detection |
| Repository capacity warning | Repository > 80% full | Could indicate ransomware-induced data explosion |
| Unusual network activity | High outbound from backup server | Data exfiltration indicator |

### Reports for Audit/Compliance

- **Backup infrastructure configuration report**: Documents all repositories, jobs, and immutability settings
- **Recovery verification report**: SureBackup results over time
- **Data protection assessment report**: Coverage gaps (VMs with no backup job)
- **Backup job history**: Audit trail of job executions and outcomes

## PowerShell / REST API

Automation uses the `Veeam.Backup.PowerShell` module and the VBR REST API. On the Linux appliance, PowerShell runs on Linux (https://helpcenter.veeam.com/docs/vbr/powershell/running_ps_sessions_linux.html).

### PowerShell

```powershell
Import-Module Veeam.Backup.PowerShell
Connect-VBRServer -Server "vbr-server.corp.local"

Get-VBRJob
Get-VBRBackupRepository

# Restore points and their immutability
foreach ($backup in Get-VBRBackup) {
    Get-VBRRestorePoint -Backup $backup |
        Select-Object Name, CreationTime, IsImmutable
}
```

Check cmdlet parameters and object properties against the PowerShell reference for the installed build.

### REST API

Served by the backup server, by default on port 9419 under `/api/v1`. Each VBR release has its own API revision; use the reference matching the build (13.0: https://helpcenter.veeam.com/references/vbr/13/rest/1.3-rev3/tag/SectionHowTo/index.html).

## Common Configurations and Gotchas

### Gotcha: Backup Server Credentials

The Veeam Backup Server stores credentials for all managed infrastructure (ESXi hosts, backup repositories, cloud providers). If an attacker compromises the Veeam Backup Server, they have access to all stored credentials.

**Mitigations:**
- Restrict RDP/console access to VBR server (jump host, MFA)
- Enable 4-eyes authorization (requires two accounts to delete backups)
- Use a hardened repository added with single-use credentials (stolen VBR credentials do not give a login to it)
- Back up the VBR configuration database itself (VeeamConfigBackup)

### Gotcha: SOBR Capacity Tier Offload Timing

When using SOBR with Copy mode to object storage, there is a window between backup creation and offload to the capacity tier. If ransomware strikes during this window, the only copy is the performance tier.

**Mitigation:** Set capacity tier offload to trigger immediately (or within hours), not on a delayed schedule.

### Gotcha: Immutability vs. Retention

Immutability period and retention period are separate settings. If immutability period < retention period, backups can be deleted before the retention window expires.

**Rule:** Immutability period ≥ retention period.

## Official Vendor Sources
Cite and fetch only these domains for Veeam; anything else needs owner vetting.
- Vendor: Veeam Software
- Domains: `helpcenter.veeam.com`, `veeam.com`
- Key pages: https://helpcenter.veeam.com/docs/backup/vsphere/encryption_hiw.html, https://helpcenter.veeam.com/docs/vbr/userguide/cipher_suites_protocols.html?ver=13, https://helpcenter.veeam.com/docs/vbr/wn/security.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, Veeam Backup & Replication 13.1 adds "hybrid FIPS + PQC processing": post-quantum algorithms aligned with FIPS 203/204/205 for handshake and key exchange, AES for data encryption; PQC is enabled on existing deployments after upgrade with no data migration, and is automatically disabled when strict FIPS compliance mode is on. Veeam does not name the individual algorithms or groups.

- Always treat capacity/archive-tier and long-retention repositories as the first harvest-now-decrypt-later target; they outlive the 2030 RSA/ECC deprecation date.
- Always keep AES-256 backup encryption with an external KMS (KMIP); the quantum exposure is the TLS to the KMS and object storage, not AES.
- Never turn on strict FIPS compliance mode on v13.1 without accepting that it switches PQC off; decide which posture wins before upgrading.
- Always verify PQC with a packet capture or `openssl s_client -groups X25519MLKEM768`; Windows gateways inherit SChannel, whose hybrid groups are off by default.
- Never leave SSH open on hardened repositories; if it must stay, use OpenSSH 10.0+ with `mlkem768x25519-sha256`.

Read `references/pqc-security.md` for the exposure inventory, inherited TLS paths, verification commands and interim hardening. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/versions/13.md` -- 13.x builds, security minimums and differences from 12.3.
- `references/versions/12.3.md` -- 12.3 builds, end-of-support date and upgrade guidance.
- `references/pqc-security.md` -- Veeam PQC: exposure inventory (data movers, object storage, KMIP), v13.1 PQC status, inherited TLS paths, verification, interim hardening.
- `references/architecture.md` -- Veeam component internals: backup server, proxy, repository types, SOBR, WAN accelerator, Enterprise Manager, object storage integration, and data flow during backup and restore operations.
- `references/best-practices.md` -- Veeam security hardening: immutable backup setup, 4-eyes authorization, encryption, Secure Restore configuration, SureBackup scheduling, capacity tier policies, and ransomware resilience architecture.
- `references/encryption.md` -- Storage and transport encryption baseline (at-rest keys, TLS defaults), PQ status summary, actions, vendor sources.

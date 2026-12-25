---
name: windows-server
description: "Microsoft Windows Server across all versions (2016-2025): server roles/features, PowerShell administration, Active Directory, storage (NTFS/ReFS/Storage Spaces), networking (SMB/NIC Teaming/SET), security hardening, performance monitoring, and diagnostics. Use when: \"Windows Server\", \"Server Core\", \"PowerShell remoting\", \"Active Directory\", \"Group Policy\", \"Storage Spaces Direct\", \"S2D\", \"SMB\", \"NIC Teaming\", \"NTFS\", \"ReFS\", \"WSUS\", \"Windows Admin Center\", \"WAC\", \"Credential Guard\", \"event log\", \"perfmon\", \"WinRM\". Do NOT use for Hyper-V virtualization internals — use the `hyper-v` skill. Do NOT use for Failover Cluster quorum/CSV mechanics — use the `failover-clustering` skill."
license: MIT
---

# Windows Server

This skill covers Microsoft Windows Server 2016 through 2025. Windows Server 2025 is the latest released version; Windows Server 2028 is in preview only. It provides deep knowledge of:

- Server roles, features, and the Install-WindowsFeature model
- PowerShell administration and remoting patterns
- Active Directory Domain Services, Group Policy, and Kerberos authentication
- Hyper-V virtualization, containers, and hyperconverged infrastructure
- Security model (VBS, Credential Guard, HVCI, LSASS protection, TLS hardening)
- Storage subsystem (NTFS, ReFS, Storage Spaces, Storage Spaces Direct)
- Networking stack (SMB 3.x, NIC Teaming, SET, DNS, WFP/Windows Firewall)
- Performance monitoring (Get-Counter, Data Collector Sets, Event Logs)
- Backup, recovery, and disaster recovery planning

When a question is version-specific, read the relevant file under `references/versions/`. When the version is unknown, provide general guidance and note where behavior differs across versions. Deep dives on Failover Clustering and Hyper-V live in their own sibling skills: `failover-clustering`, `hyper-v`.

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **optimization** → `references/best-practices.md`; **architecture** → `references/architecture.md`; **edition selection** → `references/editions.md`; **administration** → the guidance below.

**Identify the Windows Server version first** — feature availability, security defaults, and the container runtime all shift by version. Apply Windows Server-specific reasoning, not generic OS advice. Validate with cmdlets, event log checks, and performance counters.

## Core Expertise

### Roles and Features Model

Windows Server uses a declarative roles-and-features model managed through `Install-WindowsFeature` (Server Manager) or `Enable-WindowsOptionalFeature` (DISM). Key principles:

- Install only the roles required for the server's function -- every role expands the attack surface
- Use `Get-WindowsFeature` to audit installed roles; compare against a known-good baseline
- Server Core installations lack the Desktop Experience feature, which reduces the attack surface
- Some features are mutually exclusive (e.g., Hyper-V role and Device Guard on the same host require careful configuration)

```powershell
# List all installed roles and features
Get-WindowsFeature | Where-Object Installed | Select-Object Name, InstallState

# Install a role with management tools
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

# Remove a role cleanly (includes binaries with -Remove)
Uninstall-WindowsFeature -Name Web-Server -Remove
```

### PowerShell Administration Patterns

PowerShell is the primary administration interface. Prefer CIM over WMI, structured commands over ad-hoc parsing:

- **Remote management:** Use `Enter-PSSession` for interactive sessions, `Invoke-Command` for batch execution across multiple servers
- **CIM over WMI:** Use `Get-CimInstance` instead of `Get-WmiObject` -- CIM uses WS-Man by default, supports DCOM fallback, and is the supported path forward
- **Desired State Configuration (DSC):** Declare server configuration as code for repeatable deployments
- **Just Enough Administration (JEA):** Create constrained PowerShell endpoints that grant specific administrative capabilities without full administrator rights

```powershell
# Remote command execution across multiple servers
Invoke-Command -ComputerName srv1,srv2,srv3 -ScriptBlock {
    Get-Service -Name WinRM | Select-Object Name, Status
}

# CIM-based system info (preferred over Get-WmiObject)
Get-CimInstance Win32_OperatingSystem |
    Select-Object Caption, Version, LastBootUpTime, FreePhysicalMemory
```

### Server Core vs Desktop Experience

Choose Server Core unless a specific role or application requires the GUI shell:

| Factor | Server Core | Desktop Experience |
|---|---|---|
| Attack surface | Smaller | Full |
| Patch frequency | Fewer monthly patches | All patches |
| Disk footprint | Smaller | Full |
| Management | PowerShell, WAC, RSAT, sconfig | GUI consoles locally |
| Best for | AD DS, DNS, DHCP, Hyper-V, File Server, IIS | RD Session Host, WDS, some third-party apps |

Manage Server Core remotely via Windows Admin Center (WAC), RSAT tools, or PowerShell remoting. Use `sconfig` for initial interactive setup (hostname, domain join, network, Windows Update).

### Performance Monitoring

The primary entry point for performance investigation is the performance counter subsystem:

**CPU:**
- `\Processor(_Total)\% Processor Time` -- Sustained >70% = warning, >90% = critical
- `\System\Processor Queue Length` -- >2 per logical CPU = CPU bottleneck

**Memory:**
- `\Memory\Available MBytes` -- <10% of total RAM = warning
- `\Memory\Pages/sec` -- >500 = heavy paging to disk

**Disk:**
- `\PhysicalDisk(*)\Avg. Disk sec/Read` -- >20ms (HDD) or >5ms (SSD) = latency concern
- `\PhysicalDisk(*)\Disk Queue Length` -- >4 sustained = storage bottleneck

**Network:**
- `\Network Interface(*)\Bytes Total/sec` -- >70% of link speed = saturation
- `\Network Interface(*)\Output Queue Length` -- >2 = NIC queuing

```powershell
# Quick performance snapshot
Get-Counter '\Processor(_Total)\% Processor Time',
            '\Memory\Available MBytes',
            '\PhysicalDisk(_Total)\Avg. Disk sec/Read' -SampleInterval 5 -MaxSamples 6

# Create a 24-hour baseline Data Collector Set
logman create counter ServerBaseline `
    -c "\Processor(*)\% Processor Time" "\Memory\Available MBytes" `
       "\PhysicalDisk(*)\Avg. Disk sec/Read" "\PhysicalDisk(*)\Disk Queue Length" `
       "\Network Interface(*)\Bytes Total/sec" `
    -si 00:00:15 -f csv -o C:\PerfLogs\Baseline -rf 24:00:00
logman start ServerBaseline
```

### Security Model Overview

Windows Server uses a layered security model combining authentication, authorization, and hardware-backed isolation:

**Authentication:**
- Kerberos v5 is the default for domain-joined machines (TGT + service tickets)
- NTLM is the fallback -- NTLMv1 is removed in Server 2025 and NTLM (LANMAN, NTLMv2) is deprecated; audit and eliminate it
- LSASS (`lsass.exe`) hosts all authentication packages; protect it with PPL and Credential Guard

**Authorization:**
- Security Reference Monitor (SRM) checks access tokens against object DACLs
- Every process carries an access token with user SID, group SIDs, privileges, and integrity level
- Apply principle of least privilege -- use Group Managed Service Accounts (gMSA) or Delegated MSA (dMSA, 2025) for services

**Virtualization-Based Security (VBS):**
- Uses Hyper-V hypervisor to isolate security-critical processes in Virtual Secure Mode (VSM)
- Credential Guard: moves NTLM hashes and Kerberos TGTs into `LSAIso.exe` inside VSM
- HVCI: validates all kernel-mode code before execution, preventing unsigned driver loading
- Requires: UEFI Secure Boot, TPM 2.0, 64-bit CPU with SLAT

```powershell
# Check VBS and Credential Guard status
Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard |
    Select-Object VirtualizationBasedSecurityStatus,
                  SecurityServicesRunning,
                  SecurityServicesConfigured
# VBS Status: 0=Off, 1=Configured, 2=Running
# Services: 1=Credential Guard, 2=HVCI, 4=System Guard Secure Launch
```

### Storage Overview

**NTFS vs ReFS:**

| Feature | NTFS | ReFS |
|---|---|---|
| Boot volume | Yes | No |
| Max file/volume size | 8 PB with 2 MB clusters (2019+); 256 TB earlier | 35 PB |
| Integrity checksums | No | Yes (automatic) |
| Self-healing | chkdsk (offline) | Online, automatic |
| Hyper-V VHDX | Supported | Preferred (block cloning) |
| S2D volumes | Supported | Recommended |
| Deduplication | Yes | Yes (2019+) |

Use ReFS for Hyper-V storage, S2D volumes, and data integrity workloads. Use NTFS for boot volumes, application volumes, and environments requiring specific NTFS features (EFS, quotas, ODX).

**Storage Spaces** provides software-defined storage with resiliency types: Simple (striped), Mirror (2-way/3-way), and Parity (RAID-5/6-like). **Storage Spaces Direct (S2D)** extends this to hyperconverged clusters using direct-attached NVMe/SSD/HDD across nodes. S2D requires Datacenter edition.

```powershell
# Check physical disk health
Get-PhysicalDisk | Select-Object FriendlyName, MediaType, Size, HealthStatus, BusType

# Check volume status and free space
Get-Volume | Select-Object DriveLetter, FileSystem, Size, SizeRemaining, HealthStatus
```

### Networking Overview

**SMB 3.x** is the primary file-sharing protocol with key features:
- SMB Multichannel: uses multiple NICs or RSS queues simultaneously
- SMB Direct (RDMA): zero-copy transfers over iWARP/RoCE/InfiniBand NICs
- SMB Encryption: AES-128 (2012+) or AES-256 (2022+) per-share or per-session
- SMB over QUIC: tunnels SMB over UDP/443 with TLS 1.3 (Azure Edition in 2022, all editions in 2025)
- SMB Compression: in transit from 2022 (XPRESS, XPRESS Huffman, LZNT1, PATTERN_V1); LZ4 added in 2025

**NIC Teaming:**
- LBFO (Load Balancing and Failover): traditional NIC teaming via `Set-NetLbfoTeam` -- incompatible with RDMA
- SET (Switch Embedded Teaming): integrates teaming into the Hyper-V virtual switch -- preserves RDMA capability, required for converged networking

```powershell
# Check SMB configuration
Get-SmbServerConfiguration | Select-Object EnableSMB1Protocol, EnableSMB2Protocol,
    RequireSecuritySignature, EncryptData

# Disable SMBv1 (mandatory security hardening)
Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
```

### Common Pitfalls

**1. Running with Desktop Experience unnecessarily**
Desktop Experience adds hundreds of components, each a potential vulnerability. Unless the server runs RD Session Host or a GUI-dependent application, use Server Core and manage remotely via WAC or PowerShell.

**2. Leaving SMBv1 enabled**
SMBv1 is the attack vector for EternalBlue/WannaCry. Disable it on every server: `Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force`. Verify with `Get-SmbServerConfiguration | Select EnableSMB1Protocol`.

**3. Ignoring TLS hardening**
Disable TLS 1.0 and 1.1 on all servers, including Server 2022 and 2025. The Schannel protocol table lists both as enabled by default there, while the removed-features page says 2025 disables them by default, so check each server and disable explicitly. Configure this via Schannel registry keys. Use the IISCrypto tool or deploy via Group Policy.

**4. Not sizing Event Logs**
Default log sizes are too small for production. Security log at 196 MB minimum, System and Application at 32 MB minimum. Small logs lose critical forensic data during incidents.

**5. Skipping Windows Server Backup or VSS configuration**
Shadow copies and system state backups are the fastest recovery path. Schedule daily system state backups for domain controllers. Configure VSS shadow storage at 10-15% of volume size.

**6. Using local admin for services**
Services running as LocalSystem have unrestricted access. Use gMSA (2012+) or dMSA (2025) for automatic password management and least-privilege operation.

**7. No baseline performance data**
Without a baseline, you cannot determine if current performance is abnormal. Create a 24-hour Data Collector Set capturing CPU, memory, disk, and network counters within the first week of deployment.

**8. Over-relying on NTLM instead of Kerberos**
NTLM is weaker than Kerberos. Audit it with the Group Policy settings "Network security: Restrict NTLM: Audit ..." and read `Microsoft-Windows-NTLM/Operational`, then migrate applications to Kerberos.

**9. Ignoring driver and firmware updates**
Third-party drivers are the leading cause of BSODs. Keep storage controller, NIC, and GPU drivers current. Verify HVCI compatibility before enabling VBS.

**10. Leaving IIS or ASP.NET servers on pre-December 2026 updates**
CVE-2026-142748 (.NET Framework, actively exploited) and CVE-2026-105519 (IIS) need two separate updates and a full reboot. Replace ASP.NET machine keys if compromise is suspected. Read the IIS section of `references/best-practices.md` before advising on any IIS server.

**10. Not testing patch rollbacks**
Always test cumulative updates in a pilot ring before production deployment. Maintain a documented rollback procedure using `wusa /uninstall /kb:XXXXXXX` or DISM.

## Official Vendor Sources
Cite and fetch only these domains for Windows Server; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `support.microsoft.com`, `techcommunity.microsoft.com/blog`, `microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later , https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-security , https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c

## Post-Quantum Cryptography (PQC)

As of 2026-12, Windows Server 2025 has ML-KEM/ML-DSA in CNG (KB5068861, Nov 2025) and hybrid ML-KEM TLS 1.3 groups in Schannel (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`; not present at Server 2025 release, servicing from the July 2026 update per Microsoft's FAQ), **disabled by default**; AD CS issues ML-DSA certificates (2026-05 update); ML-DSA TLS server certificates are not supported.

- Always enable a hybrid group at position 0 (`Enable-TlsEccCurve -Name "x25519_mlkem768" -Position 0` or the ECC Curve Order GPO) on TLS-terminating servers; key exchange is the harvest-now-decrypt-later risk. Never mix the cmdlet and GPO, because GPO silently wins.
- Always keep classical groups after the hybrids; the list is system-wide (IIS, RDP, LDAPS, WinRM, SMB over QUIC) and removing them breaks older clients.
- Never assume apps with their own TLS stack (OpenSSL, Java, Go, Node) follow Schannel policy; configure them separately.
- Always build ML-DSA AD CS hierarchies in parallel to classical ones; pure ML-DSA chains fail on relying parties that cannot parse them.

Read `references/pqc-security.md` for the exposure inventory, KB/build matrix, GPO/cmdlet config, verification with `openssl s_client`/Wireshark, and the Quantum Safe Program roadmap. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 2016 | `references/versions/2016.md` | Nano Server, first container support, Shielded VMs, S2D, Storage Replica, Credential Guard, JEA |
| 2019 | `references/versions/2019.md` | Windows Admin Center, System Insights, Storage Migration Service, OpenSSH, Kubernetes nodes |
| 2022 | `references/versions/2022.md` | Secured-core server, TLS 1.3 default, SMB compression, SMB over QUIC and Hotpatch (Azure Edition), nested virt on AMD |
| 2025 | `references/versions/2025.md` | Latest release. Native NVMe, Hotpatch for Standard/Datacenter through Azure Arc, SMB over QUIC in all editions, DTrace, dMSA, GPU-P, optional AD 32k pages |
| 2028 preview | `references/versions/2028-preview.md` | PREVIEW only. Read when asked about Windows Server 2028, Insider builds, or what the next release removes |

### Support Status (checked 2026-12-25)

| Version | Mainstream end | Extended end |
|---|---|---|
| 2016 | Ended 2022-01-11 | 2027-01-12, then paid ESU (see `references/versions/2016.md`) |
| 2019 | Ended | 2029-01-09 |
| 2022 | Ended 2026-10-13 | 2031-10-14 |
| 2025 | 2029-11-13 | 2034-11-14 |

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- NT kernel internals, boot process, registry, storage stack, networking stack, security architecture. Read for "how does X work" questions.
- `references/diagnostics.md` -- Event log analysis, performance counters, Get-Counter, WinRM, packet capture, BSOD analysis, DTrace. Read when troubleshooting performance or errors.
- `references/best-practices.md` -- CIS/STIG hardening, December 2026 IIS/ASP.NET flaws, Group Policy design, patching strategy, backup procedures, monitoring setup. Read for design and operations questions.
- `references/editions.md` -- Standard vs Datacenter vs Azure Edition feature gates, hardware limits, licensing model, upgrade paths. Read for edition selection and licensing questions.
- `references/pqc-security.md` -- Post-quantum exposure inventory, CNG/Schannel/AD CS PQC status by KB, hybrid ML-KEM group config, verification, roadmap. Read for quantum-safe/PQC questions.
- `references/encryption.md` -- Storage (disk/volume) and transport encryption defaults, post-quantum status, actions and vendor sources. Read for encryption-at-rest, TLS/SSH or PQC questions.

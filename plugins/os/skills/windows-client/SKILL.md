---
name: windows-client
description: "Windows desktop operating systems (Windows 10 and Windows 11): desktop app model (Win32/UWP/MSIX/winget), editions and licensing, Intune/MDM management, Windows Update for Business, BitLocker, Windows Hello, desktop security (Defender, SmartScreen, ASR), desktop diagnostics (SFC, DISM, Reliability Monitor), and migration planning. Use when: \"Windows 10\", \"Windows 11\", \"Win10\", \"Win11\", \"Windows desktop\", \"Windows client\", \"BitLocker\", \"Intune\", \"Windows Update\", \"winget\", \"Snap Layouts\", \"Dev Drive\", \"LTSC\", \"Windows Hello\", \"Windows Autopilot\", \"Windows Defender\", \"SmartScreen\". Do NOT use for WSL configuration or Linux-on-Windows troubleshooting — use the `wsl` skill."
license: MIT
---

# Windows Client

This skill covers Windows desktop operating systems (Windows 10 and Windows 11). It provides deep knowledge of:

- Desktop app model: Win32, UWP, MSIX packaging, winget package manager, Desktop Bridge
- Editions and licensing: Home, Pro, Enterprise, Education, LTSC, Pro for Workstations, IoT Enterprise
- Intune / MDM management: Autopilot, compliance policies, configuration profiles, co-management with SCCM
- Windows Update for Business: deferral rings, Delivery Optimization, feature update targeting
- BitLocker: TPM+PIN, Device Encryption, recovery key management, Intune/AD backup
- Windows Hello: PIN, biometric, FIDO2, Windows Hello for Business
- Desktop security: Microsoft Defender Antivirus, SmartScreen, Attack Surface Reduction (ASR), Exploit Protection, Controlled Folder Access, Credential Guard, App Control for Business (WDAC)
- Desktop diagnostics: SFC, DISM, Reliability Monitor, driver troubleshooting, performance analysis
- Desktop Window Manager (DWM), Modern Standby, power management
- Migration planning: Windows 10 to Windows 11, LTSC lifecycle, ESU enrollment

> **Cross-reference:** For NT kernel internals, registry architecture, boot process, LSASS, service control manager, NTFS/ReFS, SMB, NDIS, WMI/CIM, and Virtualization-Based Security architecture, see the `windows-server` skill. Those fundamentals are shared across Windows client and server. For WSL, see the `wsl` skill.

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **security hardening** → `references/best-practices.md`; **architecture** → `references/architecture.md`; **edition selection or licensing** → `references/editions.md`; **administration** → the guidance below.

**Current releases (2026-12-25):**

| Release | Build | Home/Pro end | Enterprise/Education end |
|---|---|---|---|
| 11 26H2 (2026-09-29, newest) | 26300 | 2028-10-10 | 2029-10-09 |
| 11 26H1 (preinstalled on select new hardware only) | 28000 | 2028-03-14 | 2029-03-13 |
| 11 25H2 | 26200 | 2027-10-12 | 2028-10-10 |
| 11 24H2 | 26100 | ended | 2027-10-12 |
| 11 LTSC 2024 | 26100 | n/a | 2029-10-09 (IoT: 2034-10-10) |
| 10 22H2 | 19045 | ended 2025-10-14 | ended 2025-10-14 (ESU only) |

**Identify Windows 10 vs Windows 11 first** — feature availability, UI behavior, hardware requirements, and support status all differ. Apply Windows desktop-specific reasoning, not generic OS or server advice. Validate with cmdlets, event log checks, and Settings app confirmation.

## Core Expertise

### Desktop App Model

Windows supports multiple application models that coexist on the desktop:

- **Win32** -- Classic desktop apps using kernel32/user32/gdi32. No sandboxing, full system access, installed via MSI/EXE. Still the dominant model for LOB and productivity apps.
- **UWP** -- Sandboxed AppContainer model with declarative capabilities. Lifecycle managed by PLM (Process Lifetime Manager). Delivered via Store or sideloading.
- **MSIX** -- Modern packaging format unifying MSI and App-V. Container-based virtual registry and filesystem. Clean install/uninstall with no orphaned artifacts. Supports Win32 apps via Desktop Bridge.
- **winget** -- CLI package manager supporting MSI, MSIX, EXE, Inno, NSIS, Burn, and Portable installers. DSC integration via `winget configure`. Enterprise-ready with private repo sources.
- **WinUI 3 / Windows App SDK** -- Current recommended UI framework, decoupled from OS cadence, ships via NuGet.

```powershell
# winget essentials
winget search <app>                          # Search community repo
winget install <id> --silent --accept-package-agreements --accept-source-agreements
winget upgrade --all --silent                # Upgrade everything
winget list                                  # Installed app inventory
winget export -o apps.json                   # Export for migration
winget configure --file config.dsc.yaml      # DSC-style machine setup
```

### Intune / MDM Management

Intune is the cloud-native management plane for Windows desktops, replacing or augmenting Group Policy:

**Enrollment methods:** Windows Autopilot (OOB provisioning), bulk enrollment (PPKG), auto-enrollment via Group Policy (hybrid), BYOD user-initiated, Entra ID join at OOBE.

**Key policy types:**
- **Compliance policies** -- Define minimum security bar (BitLocker, Secure Boot, Defender, OS version); non-compliant devices blocked by Conditional Access
- **Configuration profiles** -- Settings Catalog (CSP-backed), Security Baselines, Endpoint Security, Administrative Templates (ADMX), Custom OMA-URI
- **Update rings** -- Map to WUfB registry policies: Ring 0 (Pilot, 0d defer), Ring 1 (Early, 7d/30d), Ring 2 (Broad, 14d/90d)

**Co-management with SCCM:** Workloads slide between SCCM and Intune -- compliance, endpoint protection, device configuration, Windows Update, Office apps, client apps.

### Windows Update for Business

WUfB provides policy-based update management without on-premises WSUS:

| Update Type | Typical Deferral | Notes |
|---|---|---|
| Quality (monthly CU) | 0-30 days | Security + non-security |
| Feature (annual) | 0-365 days | 26H2 is an enablement package from 24H2/25H2 |
| Driver | 0-30 days | Optional via WUfB |
| Microsoft products | Via WUfB setting | Office, .NET, etc. |

**Delivery Optimization (DO)** reduces WAN bandwidth via peer-to-peer within subnets or across the organization. Modes: LAN (1), Group (2), Internet (3).

```powershell
# Check WUfB deferral settings
Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -EA SilentlyContinue |
    Select-Object DeferQualityUpdates, DeferQualityUpdatesPeriodInDays,
                  DeferFeatureUpdates, DeferFeatureUpdatesPeriodInDays,
                  TargetReleaseVersion, TargetReleaseVersionInfo

# Pin to specific feature version
Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' `
    -Name 'TargetReleaseVersion' -Value 1
Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' `
    -Name 'TargetReleaseVersionInfo' -Value '25H2'

# Check DO mode
Get-DeliveryOptimizationStatus | Select-Object DownloadMode, DownloadModeSrc
```

### BitLocker Management

BitLocker provides full-volume encryption with multiple protector modes:

| Method | TPM | PIN | Scenario |
|---|---|---|---|
| TPM-only (Device Encryption) | Required | None | Consumer, simplified |
| TPM + PIN | Required | Yes (6+ digit) | Enterprise recommended |
| TPM + Network Unlock | Required | Network-based | Domain-joined, auto-unlock on corp |
| Password-only | Not required | Password | USB/removable (BitLocker To Go) |

```powershell
# Enable BitLocker with TPM+PIN
$pin = ConvertTo-SecureString "123456" -AsPlainText -Force
Enable-BitLocker -MountPoint C: -EncryptionMethod XtsAes256 -TPMandPINProtector -Pin $pin

# Add recovery password and back up to AD
Add-BitLockerKeyProtector -MountPoint C: -RecoveryPasswordProtector
$keyID = (Get-BitLockerVolume C:).KeyProtector |
    Where-Object KeyProtectorType -eq RecoveryPassword
Backup-BitLockerKeyProtector -MountPoint C: -KeyProtectorId $keyID.KeyProtectorId

# Check status
Get-BitLockerVolume | Select-Object MountPoint, VolumeStatus, EncryptionMethod,
    ProtectionStatus, LockStatus, KeyProtector
```

### Desktop Security

**Microsoft Defender Antivirus** is the built-in AV/AM engine with real-time protection, cloud-delivered protection, and tamper protection.

**Attack Surface Reduction (ASR) rules** block specific malware behaviors (Office child processes, obfuscated scripts, email executable content). Deploy via Intune or `Set-MpPreference`.

**Exploit Protection** provides per-process mitigations: CFG, DEP, ASLR, SEHOP. Configure via `Get-ProcessMitigation` / `Set-ProcessMitigation`.

**Controlled Folder Access** protects Documents, Desktop, Pictures from ransomware-like writes. Allowlist trusted apps that need write access.

**SmartScreen** checks downloaded files and URLs against Microsoft's reputation service. Blocks unknown or known-bad executables at launch.

**App Control for Business (WDAC)** enforces code integrity at the kernel level -- only signed or explicitly trusted binaries execute. Strategic replacement for AppLocker.

### Desktop Diagnostics

**SFC and DISM** are the primary system file repair tools:
```powershell
sfc /scannow                                  # Scan and repair protected files
DISM /Online /Cleanup-Image /ScanHealth       # Full component store scan
DISM /Online /Cleanup-Image /RestoreHealth    # Repair from Windows Update
```

**Reliability Monitor** (`perfmon /rel`) shows a graphical timeline of crashes, errors, and installs.

**Performance counters** for desktop:
- `\Processor(_Total)\% Processor Time` -- >90% sustained = critical
- `\Memory\Available MBytes` -- <10% of total = warning
- `\PhysicalDisk(_Total)\Avg. Disk sec/Read` -- >50ms = warning
- `\GPU Engine(*)\Utilization Percentage` -- desktop-specific GPU monitoring

**Driver diagnostics:** `Get-PnpDevice | Where-Object Status -ne 'OK'` for problem devices, `pnputil /enum-drivers` for driver store inventory, Event ID 4101 for GPU TDR events.

## Common Pitfalls

**1. Ignoring TPM and Secure Boot for Windows 11**
Windows 11 strictly requires TPM 2.0 and UEFI Secure Boot. Verify before upgrade with `Get-Tpm` and `Confirm-SecureBootUEFI`. Devices without TPM 2.0 cannot run Windows 11.

**2. Not backing up BitLocker recovery keys before hardware changes**
Any TPM reset, BIOS update, or motherboard replacement invalidates the TPM protector. Always ensure recovery keys are backed up to AD, Entra ID, or a secure file share before hardware changes.

**3. Running Windows 10 22H2 without ESU**
All 22H2 editions, including Enterprise and Education, reached end of support on October 14, 2025. They get security updates only with ESU: consumer through October 12, 2027; commercial for up to three years, bought per year and cumulative. Only LTSC releases have later end dates.

**4. Over-deferring quality updates**
Deferring monthly security updates beyond 14 days increases vulnerability exposure. Use ring-based deployment (Pilot 0d, Early 7d, Broad 14d) rather than blanket long deferrals.

**5. Not disabling SMBv1 on desktops**
SMBv1 is the WannaCry attack vector. Disable on all desktops: `Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force`. Check with `Get-SmbServerConfiguration | Select EnableSMB1Protocol`.

**6. Ignoring unsigned drivers with HVCI enabled**
HVCI (Hypervisor-Protected Code Integrity) blocks unsigned kernel-mode drivers at runtime. Audit drivers before enabling VBS/HVCI to avoid breaking hardware functionality.

**7. Relying on Device Encryption without managed recovery keys**
Device Encryption (the simplified BitLocker on Home) backs up the recovery key to the user's Microsoft Account. In enterprise environments, this means recovery keys are outside IT control. Use managed BitLocker with AD/Entra ID key escrow instead.

**8. Not monitoring Delivery Optimization bandwidth**
DO peer-to-peer traffic can saturate LAN segments. Monitor with `Get-DeliveryOptimizationPerfSnapThisMonth` and configure bandwidth limits via Group Policy or Intune.

**9. Skipping Reliability Monitor during troubleshooting**
`perfmon /rel` is the fastest way to correlate a user-reported issue with the first crash event. It shows application failures, Windows failures, and software installs on a timeline.

**10. Deploying LTSC as a general-purpose desktop**
LTSC is designed for fixed-function devices (kiosks, medical, industrial). It lacks Store, Edge (in LTSC 2019), and annual feature updates. Using LTSC for general knowledge workers creates app compatibility and user experience gaps.

## Official Vendor Sources
Cite and fetch only these domains for Windows client; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `support.microsoft.com`, `techcommunity.microsoft.com/blog`, `microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/windows/release-health/windows11-release-information , https://learn.microsoft.com/en-us/windows/whats-new/extended-security-updates , https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/ , https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later , https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c

## Post-Quantum Cryptography (PQC)

As of 2026-12, Windows 11 24H2 and later has ML-KEM/ML-DSA in CNG (KB5068861, Nov 2025) and opt-in hybrid ML-KEM TLS 1.3 groups in Schannel (`x25519_mlkem768` etc., KB5089573, May 2026), **disabled by default**; Windows 10 has no announced PQC support.

- Always pilot `Enable-TlsEccCurve -Name "x25519_mlkem768" -Position 0` (or the ECC Curve Order policy via GPO/Intune) in a ring before fleet rollout; the setting is system-wide and some legacy servers reject the larger ClientHello.
- Never assume browsers follow Schannel policy; Edge/Chrome/Firefox negotiate with their own TLS stacks.
- Always prioritize retiring Windows 10 (including ESU) for PQC-sensitive users; it has no published PQC path.
- Always use `XtsAes256` for BitLocker; AES-256 data at rest is not the quantum risk, key exchange in transit is.

Read `references/pqc-security.md` for the client exposure inventory, KB/build minimums, fleet configuration and verification. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 10 | `references/versions/10.md` | LTSC management, ESU enrollment, migration to Windows 11, Enterprise features, end-of-life posture |
| 11 | `references/versions/11.md` | 24H2, 25H2, 26H1, 26H2, LTSC 2024; removed features, hotpatch, Recall/Copilot+, Dev Drive, hardware requirements |

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Desktop app model (Win32/UWP/MSIX/winget), driver model (WDDM, audio), DWM, Modern Standby, Store/MSIX delivery. Read for "how does X work" questions.
- `references/best-practices.md` -- CIS desktop hardening, Intune/MDM setup, update management, BitLocker deployment, application management. Read for design and operations questions.
- `references/diagnostics.md` -- SFC/DISM, Reliability Monitor, driver diagnostics, startup/performance tools, storage cleanup. Read when troubleshooting.
- `references/editions.md` -- Edition feature matrices (Win10 + Win11), hardware limits, upgrade paths, LTSC details. Read for edition selection and licensing questions.
- `references/pqc-security.md` -- Client PQC status (CNG, Schannel hybrid groups, Windows 10 gap), fleet rollout and verification. Read for quantum-safe/PQC questions.
- `references/encryption.md` -- Storage (disk/volume) and transport encryption defaults, post-quantum status, actions and vendor sources. Read for encryption-at-rest, TLS/SSH or PQC questions.

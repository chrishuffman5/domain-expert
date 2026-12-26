# Windows Client Editions Reference

---

## Windows 10 Editions -- Status at 2026-12-25

All 22H2 editions (Home, Pro, Enterprise, Education) reached end of support on October 14, 2025. Only LTSC releases remain in servicing:

| Edition | Build / Version | End of Support |
|---|---|---|
| Enterprise LTSC 2021 | 19044 (21H2) | January 12, 2027 |
| IoT Enterprise LTSC 2021 | 19044 (21H2) | January 13, 2032 |
| Enterprise LTSC 2019 | 17763 (1809) | January 9, 2029 |

### Extended Security Updates (ESU) for 22H2

- **Commercial:** $61 USD per device for year one, price doubles each year, maximum three years. Cumulative: joining in year two means paying year one too.
- **Consumer:** through October 12, 2027. Free by syncing PC settings, or 1,000 Microsoft Rewards points, or $30 USD once; one license covers up to 10 devices.
- **No extra cost:** Windows 10 VMs in Azure, Azure Virtual Desktop, Azure Local and similar, and Windows 365; Windows 10 endpoints connecting to Windows 365 Cloud PCs.
- Critical and Important security updates only; no features, no technical support.

Prices checked 2026-12-24: https://learn.microsoft.com/en-us/windows/whats-new/extended-security-updates; 2026-12-25: https://www.microsoft.com/windows/extended-security-updates

### Enterprise vs LTSC Feature Matrix

| Feature | Enterprise 22H2 (ESU only) | LTSC 2021 | LTSC 2019 |
|---|---|---|---|
| Microsoft Store (consumer apps) | Yes | No | No |
| Edge (Chromium) | Yes | Added via update | Not included |
| Annual feature updates | Yes | No | No |
| WSL 2 | Yes | Yes | WSL 1 only |
| BitLocker | Yes | Yes | Yes |
| Credential Guard | Yes | Yes | Yes |
| WDAC / Device Guard | Yes | Yes | Yes |
| AppLocker | Yes | Yes | Yes |
| Windows Sandbox | Yes | Yes | No |
| Servicing channel | General Availability | Long-Term Servicing | Long-Term Servicing |

---

## Windows 11 Editions

### Edition Overview

| Edition | Target Audience | Notes |
|---|---|---|
| Home | Consumer / OEM | Requires Microsoft Account; no domain join |
| Pro | SMB / Power User | Domain join, Hyper-V, BitLocker, WUfB |
| Pro for Workstations | High-end workstation | SMB Direct, NVDIMM-N, ReFS, 4-socket, 6 TB RAM |
| Enterprise | Large organization | Full policy control, Credential Guard, PDE, LTSC available |
| Education | K-12 / Higher Ed | Enterprise-equivalent, licensed through EES/OVS-ES |
| Enterprise LTSC 2024 | Stable/regulated env | Based on 24H2 (build 26100); no annual feature updates |
| IoT Enterprise LTSC 2024 | Embedded / IoT | Based on 24H2; 10-year support lifecycle |

### Supported Version Lifecycle (at 2026-12-25)

| Version | Build | Home/Pro end | Ent/Edu end |
|---|---|---|---|
| 24H2 | 26100 | Ended | October 12, 2027 |
| 25H2 | 26200 | October 12, 2027 | October 10, 2028 |
| 26H1 (new devices only) | 28000 | March 14, 2028 | March 13, 2029 |
| 26H2 | 26300 | October 10, 2028 | October 9, 2029 |
| Enterprise LTSC 2024 | 26100 | n/a | October 9, 2029 |
| IoT Enterprise LTSC 2024 | 26100 | n/a | October 10, 2034 |

**Support model:**
- Home and Pro: 24 months per feature version
- Enterprise and Education: 36 months per feature version
- Enterprise LTSC 2024: 5 years; IoT Enterprise LTSC 2024: 10 years

---

## Security Features by Edition

| Feature | Home | Pro | Pro WS | Enterprise | Education |
|---|---|---|---|---|---|
| Device Encryption (BitLocker lite) | Yes | Yes | Yes | Yes | Yes |
| BitLocker (full) | No | Yes | Yes | Yes | Yes |
| Credential Guard | No | No | No | Yes | Yes |
| Personal Data Encryption (PDE) | No | No | No | Yes | Yes |
| AppLocker | No | No | No | Yes | Yes |
| App Control for Business (WDAC) | No | Yes (policy) | Yes (policy) | Yes (full) | Yes (full) |
| Smart App Control | Yes | Yes | Yes | No | No |
| Windows Hello for Business | No | Yes | Yes | Yes | Yes |
| VBS | Yes | Yes | Yes | Yes | Yes |

---

## Management Features by Edition

| Feature | Home | Pro | Enterprise | Education |
|---|---|---|---|---|
| AD domain join | No | Yes | Yes | Yes |
| Entra ID join | Limited | Yes | Yes | Yes |
| Group Policy | No | Yes | Yes | Yes |
| Windows Update for Business | No | Yes | Yes | Yes |
| Assigned Access (kiosk) | No | Yes | Yes | Yes |
| Windows Autopilot | No | Yes | Yes | Yes |
| MDM (Intune) | Limited | Yes | Yes | Yes |

---

## Networking Features by Edition

| Feature | Home | Pro | Pro WS | Enterprise |
|---|---|---|---|---|
| RDP host (incoming) | No | Yes | Yes | Yes |
| DirectAccess | No | No | No | Yes |
| Always On VPN (device tunnel) | No | No | No | Yes |
| Always On VPN (user tunnel) | No | Yes | Yes | Yes |
| BranchCache | No | No | No | Yes |
| SMB Direct (RDMA) | No | No | Yes | No |

---

## Virtualization Features by Edition

| Feature | Home | Pro | Pro WS | Enterprise |
|---|---|---|---|---|
| Hyper-V | No | Yes | Yes | Yes |
| Windows Sandbox | No | Yes | Yes | Yes |
| WSL / WSL 2 | Yes | Yes | Yes | Yes |
| Dev Drive (ReFS-backed) | Yes | Yes | Yes | Yes |

---

## Hardware Limits by Edition

| Limit | Home | Pro | Pro for Workstations | Enterprise |
|---|---|---|---|---|
| Maximum RAM | 128 GB | 2 TB | 6 TB | 6 TB |
| Maximum CPU sockets | 1 | 2 | 4 | 2 |
| Maximum logical processors | 256 | 256 | 512 | 256 |

---

## Windows 11 Hardware Requirements

| Component | Requirement |
|---|---|
| Processor | 1 GHz, 2+ cores, 64-bit; on approved CPU list |
| RAM | 4 GB |
| Storage | 64 GB |
| Firmware | UEFI with Secure Boot enabled |
| TPM | TPM 2.0 (required) |
| Graphics | DirectX 12 compatible; WDDM 2.0 driver |
| Display | 720p, 9" diagonal |

### Approved CPU Baseline

| Manufacturer | Minimum Generation |
|---|---|
| Intel | 8th generation (Coffee Lake) and newer |
| AMD | Zen 2 (Ryzen 3000 series) and newer |
| Qualcomm | Snapdragon 7c and newer (ARM64) |

---

## Upgrade Paths

### Windows 10 to Windows 11

- Free upgrade on compatible hardware via Windows Update or ISO media
- Hardware gate: TPM 2.0, Secure Boot, and approved CPU strictly enforced
- Edition mapping: Home->Home, Pro->Pro, Enterprise->Enterprise, Education->Education
- LTSC: No upgrade path via Windows Update; clean install or in-place with LTSC 2024 media required

### Windows 11 Edition Upgrades

| From | To | Method |
|---|---|---|
| Home | Pro | Purchase Pro upgrade key in Settings > Activation |
| Pro | Enterprise | Volume License + KMS/MAK, or Entra ID + M365 E3/E5 |
| Any GA | LTSC | Clean install required; separate channel |

### LTSC Considerations

- LTSC licenses purchased separately from GA channel; not included in most standard Enterprise agreements
- Does not receive new Store apps, new Edge versions, or annual feature updates
- LTSC 2024 (build 26100) shares codebase with Windows 11 24H2
- IoT Enterprise LTSC 2024 is supported to October 10, 2034; non-IoT Enterprise LTSC 2024 ends October 9, 2029

---

## Edition Detection

```powershell
# Full OS info
Get-ComputerInfo | Select-Object OsName, OsVersion, WindowsEditionId, OsBuildNumber

# Quick edition check
(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID

# Common EditionID values:
#   Core                    = Home
#   Professional            = Pro
#   ProfessionalWorkstation = Pro for Workstations
#   Enterprise              = Enterprise
#   Education               = Education
#   EnterpriseS             = Enterprise LTSC
```

---

## Key Decision Points

| If you need... | Choose... |
|---|---|
| Maximum compatibility and features | Enterprise 26H2 or 25H2 |
| 5-year stable baseline | Enterprise LTSC 2024 |
| 10-year embedded / kiosk | IoT Enterprise LTSC 2024 |
| Workstation >2 TB RAM or 4-socket | Pro for Workstations |
| Credential Guard or PDE | Enterprise or Education |
| AppLocker / WDAC full authoring | Enterprise or Education |
| Consumer, no corporate management | Home or Pro |
| RDP hosting on non-Enterprise | Pro (minimum) |

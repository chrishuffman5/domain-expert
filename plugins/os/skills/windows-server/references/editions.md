# Windows Server Editions, Licensing, and Feature Gates

## Edition Roster

| Edition | 2016 | 2019 | 2022 | 2025 |
|---|---|---|---|---|
| Essentials | Yes | Yes | OEM only | OEM only |
| Standard | Yes | Yes | Yes | Yes |
| Datacenter | Yes | Yes | Yes | Yes |
| Datacenter: Azure Edition | No | No | Yes | Yes |
| Hyper-V Server (free) | Yes | Yes | Discontinued | Discontinued |

- **Hyper-V Server** (free standalone hypervisor): 2016 and 2019 only. Azure Local is Microsoft's current hypervisor platform offering (subscription, not free).
- **Essentials 2022/2025**: OEM-only; not available through volume licensing.
- **Datacenter: Azure Edition**: Azure or Azure Local only -- not for general bare-metal installs.

---

## Edition-Locked Features

| Feature | Standard | Datacenter | DC: Azure Edition |
|---|---|---|---|
| Hyper-V VM rights | 2 VMs | Unlimited | Unlimited |
| Storage Spaces Direct | No | Yes | Yes |
| Host Guardian Hyper-V Support | No | Yes | Yes |
| Storage Replica | 2019+: 1 partnership, 1 resource group, one volume up to 2 TB (2016: none) | Unlimited | Unlimited |
| Network Controller (SDN) | No | Yes | Yes |
| SMB over QUIC (2022) | No | No | Yes |
| SMB over QUIC (2025) | Yes | Yes | Yes |
| Hotpatch (2022) | No | No | Yes |
| Hotpatch (2025) | Arc-connected, no extra cost | Arc-connected, no extra cost | Built-in |
| GPU Partitioning (2025) | Standalone only | Full (clustered) | Full |

### SMB over QUIC Availability

- 2022: Azure Edition exclusive
- 2025: All editions (Standard, Datacenter, Azure Edition)

### Hotpatch Availability

- 2022: Azure Edition only (Azure or Azure Local)
- 2025 Standard/Datacenter: Azure Arc-connected machines, at no extra cost. Needs build 26100.1742+ and virtualization-based security running
- 2025 Azure Edition: built-in, no Arc needed

---

## Hardware Limits

### 2016 / 2019

| Limit | Standard | Datacenter |
|---|---|---|
| Max CPU sockets | 64 | 64 |
| Max logical processors | Unlimited | Unlimited |
| Max RAM | 24 TB | 24 TB |
| Max VMs per license | 2 | Unlimited |

### 2022 / 2025

| Limit | Standard | Datacenter | DC: Azure Edition |
|---|---|---|---|
| Max CPU sockets | 64 | 64 | 64 |
| Max logical processors | Unlimited | Unlimited | 1,024 (2022) / 2,048 (2025) |
| Max RAM | 4 PB (5-level) / 256 TB (4-level) | 4 PB / 256 TB | 240 TB (Gen2 VM) |
| Max VMs per license | 2 | Unlimited | Unlimited |

### Essentials (All Versions)

| Limit | Value |
|---|---|
| Max CPU sockets | 1 |
| Max CPU cores | 10 |
| Max users | 25 |
| Max devices | 50 |
| Max VMs | 1 |
| CALs required | No |

---

## Licensing Model

### Per-Core Licensing (Standard and Datacenter)

| Rule | Detail |
|---|---|
| Unit of sale | 2-core packs or 16-core packs |
| Minimum per socket | 8 core licenses |
| Minimum per server | 16 core licenses total |
| Standard VM rights | 2 VMs per license |
| Datacenter VM rights | Unlimited VMs |

Standard edition: purchase additional licenses for more VMs (each full license = 2 more VMs).

US list price per 16 cores: Standard $1,176, Datacenter $6,771 (about 5.8x). At list price, stacking Standard licenses passes Datacenter at about 11-12 VMs per 16-core host (six Standard licenses, 12 VMs, cost more). Recalculate with the customer's actual agreement price.

Prices checked 2026-10-27: https://www.microsoft.com/en-us/windows-server/pricing

### CAL Requirements

| CAL Type | Required For |
|---|---|
| Windows Server CAL (User/Device) | Standard or Datacenter access |
| RDS CAL | Remote Desktop Services (separate from base CAL) |
| No CAL | Essentials edition |
| No CAL | Azure Edition (billed through Azure) |

### PAYG Licensing (2025)

New in 2025: $33.58 per physical core per month ($0.046 per hour), same rate for Standard and Datacenter, billed through Azure Arc with a 7-day trial. Windows Server CALs are not needed (RDS CALs still are). Requires Azure Arc (agent 1.47+) and an Azure subscription; AVMA is not supported.

Prices checked 2026-12-26 (East US): https://prices.azure.com/api/retail/prices

---

## Windows Server 2016 End of Support

Extended support ends 2027-01-12. Extended Security Updates (Standard and Datacenter) then run up to three years: Year 1 to 2028-01-11, Year 2 to 2029-01-09, Year 3 to 2030-01-08. Routes and prerequisites are in `versions/2016.md`.

---

## Upgrade Paths

### In-Place Version Upgrade

| From | To 2019 | To 2022 | To 2025 |
|---|---|---|---|
| 2012 R2 | Yes | No | Yes |
| 2016 | Yes | Yes | Yes |
| 2019 | -- | Yes | Yes |
| 2022 | -- | -- | Yes |

- 2025 target: up to 4 versions back (2012 R2+)
- 2022 and earlier targets: up to 2 versions back
- Cluster OS Rolling Upgrade: 1 version at a time only

### Edition Conversion

| Conversion | Supported | Method |
|---|---|---|
| Standard -> Datacenter | Yes | `DISM /Set-Edition` or in-place upgrade |
| Datacenter -> Standard | No | Requires clean install |
| Evaluation -> Retail | Yes | `DISM /Set-Edition` + product key |

Edition conversion is one-way upward. Azure Edition cannot be switched back without reinstall.

```powershell
# Check current edition
DISM /online /Get-CurrentEdition

# List valid upgrade targets
DISM /online /Get-TargetEditions

# Convert Standard to Datacenter
DISM /online /Set-Edition:ServerDatacenter /ProductKey:XXXXX-XXXXX-XXXXX-XXXXX-XXXXX /AcceptEula
```

---

## Decision Framework

### Standard vs Datacenter

| Scenario | Recommended | Reason |
|---|---|---|
| Physical server, few or no VMs | Standard | 2 VM rights sufficient |
| Dense virtualization (about 12+ VMs per 16 cores) | Datacenter | Unlimited VMs; cheaper at list price |
| Storage Spaces Direct | Datacenter | S2D is Datacenter-only |
| Shielded VMs / Guarded Fabric | Datacenter | Host Guardian Hyper-V is Datacenter-only |
| SDN with Network Controller | Datacenter | Network Controller is Datacenter-only |
| Storage Replica, unrestricted | Datacenter | Standard limited to 1 partnership, 2 TB |
| Dev/test or small workload | Standard | Lower cost, full feature set minus above |

### Edition Detection

```powershell
# Method 1: CIM
(Get-CimInstance Win32_OperatingSystem).Caption

# Method 2: Registry
(Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion").EditionID

# Method 3: SKU number
$os = Get-CimInstance Win32_OperatingSystem
$os.OperatingSystemSKU
# 7=Standard, 13=Standard(core), 8=Datacenter, 12=Datacenter(core), 50=Essentials, 407=Datacenter: Azure Edition

# Method 4: DISM
DISM /online /Get-CurrentEdition
```

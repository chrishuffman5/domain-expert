# Windows Server 2028 (PREVIEW)

**Not released.** Windows Server 2025 is the latest released version. This page records what Microsoft's preview documentation said as of 2026-12-25 (Insider build 29706, 2026-11-17). Everything here can change or be dropped before release. Never design production on it, and label any answer drawn from it as preview.

- No release date, final support dates, edition matrix or pricing is documented here.
- Preview builds can't be upgraded from: plan a clean install.

## Announced Features

| Feature | Notes |
|---|---|
| PowerShell 7 included | Windows PowerShell 5.1 runs side by side but is deprecated |
| SMB Policy Controller | Central SMB policy |
| Microsoft Entra ID join and Intune management | Preview |
| Secure-by-default Server Core | New installations |
| Trusted Launch for Generation 2 VMs (build 29621) | No move, clustering, Hyper-V Replica or boot integrity verification yet |
| Quick Machine Recovery (build 29574) | Also on 2025 from the October 2026 update |
| NVMe-oF initiator, TCP and RDMA (build 29550) | Command line only, no multipath |
| ReFS Boot (build 29531) | UEFI only, no Generation 1 VMs, needs a WinRE partition of 2 GB or more |

## Removals Planned for 2028

WINS, DirectAccess, PPTP/L2TP in Remote Access, SMBv1, VBScript, WMIC, the WSUS role, legacy BIOS boot (UEFI required; Generation 2 guests), MultiPoint Services, Shielded VMs (Trusted VMs replace them), `at.exe`, inbox .NET Framework 3.5.

## Deprecations Announced

BranchCache, the Windows Deployment Services role, Windows PowerShell 5.1, Windows Sockets Direct.

## What to Do Now

1. Inventory dependencies on the removal list while on 2025 or earlier.
2. Check that servers boot with UEFI and that VMs to be carried forward are Generation 2.
3. Test scripts under PowerShell 7 and replace `wmic` and VBScript.

## Sources

- https://learn.microsoft.com/en-us/windows-server/get-started/whats-new-windows-server-2028 (page dated 2026-11-16)
- https://learn.microsoft.com/en-us/windows-server/get-started/removed-deprecated-features-windows-server (page dated 2026-11-16)

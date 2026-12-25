<#
.SYNOPSIS
    Windows Server 2025 - Hotpatch Status
.DESCRIPTION
    Checks Hotpatch prerequisites (edition, build, VBS), Azure Arc agent
    state and recent update history. Enablement itself is shown in Azure.
.NOTES
    Version : 2025.1.0
    Targets : Windows Server 2025+
    Safety  : Read-only. No modifications to system configuration.
    Sections:
        1. Edition and Hotpatch Eligibility
        2. Azure Arc Agent Status
        3. Recent Update History
        4. Patch Cycle
#>
#Requires -RunAsAdministrator
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'
$sep = '=' * 70
Write-Host "`n$sep`n Hotpatch Status (Server 2025)`n$sep"

Write-Host "`n--- Section 1: Edition and Eligibility ---"
$edition = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion" -EA SilentlyContinue).EditionID
$isAzure = $edition -match 'Azure'
$os = Get-CimInstance Win32_OperatingSystem
Write-Host "Edition: $edition | Build: $($os.BuildNumber)"
Write-Host "Hotpatch support: $(if($isAzure){'Built-in (Azure Edition)'}else{'Standard/Datacenter: Azure Arc-connected, no extra cost'})"
$ubr = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -EA SilentlyContinue).UBR
Write-Host "Build 26100.1742+ required: $(if([int]$os.BuildNumber -gt 26100 -or ([int]$os.BuildNumber -eq 26100 -and $ubr -ge 1742)){'Yes'}else{'No'})"
$dg = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -EA SilentlyContinue
Write-Host "VBS running (required): $(if($dg -and $dg.VirtualizationBasedSecurityStatus -eq 2){'Yes'}else{'No'})"

Write-Host "`n--- Section 2: Azure Arc Agent ---"
$arcExe = 'C:\Program Files\AzureConnectedMachineAgent\azcmagent.exe'
if (Test-Path $arcExe) {
    & $arcExe show 2>&1 | Select-String 'Agent Status|Agent Version|Resource Name|Subscription' | ForEach-Object { Write-Host "  $_" }
} else {
    if (-not $isAzure) { Write-Warning "Azure Arc agent not installed. Required for Hotpatch on non-Azure Edition." }
    else { Write-Host "Azure Edition: Arc not required for Hotpatch." }
}

Write-Host "`n--- Section 3: Recent Update History ---"
Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 15 HotFixID, Description, InstalledOn | Format-Table -AutoSize

Write-Host "--- Section 4: Patch Cycle ---"
Write-Host "Current UBR: $ubr"
Write-Host "Baseline months reboot; hotpatch months do not. See the published hotpatch calendar for this year."
Write-Host "`n$sep`n Hotpatch Check Complete`n$sep"

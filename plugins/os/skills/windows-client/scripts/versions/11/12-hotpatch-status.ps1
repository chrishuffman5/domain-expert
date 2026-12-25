<#
.SYNOPSIS
    Windows 11 - Hotpatch prerequisite check
.DESCRIPTION
    Checks the device-side prerequisites for Windows client hotpatch: OS
    version, VBS running, and (Arm64) CHPE disabled. Licence and the Intune
    quality update policy must be confirmed in the admin center.
.NOTES
    Version : 2.0.0
    Targets : Windows 11 24H2+ (build 26100+)
    Safety  : Read-only. No modifications to system configuration.
#>

#Requires -RunAsAdministrator

[CmdletBinding()]
param(
    [switch]$IncludeUpdateHistory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'

function Write-Section {
    param([string]$Title)
    Write-Host "`n$('=' * 70)" -ForegroundColor Cyan
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host "$('=' * 70)" -ForegroundColor Cyan
}

Write-Section "OS Version"
$cv    = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$build = [int]$cv.CurrentBuild
$osOk  = $build -ge 26100
Write-Host "  Edition     : $($cv.EditionID)"
Write-Host "  Build       : $build.$($cv.UBR)"

Write-Section "Virtualization-based Security"
$dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
$vbsOk = $null -ne $dg -and $dg.VirtualizationBasedSecurityStatus -eq 2
Write-Host "  VBS running : $vbsOk"

Write-Section "Arm64 CHPE"
$isArm = (Get-CimInstance Win32_Processor | Select-Object -First 1).Architecture -eq 12
$chpeOk = $true
if ($isArm) {
    $mm = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -ErrorAction SilentlyContinue
    $chpeOk = [bool]($mm -and $mm.PSObject.Properties['HotPatchRestrictions'] -and $mm.HotPatchRestrictions -eq 1)
    Write-Host "  HotPatchRestrictions=1 : $chpeOk (the DisableCHPE CSP is the other way to set this)"
} else {
    Write-Host "  Not an Arm64 device"
}

if ($IncludeUpdateHistory) {
    Write-Section "Recent Update History"
    $searcher = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher()
    $count = $searcher.GetTotalHistoryCount()
    if ($count -gt 0) {
        $searcher.QueryHistory(0, [Math]::Min($count, 20)) |
            ForEach-Object { Write-Host "  $($_.Date.ToString('yyyy-MM-dd'))  $($_.Title)" }
    }
}

Write-Section "Summary"
Write-Host "  Windows 11 24H2 or later : $osOk"
Write-Host "  VBS running              : $vbsOk"
Write-Host "  CHPE requirement met     : $chpeOk"
Write-Host "`n  Also required (check in Intune / licensing): an eligible licence, the latest"
Write-Host "  baseline update, and a quality update policy with hotpatch set to Allow."
Write-Host "  Baseline months (restart): January, April, July, October."

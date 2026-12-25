<#
.SYNOPSIS
    Windows 10 - ESU and end-of-support status
.DESCRIPTION
    Reports edition and build, the end-of-support date that applies, ESU
    prerequisite updates, ESU MAK activation state, and the update source.
    Consumer ESU enrollment is not read here; check Settings > Update &
    Security > Windows Update.
.NOTES
    Version : 10.2.0
    Targets : Windows 10 22H2 and LTSC
    Safety  : Read-only. No modifications to system configuration.
    Data    : dates verified 2026-12-25
#>
#Requires -RunAsAdministrator
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'
$sep = '=' * 70
Write-Host "`n$sep`n ESU and End-of-Support Status`n$sep"

# --- Section 1: Edition and end of support ---
Write-Host "`n--- Section 1: Edition and End of Support ---"
$cv      = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$build   = [int]$cv.CurrentBuild
$edition = $cv.EditionID
Write-Host "Edition ID:     $edition"
Write-Host "Build:          $build.$($cv.UBR)"

$isLtsc = $edition -match 'EnterpriseS'   # EnterpriseS, EnterpriseSN, IoTEnterpriseS
if ($isLtsc -and $build -eq 17763) {
    $eol = [datetime]'2029-01-09'; $channel = 'LTSC 2019'
} elseif ($isLtsc -and $build -eq 19044) {
    $channel = 'LTSC 2021'
    $eol = if ($edition -like 'IoT*') { [datetime]'2032-01-13' } else { [datetime]'2027-01-12' }
} elseif ($build -ge 10240 -and $build -le 19045 -and -not $isLtsc) {
    $eol = [datetime]'2025-10-14'; $channel = 'General Availability (all editions)'
} else {
    $eol = $null; $channel = 'Not covered by this script'
}
Write-Host "Channel:        $channel"
if ($eol) {
    $days = ($eol - (Get-Date)).Days
    Write-Host "End of support: $($eol.ToString('yyyy-MM-dd')) ($days days from today)"
}
if ($channel -like 'General*') {
    Write-Host "Security updates after end of support require ESU."
    Write-Host "Consumer ESU ends 2027-10-12. Commercial ESU: up to three years, bought per year."
}

# --- Section 2: ESU prerequisites ---
Write-Host "`n--- Section 2: ESU Prerequisite Updates ---"
if ($build -eq 19045) {
    foreach ($kb in 'KB5066791', 'KB5072653') {
        $hit = Get-HotFix -Id $kb -ErrorAction SilentlyContinue
        Write-Host "$kb : $(if ($hit) { 'installed' } else { 'not listed (KB5066791 may be superseded by a later update)' })"
    }
} else {
    Write-Host "ESU applies to 22H2 (build 19045) only."
}

# --- Section 3: ESU MAK activation ---
Write-Host "`n--- Section 3: Commercial ESU Activation ---"
$esuIds = @{
    'f520e45e-7413-4a34-a497-d2765967d094' = 'Year 1'
    '1043add5-23b1-4afb-9a0f-64343c8f3f8d' = 'Year 2'
    '83d49986-add3-41d7-ba33-87c7bfb5c0fb' = 'Year 3'
}
$products = Get-CimInstance -ClassName SoftwareLicensingProduct -ErrorAction SilentlyContinue |
    Where-Object { $esuIds.ContainsKey([string]$_.ID) }
if ($products) {
    foreach ($p in $products) {
        $state = if ($p.LicenseStatus -eq 1) { 'Licensed' } else { "Not licensed (status $($p.LicenseStatus))" }
        Write-Host "ESU $($esuIds[[string]$p.ID]) : $state"
    }
} else {
    Write-Host "No ESU MAK license found (consumer and Azure/Windows 365 entitlements do not appear here)."
}

# --- Section 4: Update source ---
Write-Host "`n--- Section 4: Update Source ---"
$wu = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -ErrorAction SilentlyContinue
$au = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -ErrorAction SilentlyContinue
if ($au -and $au.PSObject.Properties['UseWUServer'] -and $au.UseWUServer -eq 1 -and
    $wu -and $wu.PSObject.Properties['WUServer']) {
    Write-Host "Update Source:  WSUS ($($wu.WUServer))"
} else {
    Write-Host "Update Source:  Windows Update (directly or policy-managed)"
}

Write-Host "`n$sep`n ESU Status Assessment Complete`n$sep"

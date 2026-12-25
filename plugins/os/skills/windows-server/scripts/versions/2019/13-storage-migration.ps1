<#
.SYNOPSIS
    Windows Server 2019 - Storage Migration Service Status
.DESCRIPTION
    Checks SMS feature and service state and the orchestrator's current
    migration state (Get-SmsState).
.NOTES
    Version : 2019.1.0
    Targets : Windows Server 2019+
    Safety  : Read-only. No modifications to system configuration.
    Sections:
        1. SMS Feature and Service Status
        2. Migration State
#>
#Requires -RunAsAdministrator
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'
$sep = '=' * 70
Write-Host "`n$sep`n Storage Migration Service Status - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`n$sep"

$feature = Get-WindowsFeature -Name SMS -ErrorAction SilentlyContinue
if (-not $feature -or -not $feature.Installed) {
    Write-Warning "Storage Migration Service not installed. Install: Install-WindowsFeature SMS -IncludeManagementTools"
    return
}

$svc = Get-Service -Name SMS -ErrorAction SilentlyContinue
[PSCustomObject]@{
    Feature = 'SMS'; Installed = $feature.Installed; ServiceStatus = $svc.Status; StartType = $svc.StartType
} | Format-List

Write-Host "--- Migration State ---"
try {
    Import-Module StorageMigrationService -ErrorAction Stop
    $state = Get-SmsState -ErrorAction Stop
    if ($state) { $state | Format-List * }
    else { Write-Host "No migration state returned." }
} catch { Write-Warning "Could not read SMS state: $_" }

Write-Host "`n$sep`n SMS Check Complete`n$sep"

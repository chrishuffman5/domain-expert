<#
.SYNOPSIS
    Windows Server 2025 - Delegated MSA (dMSA) Status
.DESCRIPTION
    Reports domain functional level, Windows Server 2025 domain
    controllers, dMSA and gMSA accounts, and service account health.
.NOTES
    Version : 2025.1.0
    Targets : Windows Server 2025 (needs at least one 2025 DC)
    Safety  : Read-only. No modifications to system configuration.
    Sections:
        1. Domain and Domain Controller Check
        2. dMSA Accounts
        3. gMSA Accounts
        4. Service Account Health
#>
#Requires -RunAsAdministrator
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Continue'
$sep = '=' * 70
Write-Host "`n$sep`n dMSA Status (Server 2025)`n$sep"

Write-Host "`n--- Section 1: Domain and Domain Controllers ---"
try {
    Import-Module ActiveDirectory -EA Stop
    $domain = Get-ADDomain
    Write-Host "Domain: $($domain.DNSRoot)"
    Write-Host "Domain Mode: $($domain.DomainMode)"
    $dc2025 = @(Get-ADDomainController -Filter * | Where-Object OperatingSystem -like '*2025*')
    Write-Host "Windows Server 2025 DCs: $($dc2025.Count) (dMSA needs at least one)"
    $forest = Get-ADForest
    Write-Host "Forest Mode: $($forest.ForestMode)"
} catch {
    Write-Warning "Active Directory module not available. This server may not be domain-joined or lacks RSAT."
    return
}

Write-Host "`n--- Section 2: dMSA Accounts ---"
try {
    $dmsas = Get-ADServiceAccount -Filter * -Properties DNSHostName, WhenCreated -EA Stop |
        Where-Object ObjectClass -eq 'msDS-DelegatedManagedServiceAccount'
    if ($dmsas) {
        $dmsas | Select-Object Name, DNSHostName, Enabled, WhenCreated | Format-Table -AutoSize
    } else { Write-Host "No dMSA accounts found." }
} catch { Write-Host "Cannot query dMSA accounts." }

Write-Host "--- Section 3: gMSA Accounts ---"
try {
    $gmsas = Get-ADServiceAccount -Filter { ObjectClass -eq 'msDS-GroupManagedServiceAccount' } -EA SilentlyContinue
    if ($gmsas) {
        Write-Host "gMSA accounts found (gMSAs cannot be migrated to dMSA):"
        $gmsas | Select-Object Name, DNSHostName, Enabled | Format-Table -AutoSize
    } else { Write-Host "No gMSA accounts found." }
} catch { Write-Host "Cannot query gMSA accounts." }

Write-Host "--- Section 4: Service Account Health ---"
try {
    $allMSA = Get-ADServiceAccount -Filter * -EA SilentlyContinue
    if ($allMSA) {
        foreach ($msa in $allMSA) {
            $testResult = Test-ADServiceAccount -Identity $msa.Name -EA SilentlyContinue
            Write-Host "  $($msa.Name): $(if($testResult){'OK'}else{'FAILED -- password retrieval issue'})"
        }
    }
} catch { Write-Host "Cannot test service accounts." }
Write-Host "`n$sep`n dMSA Check Complete`n$sep"

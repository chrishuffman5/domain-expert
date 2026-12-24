#Requires -Version 7.0
<#
.SYNOPSIS
    Read-only preflight for the Cloudflare CLI (cf).
.DESCRIPTION
    Reports which cf is on PATH, its version, Node.js support, where credentials
    would come from, targeting variables and the project's configuration type.
    Never prints a token value. Makes no Cloudflare API call unless -CheckAuth is set.
    Returns objects, so the result can be filtered or converted to JSON.
.PARAMETER Path
    Project directory to inspect. Default: current directory.
.PARAMETER CheckAuth
    Also run 'cf auth whoami', which contacts Cloudflare.
.EXAMPLE
    ./Test-CfReadiness.ps1 | Format-Table -Wrap
.EXAMPLE
    ./Test-CfReadiness.ps1 -CheckAuth | Where-Object Status -ne 'OK'
.NOTES
    Exit code 1 when any check has status FAIL.
    The signed-in case of -CheckAuth was not tested against a live account.
#>
[CmdletBinding()]
param(
    [string]$Path = (Get-Location).Path,
    [switch]$CheckAuth
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

$results = [System.Collections.Generic.List[object]]::new()
function Add-Check([string]$Check, [string]$Status, [string]$Detail) {
    $results.Add([pscustomobject]@{ Check = $Check; Status = $Status; Detail = $Detail })
}

$project = (Resolve-Path -LiteralPath $Path).Path
$oldTelemetry = $env:CF_SEND_TELEMETRY
$env:CF_SEND_TELEMETRY = 'false'
Push-Location -LiteralPath $project
try {
    # Which cf: Cloudflare's CLI and Cloud Foundry's CLI share the name.
    $cli = $null
    foreach ($name in 'cf', 'cloudflare') {
        $command = Get-Command $name -CommandType Application, ExternalScript -ErrorAction Ignore |
            Select-Object -First 1
        if (-not $command) { continue }
        $help = (& $command.Source --help 2>&1 | Out-String)
        if ($help -match 'The Cloudflare CLI') { $cli = $command.Source; break }
        Add-Check 'PATH' 'WARN' "$($command.Source) is not the Cloudflare CLI (possibly Cloud Foundry)"
    }
    if ($cli) {
        $version = (& $cli --version 2>$null | Select-Object -Last 1)
        Add-Check 'cf' 'OK' "$version at $cli"
    }
    else {
        Add-Check 'cf' 'FAIL' 'Cloudflare CLI not found. Install: npm install --global cf'
    }

    # Node.js: cf needs 22.19.0; hybrid post-quantum TLS needs 22.20.0 or 24.5.0.
    if (Get-Command node -CommandType Application -ErrorAction Ignore) {
        $nodeText = (& node --version).Trim()
        $node = [version](($nodeText -replace '^v', '') -replace '-.*$', '')
        $postQuantum = ($node.Major -eq 22 -and $node -ge [version]'22.20.0') -or $node -ge [version]'24.5.0'
        if ($node -lt [version]'22.19.0') {
            Add-Check 'Node.js' 'FAIL' "$nodeText is below 22.19.0"
        }
        elseif (-not $postQuantum) {
            Add-Check 'Node.js' 'WARN' "$nodeText runs cf, but has no default post-quantum key agreement"
        }
        else {
            Add-Check 'Node.js' 'OK' $nodeText
        }
    }
    else {
        Add-Check 'Node.js' 'FAIL' 'node not found on PATH'
    }

    # .env files that cf reads from the current directory. Names only, never values.
    $envNames = foreach ($file in '.env', '.env.local') {
        if (Test-Path -LiteralPath $file) {
            Select-String -LiteralPath $file -Pattern '^\s*(?:export\s+)?(CLOUDFLARE_[A-Z_]+)\s*=' |
                ForEach-Object { [pscustomobject]@{ File = $file; Name = $_.Matches[0].Groups[1].Value } }
        }
    }
    $tokenFiles = @($envNames | Where-Object Name -eq 'CLOUDFLARE_API_TOKEN' | ForEach-Object File)

    # Credential source, in cf's own order.
    if ($env:CLOUDFLARE_API_TOKEN) {
        Add-Check 'Credential' 'OK' 'CLOUDFLARE_API_TOKEN from the environment (overrides every profile)'
    }
    elseif ($tokenFiles.Count -gt 0) {
        Add-Check 'Credential' 'WARN' "CLOUDFLARE_API_TOKEN in $($tokenFiles -join ', ') (plaintext; overrides every profile)"
    }
    elseif ($env:CLOUDFLARE_AUTH_PROFILE) {
        Add-Check 'Credential' 'OK' "Profile '$($env:CLOUDFLARE_AUTH_PROFILE)' from CLOUDFLARE_AUTH_PROFILE"
    }
    else {
        Add-Check 'Credential' 'INFO' 'Directory-bound or default profile, if signed in'
    }

    foreach ($name in 'CLOUDFLARE_ACCOUNT_ID', 'CLOUDFLARE_ZONE_ID', 'CLOUDFLARE_API_BASE_URL', 'CLOUDFLARE_API_HEADERS') {
        $fromFile = @($envNames | Where-Object Name -eq $name | ForEach-Object File)
        # cf does not load the last two from .env files.
        if ($name -in 'CLOUDFLARE_API_BASE_URL', 'CLOUDFLARE_API_HEADERS') { $fromFile = @() }
        $isSet = [bool][Environment]::GetEnvironmentVariable($name)
        if (-not $isSet -and $fromFile.Count -eq 0) { continue }
        $source = $isSet ? 'environment' : ($fromFile -join ', ')
        $status = $name -in 'CLOUDFLARE_API_BASE_URL', 'CLOUDFLARE_API_HEADERS' ? 'WARN' : 'INFO'
        Add-Check $name $status "Set in $source"
    }

    # Project type decides whether cf or Wrangler runs dev, build and deploy.
    $hasConfig = Test-Path -LiteralPath 'cloudflare.config.ts'
    $wrangler = @('wrangler.jsonc', 'wrangler.json', 'wrangler.toml' | Where-Object { Test-Path -LiteralPath $_ })
    if ($hasConfig -and $wrangler.Count -gt 0) {
        Add-Check 'Project' 'INFO' "cloudflare.config.ts is used; $($wrangler -join ', ') is ignored by cf"
    }
    elseif ($hasConfig) {
        Add-Check 'Project' 'OK' 'cloudflare.config.ts'
    }
    elseif ($wrangler.Count -gt 0) {
        Add-Check 'Project' 'WARN' "Unmigrated ($($wrangler -join ', ')): use Wrangler for dev and deploy, or run cf migrate"
    }
    else {
        Add-Check 'Project' 'INFO' 'No project configuration here; resource commands work anywhere'
    }

    if ($hasConfig -and (Select-String -LiteralPath 'cloudflare.config.ts' -Pattern 'TODO\(@cloudflare\)' -Quiet)) {
        Add-Check 'Migration' 'FAIL' 'Unresolved TODO(@cloudflare) items in cloudflare.config.ts'
    }

    if ($CheckAuth -and $cli) {
        # whoami exits 0 even when signed out. 'authenticated' only means that a credential exists;
        # 'tokenValid' is true, false, or null when cf could not verify it.
        $who = @{}
        try { $who = (& $cli auth whoami --json 2>$null | Out-String | ConvertFrom-Json -AsHashtable) ?? @{} } catch { }
        if ($who['authenticated'] -eq $true -and $who['tokenValid'] -eq $true) {
            Add-Check 'Authentication' 'OK' 'cf auth whoami verified the credential'
        }
        elseif ($who['authenticated'] -eq $true -and $null -eq $who['tokenValid']) {
            Add-Check 'Authentication' 'WARN' 'A credential exists, but cf could not verify it (invalid token or no network)'
        }
        else {
            Add-Check 'Authentication' 'FAIL' 'Not signed in, or the token is disabled or expired'
        }
    }
}
finally {
    Pop-Location
    $env:CF_SEND_TELEMETRY = $oldTelemetry
}

$results
if ($results.Status -contains 'FAIL') { exit 1 }

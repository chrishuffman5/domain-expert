#Requires -Version 7.5
<#
.SYNOPSIS
    Build the reverse of a Cloudflare DNS batch (cf dns records bulk-apply).
.DESCRIPTION
    Reads the records saved before the change, the batch file and, for new records,
    the reply to the batch. Writes a batch that restores the old state as JSON.
    Works offline: it calls no API and changes nothing.
.PARAMETER Before
    JSON array from 'cf dns records list', all pages, saved before the change.
.PARAMETER Changes
    The batch file that was, or will be, applied.
.PARAMETER Result
    JSON reply to the batch. Needed when the batch has posts, to know the new IDs.
.EXAMPLE
    ./New-DnsRollbackBatch.ps1 -Before before.json -Changes changes.json -Result result.json > rollback.json
.NOTES
    Tested with sample data, not with a live zone. Review the output before you apply it.
    Stops with an error if a changed record is missing from the saved records.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Before,
    [Parameter(Mandatory)][string]$Changes,
    [string]$Result
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Read-Json([string]$Path) {
    # -NoEnumerate keeps an array with one record an array; -DateKind keeps dates as text.
    Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -AsHashtable -NoEnumerate -DateKind String
}

# Only fields that can be written. The API derives the rest, such as meta and proxiable.
function Get-WritableRecord($Record, [switch]$WithId) {
    $copy = [ordered]@{}
    if ($WithId) { $copy.id = $Record.id }
    foreach ($field in 'type', 'name', 'content', 'data', 'priority', 'ttl', 'proxied', 'private_routing', 'comment', 'tags', 'settings') {
        if (-not $Record.ContainsKey($field) -or $null -eq $Record[$field]) { continue }
        # Structured types such as SRV and CAA are written through data; content is only their text form.
        if ($field -eq 'content' -and $Record['data']) { continue }
        if ($field -eq 'proxied' -and $Record['proxiable'] -eq $false) { continue }
        $copy[$field] = $Record[$field]
    }
    $copy
}

$saved = @{}
foreach ($record in (Read-Json $Before)) { $saved[$record.id] = $record }
$batch = Read-Json $Changes

function Get-SavedRecord([string]$Id) {
    if (-not $saved.ContainsKey($Id)) { throw "Record $Id is not in '$Before'. Save all pages before the change." }
    $saved[$Id]
}

$rollback = [ordered]@{ deletes = @(); puts = @(); posts = @() }

if (@($batch['posts'] | Where-Object { $_ }).Count -gt 0) {
    if (-not $Result) { throw 'The batch creates records. Pass the reply of bulk-apply with -Result.' }
    $reply = Read-Json $Result
    if ($reply.ContainsKey('result')) { $reply = $reply.result }
    $created = @($reply['posts'] | Where-Object { $_ })
    if ($created.Count -ne @($batch.posts).Count) { throw "The reply lists $($created.Count) new records, the batch $(@($batch.posts).Count)." }
    # The reply lists new records in the order of the batch. A mismatch means the wrong reply file.
    for ($i = 0; $i -lt $created.Count; $i++) {
        $sent = @($batch.posts)[$i]; $got = $created[$i]
        $sameName = $sent.name -eq '@' -or $got.name -eq $sent.name -or $got.name -like "$($sent.name).*"
        if ($got.type -ne $sent.type -or -not $sameName) {
            throw "New record $($i + 1) is $($got.type) $($got.name) in the reply but $($sent.type) $($sent.name) in the batch."
        }
    }
    $rollback.deletes = @($created | ForEach-Object { [ordered]@{ id = $_.id } })
}
$changedIds = @($batch['patches']) + @($batch['puts']) | Where-Object { $_ } | ForEach-Object { $_.id } | Select-Object -Unique
$rollback.puts = @($changedIds | ForEach-Object { Get-WritableRecord (Get-SavedRecord $_) -WithId })
$rollback.posts = @($batch['deletes'] | Where-Object { $_ } | ForEach-Object { Get-WritableRecord (Get-SavedRecord $_.id) })

$rollback | ConvertTo-Json -Depth 20

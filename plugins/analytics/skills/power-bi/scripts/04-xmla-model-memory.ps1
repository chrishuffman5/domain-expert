# Purpose:        Query a Premium/Fabric workspace's semantic model over XMLA for column segment sizes per table (bytes; excludes dictionaries and hierarchies) - VertiPaq sizing without Desktop
# Applies to:     PPU, Embedded, and Fabric/Premium capacity workspaces (any F SKU) with the XMLA endpoint enabled (read)
# Read-only:      yes
# Inputs:         __WORKSPACE_NAME__ and __DATASET_NAME__ (the semantic model name)
# Prereqs:        Install-Module SqlServer (provides Invoke-ASCmd); account needs Build/Read on the model
# Interpretation: SegmentBytes ranks table data cost (use VertiPaq Analyzer for totals). One table dominating = column pruning target.
#                 If the connection fails with "endpoint not enabled", the capacity admin must set XMLA endpoint = Read.
# Next step:      the ssas skill's scripts/ 01-06 all work against this same endpoint for deeper diagnostics

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$workspace = '__WORKSPACE_NAME__'
$dataset   = '__DATASET_NAME__'

# DMVs do not support GROUP BY, so segments are summed client-side
$dmv = @'
SELECT DIMENSION_NAME, TABLE_ID, COLUMN_ID, USED_SIZE
FROM $SYSTEM.DISCOVER_STORAGE_TABLE_COLUMN_SEGMENTS
'@

[xml]$result = Invoke-ASCmd `
    -Server "powerbi://api.powerbi.com/v1.0/myorg/$workspace" `
    -Database $dataset `
    -Query $dmv

$result.return.root.row |
    Group-Object DIMENSION_NAME |
    ForEach-Object {
        [pscustomobject]@{
            Table        = $_.Name
            SegmentBytes = ($_.Group | ForEach-Object { [long]$_.USED_SIZE } | Measure-Object -Sum).Sum
        }
    } |
    Sort-Object SegmentBytes -Descending |
    Format-Table -AutoSize

#!/usr/bin/env bash
# ============================================================================
# HA Extension - Resource Health Check
#
# Purpose : Detailed resource status including failed actions, active
#           constraints, current placement, failure counts, and
#           orphaned/unmanaged resources.
# Version : 1.0.0
# Targets : SLE High Availability 15 and 16
# Safety  : Read-only. No modifications to cluster configuration.
#
# Sections:
#   1. All Resources (including stopped)
#   2. Failed Resource Actions
#   3. Active Constraints
#   4. Current Resource Placement
#   5. Resources with Failure Counts
#   6. Orphaned/Unmanaged Resources
# ============================================================================
set -euo pipefail

SEP="$(printf '=%.0s' {1..70})"

section() {
    echo ""
    echo "$SEP"
    echo "  $1"
    echo "$SEP"
}

echo "$SEP"
echo "  HA Resource Health Check - $(uname -n) - $(date '+%Y-%m-%d %H:%M:%S')"
echo "$SEP"

# ── All Resources ───────────────────────────────────────────────────────────
section "ALL RESOURCES (including stopped)"

crm_mon -1 -r -f -A 2>/dev/null | sed 's/^/  /' || {
    echo "  ERROR: Could not retrieve resource status"
    exit 1
}

# ── Failed Actions ──────────────────────────────────────────────────────────
section "FAILED RESOURCE ACTIONS"

failed=$(crm_mon -1 -r 2>/dev/null | awk '/Failed Resource Actions/,0' || true)
if [ -z "$failed" ] || grep -q "No failed" <<<"$failed"; then
    echo "  No failed resource actions"
else
    echo "$failed" | sed 's/^/  /'
fi

# ── Active Constraints ──────────────────────────────────────────────────────
section "ACTIVE CONSTRAINTS"

echo "  Location constraints:"
crm configure show 2>/dev/null | grep "^location" | sed 's/^/    /' || echo "    none"

echo ""
echo "  Colocation constraints:"
crm configure show 2>/dev/null | grep "^colocation" | sed 's/^/    /' || echo "    none"

echo ""
echo "  Order constraints:"
crm configure show 2>/dev/null | grep "^order" | sed 's/^/    /' || echo "    none"

# ── Current Placement ───────────────────────────────────────────────────────
section "CURRENT RESOURCE PLACEMENT"

crm_mon -1 2>/dev/null | grep -E "Started|Promoted|Unpromoted|Masters?|Slaves?|Stopped|FAILED" \
    | sed 's/^/  /' || echo "  No placement data"

# ── Failure Counts ──────────────────────────────────────────────────────────
section "RESOURCES WITH FAILURE COUNTS"

counts=$(crm_mon -1 -f 2>/dev/null | sed -n '/Migration Summary/,$p' || true)
if [ -n "$counts" ]; then
    sed 's/^/  /' <<<"$counts"
else
    echo "  No failure counts reported"
fi

# ── Orphaned/Unmanaged ──────────────────────────────────────────────────────
section "ORPHANED/UNMANAGED RESOURCES"

crm_mon -1 -r 2>/dev/null | grep -iE "unmanaged|orphan|\(removed\)" \
    | sed 's/^/  /' \
    || echo "  No unmanaged, orphaned or removed resources detected"

echo ""
echo "$SEP"
echo "  Generated: $(date '+%Y-%m-%d %H:%M:%S')"
echo "$SEP"

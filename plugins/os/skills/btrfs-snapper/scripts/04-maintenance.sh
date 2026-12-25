#!/usr/bin/env bash
# ============================================================================
# Btrfs/Snapper - Maintenance Status and Recommendations
#
# Purpose : Check Btrfs maintenance status including scrub history,
#           balance need assessment, timer health, snapshot cleanup
#           status, and provide actionable recommendations.
# Version : 1.0.0
# Targets : SLES 15 and 16 with Btrfs root filesystem
# Safety  : Read-only. No modifications to system configuration.
#
# Sections:
#   1. Scrub History
#   2. Balance Assessment
#   3. Maintenance Timers
#   4. Snapshot Cleanup Status
#   5. Device Health
#   6. Recommendations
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
echo "  Btrfs Maintenance Status - $(uname -n) - $(date '+%Y-%m-%d %H:%M:%S')"
echo "$SEP"

BTRFS_MOUNTS=$(findmnt -t btrfs -n -o TARGET 2>/dev/null | sort -u || true)

if [[ -z "$BTRFS_MOUNTS" ]]; then
    echo "  [ERROR] No Btrfs filesystems found"
    exit 1
fi

RECS=()

# ── Scrub History ────────────────────────────────────────────────────────────
section "SCRUB HISTORY"

for mp in $BTRFS_MOUNTS; do
    echo "  $mp:"
    SCRUB=$(btrfs scrub status "$mp" 2>/dev/null || true)
    echo "$SCRUB" | sed 's/^/    /'

    if grep -q "no stats available" <<<"$SCRUB"; then
        echo "  [WARN] Scrub has NEVER been run on $mp"
        RECS+=("Run initial scrub: btrfs scrub start $mp")
    elif grep -q "Error summary:" <<<"$SCRUB" && ! grep -q "no errors found" <<<"$SCRUB"; then
        echo "  [ERROR] Last scrub found errors on $mp"
        RECS+=("Investigate scrub errors on $mp: btrfs device stats $mp")
    elif grep -q "no errors found" <<<"$SCRUB"; then
        echo "  [OK]   Last scrub completed without errors"
    else
        echo "  [WARN] Could not determine scrub result"
    fi
    echo ""
done

# ── Balance Assessment ───────────────────────────────────────────────────────
section "BALANCE ASSESSMENT"

for mp in $BTRFS_MOUNTS; do
    echo "  $mp:"

    # Check if balance is currently running
    BAL_STATUS=$(btrfs balance status "$mp" 2>/dev/null || true)
    if grep -q "No balance" <<<"$BAL_STATUS"; then
        echo "    No balance currently running"
    else
        echo "    Balance in progress:"
        echo "$BAL_STATUS" | sed 's/^/      /'
    fi

    # Check metadata saturation
    META_LINE=$(btrfs filesystem df -b "$mp" 2>/dev/null | grep '^Metadata' || true)
    META_TOTAL=$(echo "$META_LINE" | sed -n 's/.*total=\([0-9]*\).*/\1/p')
    META_USED=$(echo "$META_LINE" | sed -n 's/.*used=\([0-9]*\).*/\1/p')
    if [[ -n "${META_USED:-}" && -n "${META_TOTAL:-}" && "${META_TOTAL:-0}" -gt 0 ]]; then
        PCT=$(( META_USED * 100 / META_TOTAL ))
        echo "    Metadata usage: ${PCT}%"
        if [[ "$PCT" -ge 80 ]]; then
            echo "    [WARN] Metadata near saturation"
            RECS+=("Balance metadata on $mp: btrfs balance start -musage=50 $mp")
        fi
    fi

    # Check unallocated space
    UNALLOC=$(btrfs filesystem usage "$mp" 2>/dev/null \
        | awk '/Device unallocated:/ {print $3}' || true)
    if [[ -n "$UNALLOC" ]]; then
        echo "    Unallocated space: $UNALLOC"
    fi

    echo ""
done

# ── Maintenance Timers ───────────────────────────────────────────────────────
section "MAINTENANCE TIMERS"

for timer in btrfs-scrub.timer btrfs-balance.timer btrfs-trim.timer \
             snapper-timeline.timer snapper-cleanup.timer; do
    status=$(systemctl is-active "$timer" 2>/dev/null || true)
    status=${status:-not-found}
    enabled=$(systemctl is-enabled "$timer" 2>/dev/null || true)
    if [[ "$status" == "active" ]]; then
        printf "  [OK]   %-42s active  enabled=%s\n" "$timer" "$enabled"
    elif [[ -z "$enabled" || "$enabled" == "not-found" ]]; then
        printf "  [--]   %-42s not installed\n" "$timer"
    else
        printf "  [WARN] %-42s %s  enabled=%s\n" "$timer" "$status" "$enabled"
        RECS+=("Enable timer: systemctl enable --now $timer")
    fi
done

# Check btrfsmaintenance config
echo ""
if [[ -f /etc/sysconfig/btrfsmaintenance ]]; then
    echo "  Btrfsmaintenance configuration:"
    grep -E "^BTRFS_(SCRUB|BALANCE|DEFRAG)_" /etc/sysconfig/btrfsmaintenance 2>/dev/null \
        | sed 's/^/    /'
else
    echo "  /etc/sysconfig/btrfsmaintenance not found"
fi

# ── Snapshot Cleanup Status ──────────────────────────────────────────────────
section "SNAPSHOT CLEANUP STATUS"

if command -v snapper &>/dev/null; then
    SNAP_TOTAL=$(snapper list 2>/dev/null | awk 'NR>2 && NF>1 {c++} END {print c+0}' || true)
    echo "  Total snapshots: $SNAP_TOTAL"

    if [[ "$SNAP_TOTAL" -gt 100 ]]; then
        echo "  [WARN] High snapshot count -- cleanup recommended"
        RECS+=("Run snapshot cleanup: snapper cleanup number && snapper cleanup timeline")
    elif [[ "$SNAP_TOTAL" -gt 50 ]]; then
        echo "  [INFO] Moderate snapshot count -- monitor disk space"
    else
        echo "  [OK]   Snapshot count within normal range"
    fi

    echo ""
    echo "  Last cleanup timer run:"
    journalctl -u snapper-cleanup.service --no-pager -n 3 2>/dev/null | sed 's/^/    /' \
        || echo "    No recent cleanup logs found"
else
    echo "  snapper not installed"
fi

# ── Device Health ────────────────────────────────────────────────────────────
section "DEVICE HEALTH SUMMARY"

for mp in $BTRFS_MOUNTS; do
    echo "  $mp:"
    STATS=$(btrfs device stats "$mp" 2>/dev/null || true)
    NON_ZERO=$(echo "$STATS" | grep -v " 0$" | grep -v "^$" || true)
    if [[ -z "$STATS" ]]; then
        echo "  [WARN] Could not read device stats (run as root)"
    elif [[ -n "$NON_ZERO" ]]; then
        echo "  [ERROR] Non-zero error counters:"
        echo "$NON_ZERO" | sed 's/^/    /'
        RECS+=("Investigate device errors on $mp: check dmesg and hardware logs")
    else
        echo "  [OK]   All device error counters are zero"
    fi
    echo ""
done

# ── Recommendations ──────────────────────────────────────────────────────────
section "MAINTENANCE RECOMMENDATIONS"

if [[ ${#RECS[@]} -eq 0 ]]; then
    echo "  No immediate maintenance actions required."
    echo "  System is in good maintenance health."
else
    echo "  ${#RECS[@]} recommendation(s):"
    echo ""
    for i in "${!RECS[@]}"; do
        echo "  $((i+1)). ${RECS[$i]}"
    done
fi

echo ""
echo "$SEP"
echo "  Generated: $(date '+%Y-%m-%d %H:%M:%S')"
echo "$SEP"

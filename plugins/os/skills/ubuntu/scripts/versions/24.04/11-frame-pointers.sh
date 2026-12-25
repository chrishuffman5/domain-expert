#!/usr/bin/env bash
# ============================================================================
# Ubuntu 24.04 - Frame Pointer Verification
#
# Purpose : Confirm the distribution frame-pointer build flag and test
#           perf/bpftrace profiling readiness.
# Version : 24.2.0
# Targets : Ubuntu 24.04+ LTS
# Safety  : Read-only. No modifications to system configuration.
#
# Sections:
#   1. Ubuntu Version
#   2. Distribution Build Flags
#   3. perf Profiling Readiness
#   4. bpftrace Readiness
# ============================================================================
# No 'set -e': a failing probe must not stop the report.
set -uo pipefail

PASS=0; WARN=0; FAIL=0
result() {
    local s=$1 m=$2
    printf "%-10s %s\n" "[$s]" "$m"
    case $s in
        PASS) PASS=$((PASS+1)) ;;
        WARN) WARN=$((WARN+1)) ;;
        FAIL) FAIL=$((FAIL+1)) ;;
    esac
}

echo "=== Frame Pointer Status (Ubuntu 24.04+) ==="
echo "Host: $(hostname) | Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo ""

# -- 1. Ubuntu release check -----------------------------------------------
echo "--- Ubuntu Version ---"
# shellcheck disable=SC1091
VERSION_ID=$(. /etc/os-release; echo "$VERSION_ID")
case "$VERSION_ID" in
    24.04|26.04|26.10) result PASS "Ubuntu $VERSION_ID: 64-bit packages are built with frame pointers" ;;
    *) result WARN "Ubuntu $VERSION_ID -- check the build flags below" ;;
esac

# -- 2. Archive build flags ------------------------------------------------
echo ""
echo "--- Distribution Build Flags ---"
if command -v dpkg-buildflags &>/dev/null; then
    if grep -q -- "-fno-omit-frame-pointer" <<<"$(dpkg-buildflags --get CFLAGS 2>/dev/null)"; then
        result PASS "dpkg-buildflags includes -fno-omit-frame-pointer"
    else
        result WARN "dpkg-buildflags does not include -fno-omit-frame-pointer on this arch/release"
    fi
else
    result WARN "dpkg-buildflags not installed (apt install dpkg-dev)"
fi

# -- 3. perf profiling readiness -------------------------------------------
echo ""
echo "--- perf Profiling Readiness ---"
if command -v perf &>/dev/null; then
    PERF_VER=$(perf --version 2>/dev/null | head -1)
    result PASS "perf available: $PERF_VER"

    if perf stat -e cycles,instructions true 2>/dev/null; then
        result PASS "perf stat functional (cycles/instructions)"
    else
        result WARN "perf stat restricted -- check /proc/sys/kernel/perf_event_paranoid"
        PARANOID=$(cat /proc/sys/kernel/perf_event_paranoid)
        echo "       perf_event_paranoid = $PARANOID (2=default, 1=allow user, -1=all)"
        echo "       Fix: sysctl -w kernel.perf_event_paranoid=1"
    fi
else
    result WARN "perf not installed -- install with: apt install linux-tools-$(uname -r) (26.04: linux-perf)"
fi

# -- 4. bpftrace readiness -------------------------------------------------
echo ""
echo "--- bpftrace Readiness ---"
if command -v bpftrace &>/dev/null; then
    BPF_VER=$(bpftrace --version 2>/dev/null | head -1)
    result PASS "bpftrace available: $BPF_VER"
else
    result WARN "bpftrace not installed -- install with: apt install bpftrace"
fi

echo ""
echo "=== Summary: PASS=$PASS  WARN=$WARN  FAIL=$FAIL ==="
echo ""
echo "Quick profiling commands (with frame pointers, no DWARF needed):"
echo "  perf top -g                          # live CPU flame data"
echo "  perf record -g -p <pid> -- sleep 10  # record call graphs"
echo "  perf report -g graph --no-children   # view call tree"
echo "  bpftrace -e 'profile:hz:99 { @[ustack()] = count(); }'"

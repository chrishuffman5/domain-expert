#!/usr/bin/env bash
# ============================================================================
# Rocky/AlmaLinux v9 - ELevate Status and Upgrade Path Assessment
# Usage   : 10-elevate-status.sh [--run-preupgrade]
#
# Purpose : Check ELevate tooling on EL9 for the 9 to 10 path and summarize
#           the leapp report.
# Version : 1.0.0
# Targets : Rocky Linux 9 / AlmaLinux 9
# Safety  : Read-only by default. --run-preupgrade runs "leapp preupgrade",
#           which installs nothing on the OS but writes logs, reports and
#           temporary upgrade data.
#
# Sections:
#   1. Distro Identification
#   2. ELevate Repo Availability
#   3. leapp Package Status
#   4. EL10 Upgrade Data Check
#   5. leapp Pre-Upgrade Assessment
#   6. Disk Space Check
# ============================================================================
set -euo pipefail

PASS=0
WARN=0
INFO_COUNT=0

pass()  { echo "[PASS] $*"; PASS=$((PASS+1)); }
warn()  { echo "[WARN] $*"; WARN=$((WARN+1)); }
info()  { echo "[INFO] $*"; INFO_COUNT=$((INFO_COUNT+1)); }
fail()  { echo "[FAIL] $*"; }

echo "=== ELevate / Upgrade Path Status Check ==="
echo "Date: $(date)"
echo ""

# --- Distro identification ---
info "Distro identification"
if [ -f /etc/almalinux-release ]; then
    cat /etc/almalinux-release
    DISTRO="almalinux"
elif [ -f /etc/rocky-release ]; then
    cat /etc/rocky-release
    DISTRO="rocky"
else
    fail "Cannot identify distro as AlmaLinux or Rocky Linux"
    exit 1
fi

MAJOR_VER=$(rpm -E '%{rhel}')
info "RHEL compatibility level: $MAJOR_VER"

if [ "$MAJOR_VER" != "9" ]; then
    fail "This script is for EL9 systems only. Detected: EL$MAJOR_VER"
    exit 1
fi

# --- ELevate repo availability ---
echo ""
info "Checking ELevate repo availability..."
if dnf repolist all 2>/dev/null | grep "elevate" >/dev/null; then
    pass "ELevate repo is configured"
else
    warn "ELevate repo not found"
    if [ "$DISTRO" = "almalinux" ]; then
        info "To add ELevate repo for AlmaLinux 9:"
        info "  dnf install -y http://repo.almalinux.org/elevate/elevate-release-latest-el9.noarch.rpm"
    elif [ "$DISTRO" = "rocky" ]; then
        warn "Rocky Linux does not support major upgrades; ELevate has no Rocky target"
        info "Recommended: Deploy fresh Rocky 10 and migrate workloads"
    fi
fi

# --- leapp availability ---
echo ""
info "Checking leapp-upgrade package availability..."
LEAPP_PKG=$(rpm -q --whatprovides leapp-upgrade 2>/dev/null) && LEAPP_INSTALLED=true || LEAPP_INSTALLED=false
if [ "$LEAPP_INSTALLED" = "true" ]; then
    pass "leapp-upgrade installed: $LEAPP_PKG"
else
    warn "leapp-upgrade not installed"
    if [ "$DISTRO" = "almalinux" ]; then
        info "Install with: dnf install -y leapp-upgrade leapp-data-almalinux"
    fi
fi

# --- EL10 target data ---
echo ""
info "Checking for EL10 target data..."
DATA_PKGS=$(rpm -qa 'leapp-data-*')
if [ -n "$DATA_PKGS" ]; then
    pass "Target data installed: $DATA_PKGS"
else
    warn "No leapp-data package (leapp-data-almalinux, or -x86_64_v2 for v2-only CPUs)"
fi

# --- leapp preupgrade ---
echo ""
if [ "$LEAPP_INSTALLED" = "true" ] || [ -f /var/log/leapp/leapp-report.txt ]; then
    if [ "${1:-}" = "--run-preupgrade" ] && [ "$LEAPP_INSTALLED" = "true" ]; then
        info "Running leapp preupgrade (may take several minutes)..."
        if leapp preupgrade 2>&1; then
            pass "leapp preupgrade completed"
        else
            warn "leapp preupgrade reported issues"
        fi
    else
        info "Reading the existing report (use --run-preupgrade to generate one)"
    fi
    echo ""
    info "Preupgrade report summary:"
    if [ -f /var/log/leapp/leapp-report.txt ]; then
        INHIBITORS=$(grep -c "^Risk Factor:.*inhibitor" /var/log/leapp/leapp-report.txt || true)
        HIGH_RISK=$(grep -c "^Risk Factor: high" /var/log/leapp/leapp-report.txt || true)
        echo "  Inhibitors (upgrade blockers): $INHIBITORS"
        echo "  High risk items: $HIGH_RISK"
        if [ "$INHIBITORS" -gt 0 ]; then
            warn "$INHIBITORS upgrade inhibitors found — must be resolved before upgrade"
            warn "Full report: /var/log/leapp/leapp-report.txt"
        else
            pass "No upgrade inhibitors found"
        fi
    else
        warn "/var/log/leapp/leapp-report.txt not found"
    fi
else
    info "leapp not installed and no report present"
fi

# --- Disk space ---
echo ""
info "Checking disk space for upgrade..."
VAR_FREE=$(df /var --output=avail -BG | tail -1 | tr -d 'G ')
ROOT_FREE=$(df / --output=avail -BG | tail -1 | tr -d 'G ')
info "/var free: ${VAR_FREE}G"
info "/ free: ${ROOT_FREE}G"
if [ "$VAR_FREE" -lt 2 ]; then
    warn "/var has less than 2GB free — leapp upgrade may fail"
else
    pass "/var has sufficient space (${VAR_FREE}G)"
fi
if [ "$ROOT_FREE" -lt 3 ]; then
    warn "/ has less than 3GB free — upgrade may fail"
else
    pass "/ has sufficient space (${ROOT_FREE}G)"
fi

# --- Summary ---
echo ""
echo "=== Summary ==="
echo "PASS: $PASS | WARN: $WARN"
if [ "$DISTRO" = "rocky" ]; then
    echo ""
    echo "NOTE: Rocky Linux does not support in-place 9->10 upgrades."
    echo "Recommended: Deploy a fresh Rocky 10 instance and migrate workloads."
fi

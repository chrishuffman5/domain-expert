#!/usr/bin/env bash
# ============================================================================
# Rocky Linux / AlmaLinux - RHEL Compatibility Audit
#
# Purpose : RHEL ABI compatibility check, package signature verification,
#           kernel module compatibility, third-party repo conflict detection.
# Version : 1.0.0
# Targets : Rocky Linux 8+ / AlmaLinux 8+
# Safety  : Read-only. No modifications to system configuration.
#
# Sections:
#   1. Distro Compatibility Fingerprint
#   2. Package Signature Audit
#   3. Kernel and Module Compatibility
#   4. Third-Party Repo Conflict Detection
#   5. ABI and Binary Compatibility Summary
# ============================================================================
set -euo pipefail

SEP="$(printf '=%.0s' {1..70})"
section() { echo ""; echo "$SEP"; echo "  $1"; echo "$SEP"; }
pass() { echo "  [PASS] $1"; }
warn() { echo "  [WARN] $1"; }
fail() { echo "  [FAIL] $1"; }

# -- Section 1: Distro Compatibility Fingerprint ---------------------------
section "SECTION 1 - Distro Compatibility Fingerprint"

source /etc/os-release 2>/dev/null || true
echo "  Distro       : ${NAME:-unknown}"
echo "  Version      : ${VERSION_ID:-unknown}"
echo "  Platform     : ${PLATFORM_ID:-unknown}"
echo "  ID           : ${ID:-unknown}"
echo "  ID_LIKE      : ${ID_LIKE:-unknown}"
echo ""

[[ "${ID_LIKE:-}" == *rhel* ]] && \
    pass "ID_LIKE contains 'rhel' — RHEL ecosystem compatible" || \
    warn "ID_LIKE does not contain 'rhel': ${ID_LIKE:-empty}"

PLAT="${PLATFORM_ID:-}"
[[ "$PLAT" =~ platform:el[0-9]+ ]] && \
    pass "PLATFORM_ID is EL-format: $PLAT" || \
    fail "Unexpected PLATFORM_ID: $PLAT"

[[ -f /etc/redhat-release ]] && \
    pass "redhat-release present: $(cat /etc/redhat-release)" || \
    fail "/etc/redhat-release missing — RHEL compatibility broken"

echo ""
echo "  Rocky/Alma Model:"
case "${ID:-unknown}" in
    rocky)     echo "  Compatibility Mode: Bug-for-bug with RHEL" ;;
    almalinux) echo "  Compatibility Mode: ABI Compatible (may include independent fixes)" ;;
    *)         echo "  Compatibility Mode: Unknown (ID=${ID:-unknown})" ;;
esac

# -- Section 2: Package Signature Audit ------------------------------------
section "SECTION 2 - Package Signature Audit"

echo "  Checking for unsigned packages..."
# Signature may be in the header tags only (Rocky leaves SIGPGP empty)
UNSIGNED=$(rpm -qa --qf '%{NAME} %{RSAHEADER} %{DSAHEADER} %{SIGPGP}\n' 2>/dev/null |
    awk '$1!="gpg-pubkey" && $2=="(none)" && $3=="(none)" && $4=="(none)" {print $1}')
if [[ -z "$UNSIGNED" ]]; then
    pass "All installed packages are signed"
else
    UNSIGNED_COUNT=$(echo "$UNSIGNED" | wc -l)
    warn "$UNSIGNED_COUNT unsigned package(s) found:"
    echo "$UNSIGNED" | head -20 | sed 's/^/    /'
fi

echo ""
echo "  Packages not packaged by the distro (by VENDOR tag):"
DISTRO_KEY_PATTERN=""
case "${ID:-unknown}" in
    rocky)     DISTRO_KEY_PATTERN="Rocky" ;;
    almalinux) DISTRO_KEY_PATTERN="AlmaLinux|CloudLinux" ;;
esac

if [[ -n "$DISTRO_KEY_PATTERN" ]]; then
    THIRD_PARTY=$(rpm -qa --qf '%{NAME}\t%{VENDOR}\n' 2>/dev/null | \
        awk -v p="$DISTRO_KEY_PATTERN" '$0 !~ p && $1!="gpg-pubkey" && n++<20')
    [[ -n "$THIRD_PARTY" ]] && echo "$THIRD_PARTY" | sed 's/^/  /' || \
        echo "  All packages carry the distro VENDOR tag"
fi

# -- Section 3: Kernel and Module Compatibility ----------------------------
section "SECTION 3 - Kernel and Module Compatibility"

echo "  Running Kernel   : $(uname -r)"
echo "  Installed Kernels:"
rpm -qa 'kernel*' 2>/dev/null | grep -E '^kernel(-rt)?-core-' | sed 's/^/  /' || echo "  none (container?)"

echo ""
echo "  Kernel Variant:"
[[ "$(uname -r)" == *rt.* || "$(uname -r)" == *+rt ]] && echo "  Variant: Real-time (kernel-rt)" || \
    echo "  Variant: Standard"

echo ""
echo "  Loaded Third-Party Kernel Modules:"
if [[ -d /sys/module ]]; then
    UNSIGNED_MODS=$(cat /proc/modules 2>/dev/null | \
        awk '$NF ~ /\(OE\)/ || $NF ~ /\(O\)/{print $1}' || true)
    [[ -n "$UNSIGNED_MODS" ]] && {
        warn "Out-of-tree or unsigned kernel modules loaded:"
        echo "$UNSIGNED_MODS" | sed 's/^/    /'
    } || pass "No out-of-tree kernel modules detected"
fi

echo ""
echo "  kABI Stablelist Package:"
rpm -qa 'kernel-abi-*lists' | grep . || \
    echo "  kernel-abi-stablelists: not installed"

echo ""
echo "  kmod Packages (third-party driver modules):"
rpm -qa 'kmod-*' 2>/dev/null | sort | sed 's/^/  /'

# -- Section 4: Third-Party Repo Conflict Detection ------------------------
section "SECTION 4 - Third-Party Repo Conflict Detection"

echo "  Checking for potential repo conflicts..."
echo ""

PRIORITY_REPOS=$(grep -l '^priority=' /etc/yum.repos.d/*.repo 2>/dev/null || true)
[[ -n "$PRIORITY_REPOS" ]] && {
    echo "  Repos with priority set (conflict management active):"
    for f in $PRIORITY_REPOS; do
        echo "    $(basename "$f"): $(grep '^priority=' "$f" | tr '\n' ' ')"
    done
} || echo "  No priority settings found in repo files"

echo ""
echo "  DNF Extras (packages installed but not in any enabled repo):"
EXTRAS=$(dnf -q list extras 2>/dev/null | grep -v '^Extra Packages' || true)
echo "  $(printf '%s' "$EXTRAS" | grep -c . || true) package(s) installed outside enabled repos"
printf '%s\n' "$EXTRAS" | awk 'NR<=10 {print "  " $0}'

# -- Section 5: ABI and Binary Compatibility Summary -----------------------
section "SECTION 5 - ABI and Binary Compatibility Summary"

echo "  Compatibility Model for ${NAME:-this distro}:"
case "${ID:-unknown}" in
    rocky)
        echo "  Type    : Bug-for-bug compatible with RHEL ${VERSION_ID:-unknown}"
        echo "  Policy  : Follows RHEL; opt-in security repo for urgent hotfixes"
        echo "  Source  : Upstream sources imported with srpmproc"
        echo "  Build   : Peridot (open-source, RESF)"
        ;;
    almalinux)
        echo "  Type    : ABI Compatible — applications run without recompilation"
        echo "  Policy  : May include fixes ahead of RHEL release cycle"
        echo "  Source  : RHEL and CentOS Stream sources"
        echo "  Build   : ALBS (AlmaLinux Build System)"
        ;;
    *)
        warn "Unknown distro ${ID:-unknown} — cannot determine compatibility model"
        ;;
esac

echo ""
echo "  RHEL Compatibility Indicators:"
rpm -q redhat-release &>/dev/null && warn "redhat-release installed (unusual on Rocky/Alma)" || \
    pass "redhat-release absent (expected)"

rpm -q rocky-release &>/dev/null   && pass "rocky-release present" || true
rpm -q almalinux-release &>/dev/null && pass "almalinux-release present" || true

echo ""
echo "  RHEL Application Compatibility:"
v="${VERSION_ID:-}"
echo "  Software built for RHEL ${v%%.*} should run; RHEL ISV certification does not transfer."
case "${ID:-unknown}" in
    rocky) echo "  Rocky targets bug-for-bug behavior; confirm support with the ISV." ;;
    almalinux) echo "  AlmaLinux ABI: application interfaces preserved; some bugs may be fixed." ;;
esac

echo ""
echo "$SEP"
echo "  Compatibility audit complete"
echo "$SEP"

#!/usr/bin/env bash
# ============================================================================
# Ubuntu 24.04 - TPM-Backed FDE Status
#
# Purpose : Check the prerequisites and indicators of Ubuntu Desktop TPM-backed
#           FDE, which snapd manages (not systemd-cryptenroll). Never prints keys.
# Version : 24.2.0
# Targets : Ubuntu Desktop 24.04 and 26.04 LTS
# Safety  : Read-only. No modifications to system configuration.
#
# Sections:
#   1. TPM Hardware
#   2. Secure Boot
#   3. LUKS Volumes
#   4. snapd-managed FDE indicators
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

echo "=== TPM-Backed FDE Status ==="
echo "Host: $(hostname) | Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo ""

echo "--- TPM Hardware ---"
if [[ -e /dev/tpm0 || -e /dev/tpmrm0 ]]; then
    result PASS "TPM device present"
else
    result FAIL "No TPM device found -- TPM-backed FDE requires TPM 2.0"
fi

echo ""
echo "--- Secure Boot ---"
SB_STATUS=$(mokutil --sb-state 2>/dev/null || echo "unknown (is mokutil installed?)")
if grep -qi "SecureBoot enabled" <<<"$SB_STATUS"; then
    result PASS "Secure Boot enabled"
else
    result WARN "Secure Boot: $SB_STATUS"
fi

echo ""
echo "--- LUKS Volumes ---"
LUKS_PARTS=$(lsblk -rpn -o NAME,FSTYPE 2>/dev/null | awk '$2=="crypto_LUKS"{print $1}')
if [[ -n "$LUKS_PARTS" ]]; then
    result PASS "LUKS volume(s): $(echo "$LUKS_PARTS" | tr '\n' ' ')"
else
    result WARN "No LUKS volume found"
fi

echo ""
echo "--- snapd-managed FDE ---"
if command -v snap &>/dev/null && snap list pc-kernel &>/dev/null; then
    result PASS "Kernel is a snap (pc-kernel), as used by TPM-backed FDE"
else
    result WARN "No pc-kernel snap -- this is not a standard TPM-backed FDE install"
fi

echo ""
echo "Recovery key (run yourself; do not log the output):"
echo "  24.04:  sudo snap recovery --show-keys"
echo "  26.04:  snap-tpmctl list-recovery-keys   (snap install snap-tpmctl), or Security Center"
echo ""
echo "=== Summary: PASS=$PASS  WARN=$WARN  FAIL=$FAIL ==="

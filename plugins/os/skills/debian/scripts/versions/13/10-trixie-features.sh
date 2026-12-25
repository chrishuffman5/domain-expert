#!/usr/bin/env bash
# ============================================================================
# Debian 13 Trixie - New Feature Verification
#
# Purpose : Verify APT 3.0, deb822 sources, /tmp tmpfs, time_t ABI, cgroup v2,
#           architecture support and session type after install or upgrade.
# Version : 1.0.0
# Targets : Debian 13 (Trixie) systems
# Safety  : Read-only. No modifications to system configuration.
#
# Sections:
#   1. Debian Version Verification
#   2. APT 3.0 Verification
#   3. 64-bit time_t ABI Transition
#   4. cgroup v2 Status
#   5. RISC-V 64-bit Architecture
#   6. Wayland Session Status
#   7. Feature Summary
# ============================================================================
set -euo pipefail

SCRIPT_VERSION="1.0.0"
REPORT_FILE="/tmp/debian13-trixie-features-$(date +%Y%m%d).txt"

RED='\033[0;31m'; YELLOW='\033[1;33m'; GREEN='\033[0;32m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

log()  { echo -e "${CYAN}[INFO]${RESET}  $*" | tee -a "$REPORT_FILE"; }
warn() { echo -e "${YELLOW}[WARN]${RESET}  $*" | tee -a "$REPORT_FILE"; }
fail() { echo -e "${RED}[FAIL]${RESET}  $*" | tee -a "$REPORT_FILE"; }
ok()   { echo -e "${GREEN}[OK]${RESET}    $*" | tee -a "$REPORT_FILE"; }

header() {
    echo -e "${BOLD}" | tee -a "$REPORT_FILE"
    echo "============================================================" | tee -a "$REPORT_FILE"
    echo "  Debian 13 Trixie — Feature Verification v${SCRIPT_VERSION}" | tee -a "$REPORT_FILE"
    echo "  Generated: $(date '+%Y-%m-%d %H:%M:%S')" | tee -a "$REPORT_FILE"
    echo "  Host:      $(hostname -f 2>/dev/null || hostname)" | tee -a "$REPORT_FILE"
    echo "============================================================" | tee -a "$REPORT_FILE"
    echo -e "${RESET}" | tee -a "$REPORT_FILE"
}

# -- Section 1: Version Verification --------------------------------------
check_version() {
    log "=== Section 1: Debian Version Verification ==="
    local codename
    codename=$(grep VERSION_CODENAME /etc/os-release 2>/dev/null | cut -d= -f2 || echo "unknown")
    log "Codename: $codename"
    if [[ "$codename" != "trixie" ]]; then
        warn "This system is NOT Trixie (found: $codename)."
    else
        ok "Confirmed Debian 13 Trixie"
    fi
    local kver kver_major kver_minor
    kver=$(uname -r)
    log "Kernel: $kver"
    kver_major=$(echo "$kver" | cut -d. -f1)
    kver_minor=$(echo "$kver" | cut -d. -f2)
    if [[ "$kver_major" -gt 6 ]] || { [[ "$kver_major" -eq 6 ]] && [[ "$kver_minor" -ge 12 ]]; }; then
        ok "Kernel 6.12+ confirmed (Trixie LTS kernel)"
    else
        warn "Kernel $kver is older than 6.12."
    fi
}

# -- Section 2: APT 3.0 Verification --------------------------------------
check_apt3() {
    log ""
    log "=== Section 2: APT 3.0 Verification (Trixie) ==="
    if ! command -v apt &>/dev/null; then
        fail "apt not found."
        return
    fi
    local apt_ver apt_major
    apt_ver=$(apt --version | head -1 | awk '{print $2}')
    log "APT version: $apt_ver"
    apt_major=$(echo "$apt_ver" | cut -d. -f1)
    if [[ "$apt_major" -ge 3 ]]; then
        ok "APT 3.0+ confirmed"
    else
        fail "APT version is $apt_ver — expected 3.x for Trixie"
    fi
    local legacy
    legacy=$(grep -hsE '^[[:space:]]*deb(-src)? ' /etc/apt/sources.list /etc/apt/sources.list.d/*.list || true)
    if [[ -n "$legacy" ]]; then
        warn "One-line-style sources present; convert with: apt modernize-sources"
    else
        ok "No one-line-style sources (deb822 only)"
    fi
    local tmp_fs
    tmp_fs=$(findmnt -n -o FSTYPE /tmp 2>/dev/null || true)
    log "/tmp filesystem: ${tmp_fs:-not a separate mount}"
}

# -- Section 3: 64-bit time_t ABI Transition ------------------------------
check_time_t() {
    log ""
    log "=== Section 3: 64-bit time_t ABI Transition (Trixie) ==="
    local arch
    arch=$(dpkg --print-architecture)
    log "Architecture: $arch"
    case "$arch" in
        i386)
            warn "i386 keeps 32-bit time_t and is not an installable trixie architecture."
            ;;
        *)
            ok "$arch uses 64-bit time_t in trixie."
            if [[ "$arch" == armhf || "$arch" == armel ]]; then
                log "Rebuild third-party binaries built against bookworm libraries."
            fi
            ;;
    esac
}

# -- Section 4: cgroup v2 Status ------------------------------------------
check_cgroup_v2() {
    log ""
    log "=== Section 4: cgroup v2 Status ==="
    if mount | grep -q "type cgroup2"; then
        ok "cgroup v2 (unified hierarchy) is mounted"
    else
        fail "cgroup v2 not mounted."
    fi
    local cgroup_v1_count
    cgroup_v1_count=$(mount | grep -c "type cgroup " || true)
    if [[ "$cgroup_v1_count" -gt 0 ]]; then
        warn "cgroup v1 also mounted (hybrid mode). Full v2 preferred."
    else
        ok "Pure cgroup v2 environment"
    fi
    log "Active LSMs: $(cat /sys/kernel/security/lsm 2>/dev/null || echo unknown)"
}

# -- Section 5: RISC-V 64 Detection ---------------------------------------
check_riscv() {
    log ""
    log "=== Section 5: RISC-V 64-bit Architecture (First Official in Trixie) ==="
    local arch
    arch=$(uname -m)
    log "System architecture: $arch"
    if [[ "$arch" == "riscv64" ]]; then
        ok "Running on RISC-V 64-bit hardware!"
        ok "First Debian stable release with official riscv64 support."
        if [[ -f /proc/cpuinfo ]]; then
            local isa
            isa=$(grep -m1 "isa" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | xargs || echo "unknown")
            log "ISA extensions: $isa"
        fi
    else
        log "Not running on RISC-V ($arch)."
        log "  Trixie is the first official Debian release for riscv64."
    fi
    if command -v qemu-riscv64-static &>/dev/null; then
        ok "qemu-riscv64-static available for RISC-V emulation"
    fi
}

# -- Section 6: Wayland Session Status ------------------------------------
check_wayland() {
    log ""
    log "=== Section 6: Wayland Session Status  ==="
    local session_type="${XDG_SESSION_TYPE:-unknown}"
    log "Current session type: $session_type"
    if [[ "$session_type" == "wayland" ]]; then
        ok "Running in a Wayland session"
    elif [[ "$session_type" == "x11" ]]; then
        log "Running in an X11 session."
    else
        log "Session type unknown (likely SSH or headless)."
    fi
    if command -v plasmashell &>/dev/null; then
        local plasma_ver
        plasma_ver=$(plasmashell --version 2>/dev/null | awk '{print $2}' || echo "unknown")
        log "KDE Plasma version: $plasma_ver"
    fi
    if command -v gnome-shell &>/dev/null; then
        local gnome_ver
        gnome_ver=$(gnome-shell --version 2>/dev/null | awk '{print $3}' || echo "unknown")
        log "GNOME Shell version: $gnome_ver"
    fi
    if command -v podman &>/dev/null; then
        log "Podman: $(podman --version | awk '{print $3}')"
    fi
}

# -- Section 7: Summary ---------------------------------------------------
print_summary() {
    log ""
    log "=== Section 7: Trixie Feature Summary ==="
    log ""
    log "Trixie changes: APT 3.0, deb822 sources, tmpfs /tmp, 64-bit time_t"
    log "(not i386), riscv64 official, no i386 installer, OpenSSH 10.0 without DSA."
    log ""
    log "Report saved to: $REPORT_FILE"
}

main() {
    : > "$REPORT_FILE"
    header
    check_version
    check_apt3
    check_time_t
    check_cgroup_v2
    check_riscv
    check_wayland
    print_summary
}

main "$@"

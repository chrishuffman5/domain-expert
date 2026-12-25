#!/usr/bin/env bash
# ============================================================================
# macOS Platform SSO - Authentication Policy Audit (Sequoia+)
#
# Version : 1.1.0
# Targets : macOS 14+ (Sonoma and later); policy checks require macOS 15+
# Safety  : Read-only. No modifications to system configuration.
#
# Checks: OS version, Extensible SSO profile keys, FileVault/Login/Unlock
#         policies, grace periods, access key and OpenID keys, FileVault status
# Note   : Run with sudo to see device profiles. Declarative (macOS 27+)
#          configurations are not listed by profiles; use app-sso platform -s.
# ============================================================================
set -euo pipefail

BOLD=$(tput bold 2>/dev/null || echo "")
RESET=$(tput sgr0 2>/dev/null || echo "")
GREEN=$(tput setaf 2 2>/dev/null || echo "")
YELLOW=$(tput setaf 3 2>/dev/null || echo "")
RED=$(tput setaf 1 2>/dev/null || echo "")
CYAN=$(tput setaf 6 2>/dev/null || echo "")

header() { echo; echo "${BOLD}${CYAN}=== $1 ===${RESET}"; echo; }
ok()     { echo "  ${GREEN}[OK]${RESET}    $1"; }
warn()   { echo "  ${YELLOW}[WARN]${RESET}  $1"; }
fail()   { echo "  ${RED}[FAIL]${RESET}  $1"; }
info()   { echo "  [INFO]  $1"; }

# -- 0. Version Check -----------------------------------------------------------
check_os_version() {
  header "macOS Version"

  local macos_version major
  macos_version=$(sw_vers -productVersion)
  major=${macos_version%%.*}
  info "macOS version: $macos_version"

  if (( major >= 27 )); then
    ok "Policies, Setup Assistant registration, OpenID and the declaration are available"
  elif (( major >= 26 )); then
    ok "Policies, Setup Assistant registration and Tap to Login are available; no OpenID"
  elif (( major >= 15 )); then
    ok "Login, unlock and FileVault policies are available"
  elif (( major >= 13 )); then
    warn "Platform SSO without authentication policies (need macOS 15+)"
  else
    fail "Platform SSO needs macOS 13+"
    exit 0
  fi
}

# -- 1. Profile keys ------------------------------------------------------------
# Prints a key and, for arrays or dictionaries, the lines that follow it.
show_key() {
  local profile_text="$1" key="$2" match
  match=$(grep -w -A6 -e "$key" <<<"$profile_text" || true)
  if [[ -n "$match" ]]; then
    ok "$key is set:"
    while read -r line; do
      info "  $line"
      [[ "$line" == *";"* ]] && break
    done <<<"$match"
  else
    info "$key: not set"
  fi
}

audit_profile() {
  header "Extensible SSO Profile"

  local text
  text=$(profiles show -type configuration 2>/dev/null || true)
  if [[ "$text" != *com.apple.extensiblesso* ]]; then
    warn "No com.apple.extensiblesso payload visible (run with sudo; or declarative delivery)"
    return
  fi

  local key
  for key in ExtensionIdentifier TeamIdentifier Type AuthenticationMethod UseSharedDeviceKeys \
             FileVaultPolicy LoginPolicy UnlockPolicy OfflineGracePeriod \
             AuthenticationGracePeriod NonPlatformSSOAccounts EnableRegistrationDuringSetup \
             NewUserAuthenticationMethods AccessKeyReaderGroupIdentifier WebLoginURLAllowList; do
    show_key "$text" "$key"
  done

  if [[ "$text" == *RequireAuthentication* && "$text" != *AllowOfflineGracePeriod* ]]; then
    warn "RequireAuthentication without AllowOfflineGracePeriod: offline access is denied"
  fi
}

# -- 2. FileVault ----------------------------------------------------------------
check_filevault() {
  header "FileVault"

  local fv_status
  fv_status=$(fdesetup status 2>/dev/null || echo "unknown")
  info "$fv_status"
  if [[ "$fv_status" != *"FileVault is On"* ]]; then
    warn "FileVaultPolicy has no effect while FileVault is off"
  fi
}

# -- Main ----------------------------------------------------------------------
main() {
  echo "${BOLD}macOS Platform SSO - Authentication Policy Audit${RESET}"
  echo "Date: $(date)"
  echo "Host: $(hostname)"

  check_os_version
  audit_profile
  check_filevault

  echo
  echo "${BOLD}Report complete.${RESET}"
}

main "$@"

#!/usr/bin/env bash
# ============================================================================
# macOS Platform SSO - Registration State, IdP Connection & Token Validity
#
# Version : 1.1.0
# Targets : macOS 14+ (Sonoma and later)
# Usage   : 01-psso-status.sh [idp-url ...]   (default: the Entra sign-in host)
# Safety  : Read-only. No modifications to system configuration.
#
# Checks: PSSO profile, SSO extension app, PSSO state, Kerberos tickets,
#         IdP connectivity, log activity
#
# Note: Some checks require user context (not root) for full SSO state.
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

# -- 1. PSSO Profile Check -----------------------------------------------------
check_psso_profile() {
  header "Extensible SSO Profile"

  local profiles_out
  profiles_out=$(profiles show -type configuration 2>/dev/null || true)

  if [[ "$profiles_out" == *com.apple.extensiblesso* ]]; then
    ok "com.apple.extensiblesso payload installed"
    grep -E "ExtensionIdentifier|TeamIdentifier|AuthenticationMethod" <<<"$profiles_out" \
      | while read -r line; do info "$line"; done || true
  else
    info "No com.apple.extensiblesso payload visible"
    info "Device profiles need sudo; macOS 27+ may use a declaration instead (see app-sso platform -s)"
  fi
}

# -- 2. SSO Extension App Installed --------------------------------------------
check_sso_extension_app() {
  header "SSO Extension App"

  local extensions=(
    "com.microsoft.CompanyPortalMac.ssoextension:/Applications/Company Portal.app"
    "com.okta.mobile.auth-service-extension:/Applications/Okta Verify.app"
  )

  local found=false
  for entry in "${extensions[@]}"; do
    local bundle_id="${entry%%:*}"
    local app_path="${entry##*:}"
    if [[ -d "$app_path" ]]; then
      ok "Found: $app_path"
      local version
      version=$(defaults read "$app_path/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "unknown")
      info "  Version: $version"
      info "  Bundle ID: $bundle_id"
      found=true
    fi
  done

  if [[ "$found" == "false" ]]; then
    warn "No recognized SSO extension app found in /Applications"
    info "Checked: Company Portal, Okta Verify"
  fi
}

# -- 3. PSSO State -------------------------------------------------------------
check_psso_registration() {
  header "Platform SSO State (app-sso platform -s)"

  local psso_state
  if ! psso_state=$(app-sso platform -s 2>&1); then
    warn "app-sso platform -s failed (needs macOS 13+; run as the logged-in user)"
    return
  fi

  while read -r line; do info "$line"; done <<<"$psso_state"
  info "Review device and user registration and tokens above"
}

# -- 4. Kerberos ----------------------------------------------------------------
check_kerberos() {
  header "Kerberos Tickets"

  local klist_output
  klist_output=$(klist 2>/dev/null || true)
  if [[ -n "$klist_output" ]]; then
    head -10 <<<"$klist_output" | while read -r line; do info "$line"; done
  else
    info "No tickets in the default cache (PSSO TGTs are listed by app-sso platform -s)"
  fi
}

# -- 6. IdP Connectivity -------------------------------------------------------
check_idp_connectivity() {
  header "IdP Connectivity"

  local endpoints=("$@")
  [[ ${#endpoints[@]} -gt 0 ]] || endpoints=("https://login.microsoftonline.com")

  local url
  for url in "${endpoints[@]}"; do
    if curl -s --max-time 5 --head "$url" &>/dev/null; then
      ok "Reachable: $url"
    else
      warn "Unreachable: $url"
    fi
  done
}

# -- 7. PSSO Log Activity ------------------------------------------------------
check_psso_logs() {
  header "Platform SSO Log Activity (last 1h)"

  local sso_log
  sso_log=$(log show \
    --predicate 'subsystem == "com.apple.AppSSO"' \
    --last 1h --style compact 2>/dev/null \
    | grep -v "^Filtering\|^---\|^Timestamp" \
    | tail -15 || echo "")

  if [[ -n "$sso_log" ]]; then
    ok "Recent SSO log activity:"
    echo "$sso_log" | while read -r line; do info "$line"; done
  else
    info "No SSO log activity in last 1h"
  fi
}

# -- Main ----------------------------------------------------------------------
main() {
  echo "${BOLD}macOS Platform SSO Status Report${RESET}"
  echo "Date: $(date)"
  echo "Host: $(hostname)"
  echo "macOS: $(sw_vers -productVersion) (Build: $(sw_vers -buildVersion))"
  echo "User: $(whoami)"

  check_psso_profile
  check_sso_extension_app
  check_psso_registration
  check_kerberos
  check_idp_connectivity "$@"
  check_psso_logs

  echo
  echo "${BOLD}Report complete.${RESET}"
  echo "Note: Some checks require running in user context (not root)."
  echo "If run with sudo, re-run as the target user for full SSO state."
}

main "$@"

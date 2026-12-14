#!/usr/bin/env bash
# ci-headless.sh - run one Antigravity CLI headless task in CI and fail loudly.
#
# Built only from documented flags and behaviour (sources at the bottom).
# Auth (choose one, set by the CI system, never committed):
#   - Gemini API key: GEMINI_API_KEY secret AND {"modelProvider":"gemini"} in
#     ~/.gemini/antigravity-cli/settings.json (the env var alone does nothing)
#   - ADC: AGY_ADC_AUTH=true plus Google Cloud ADC credentials
#
# Usage: ci-headless.sh "<prompt>" [schema.json]
set -euo pipefail

PROMPT="${1:?usage: ci-headless.sh \"<prompt>\" [schema.json]}"
SCHEMA="${2:-}"
# Pin the mode: either AGY_CI_MODE (accept-edits|auto|plan) or "agentMode": ""
# (Default) in settings.json, as in settings.ci.json. Unset = auto since 1.5.7.
MODE="${AGY_CI_MODE:-}"
TIMEOUT="${AGY_CI_TIMEOUT:-10m}"       # headless has no default timeout
export AGY_CLI_DISABLE_AUTO_UPDATE=true

if [ -z "${GEMINI_API_KEY:-}" ] && [ "${AGY_ADC_AUTH:-}" != "true" ]; then
  agy login --status >/dev/null || { echo "agy: not signed in and no API key/ADC" >&2; exit 1; }
fi

args=(-p "$PROMPT" --output-format json --print-timeout "$TIMEOUT")
[ -n "$MODE" ] && args+=(--mode "$MODE")
[ -n "${AGY_CI_MODEL:-}" ] && args+=(--model "$AGY_CI_MODEL")
[ -n "$SCHEMA" ] && args+=(--json-schema "$SCHEMA")   # object-rooted schema only

err_file="$(mktemp)"
set +e
out="$(agy "${args[@]}" 2>"$err_file")"
rc=$?
set -e

case "$rc" in
  0) ;;
  1) echo "agy: invalid model/agent/schema/input (exit 1)" >&2 ;;
  2) echo "agy: print-mode usage error (exit 2)" >&2 ;;
  3) echo "agy: model/API failure or --print-timeout expiry (exit 3)" >&2 ;;
  *) echo "agy: exit $rc" >&2 ;;
esac
# soft-denied actions still exit 0: surface the notices
if [ -s "$err_file" ]; then echo "--- agy stderr ---" >&2; cat "$err_file" >&2; fi
rm -f "$err_file"
[ "$rc" -eq 0 ] || exit "$rc"

status="$(printf '%s' "$out" | jq -r '.status')"
if [ "$status" != "SUCCESS" ]; then
  echo "agy: status=$status error=$(printf '%s' "$out" | jq -r '.error // empty')" >&2
  exit 1
fi
if [ -n "$SCHEMA" ]; then
  printf '%s' "$out" | jq -e '.structured_output != null' >/dev/null \
    || { echo "agy: SUCCESS but no structured_output (likely a soft-denied tool)" >&2; exit 1; }
  printf '%s' "$out" | jq '.structured_output'
else
  printf '%s' "$out" | jq -r '.response'
fi

# Sources:
# https://antigravity.google/docs/cli/headless
# https://antigravity.google/docs/learn/permissions-and-unattended-runs
# https://antigravity.google/docs/install
# https://antigravity.google/docs/cli/troubleshooting
# https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md
# Fetched: 2026-12-14

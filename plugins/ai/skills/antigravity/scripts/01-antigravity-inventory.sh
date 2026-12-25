#!/usr/bin/env bash
# 01-antigravity-inventory.sh - read-only inventory of an Antigravity CLI (agy) setup.
#
# Reports: whether agy is installed and its version; which documented user and
# workspace config files exist (existence and size only; credential files are
# never opened); which relevant environment variables are set (names only,
# never values); a few presence-only checks of settings.json keys.
#
# Safe: changes nothing, makes no network calls (the one `agy --version` call
# runs with AGY_CLI_DISABLE_AUTO_UPDATE=true so the self-updater stays off).
# Runs under bash on macOS, Linux and Git Bash on Windows.
#
# Usage: bash 01-antigravity-inventory.sh [workspace-dir]   (default: current dir)

WS="${1:-.}"
H="${HOME:-}"

hdr() { printf '\n== %s ==\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

# size of a file in bytes, without reading its contents into the output
fsize() { wc -c < "$1" 2>/dev/null | tr -d ' '; }

# report a file: present (size) / absent
file_row() {
  if [ -f "$2" ]; then
    printf '  [x] %-46s %s bytes\n' "$1" "$(fsize "$2")"
  else
    printf '  [ ] %s\n' "$1"
  fi
}

# report a directory: present (N entries) / absent
count_dir() {
  if [ -d "$2" ]; then
    n=$(ls -A "$2" 2>/dev/null | wc -l | tr -d ' ')
    printf '  [x] %-46s %s entries\n' "$1" "$n"
  else
    printf '  [ ] %s\n' "$1"
  fi
}

# presence of a JSON key name in a non-credential file (never prints values)
key_row() {
  if [ -f "$2" ] && grep -q "\"$1\"" "$2" 2>/dev/null; then
    printf '  [x] key %s present\n' "$1"
  else
    printf '  [ ] key %s\n' "$1"
  fi
}

hdr "agy binary"
if have agy; then
  printf '  agy on PATH: %s\n' "$(command -v agy)"
  ver=$(AGY_CLI_DISABLE_AUTO_UPDATE=true agy --version 2>/dev/null | head -n 1)
  printf '  version: %s\n' "${ver:-unknown}"
  printf '  latest known to this skill: 1.6.4 (as of 2026-12-25)\n'
else
  printf '  agy NOT on PATH\n'
fi
file_row "~/.local/bin/agy (macOS/Linux default)" "$H/.local/bin/agy"
if [ -n "${LOCALAPPDATA:-}" ]; then
  file_row "%LOCALAPPDATA%\\agy\\bin\\agy.exe (Windows default)" "$LOCALAPPDATA/agy/bin/agy.exe"
fi

hdr "CLI state: ~/.gemini/antigravity-cli/"
C="$H/.gemini/antigravity-cli"
file_row "settings.json" "$C/settings.json"
file_row "keybindings.json" "$C/keybindings.json"
file_row "statusline.sh" "$C/statusline.sh"
file_row "title.sh" "$C/title.sh"
file_row "cli.log" "$C/cli.log"
file_row "updater/last_check.timestamp" "$C/updater/last_check.timestamp"
file_row "updater/update.lock (stale lock blocks updates)" "$C/updater/update.lock"
file_row "cache/last_conversations.json" "$C/cache/last_conversations.json"
file_row "antigravity-oauth-token (credential; size only)" "$C/antigravity-oauth-token"
count_dir "conversations/" "$C/conversations"
count_dir "conversations_precompact/ (compaction backups)" "$C/conversations_precompact"
count_dir "skills/ (CLI-only, highest priority)" "$C/skills"
count_dir "mcp/ (lazy MCP schema cache)" "$C/mcp"

hdr "settings.json keys (presence only)"
for k in '$schema' agentMode model modelProvider toolPermission enableTerminalSandbox \
         permissions sandboxProxy customModelsConfig gcp orchestrator statusLine title hooks; do
  key_row "$k" "$C/settings.json"
done
if [ -f "$C/settings.json" ] && grep -q '"hooks"' "$C/settings.json" 2>/dev/null; then
  printf '  NOTE: a hooks key in settings.json is never loaded; use ~/.gemini/config/hooks.json\n'
fi

hdr "Shared App+CLI config: ~/.gemini/config/"
G="$H/.gemini/config"
for f in mcp_config.json hooks.json config.json AGENTS.md GEMINI.md \
         skills.json rules.json agents.json plugins.json workflows.json; do
  file_row "$f" "$G/$f"
done
for d in rules skills agents plugins projects sidecars; do
  count_dir "$d/" "$G/$d"
done

hdr "Other global locations"
file_row "~/.gemini/AGENTS.md" "$H/.gemini/AGENTS.md"
file_row "~/.gemini/GEMINI.md" "$H/.gemini/GEMINI.md"
count_dir "~/.gemini/skills/ (CLI-only shared skills)" "$H/.gemini/skills"
count_dir "~/.agents/skills/ (cross-tool, lowest priority)" "$H/.agents/skills"
file_row "~/.gemini/antigravity/mcp_oauth_tokens.json (credential; size only)" "$H/.gemini/antigravity/mcp_oauth_tokens.json"

hdr "Legacy Gemini CLI artefacts (migration hints)"
file_row "~/.gemini/settings.json (Gemini CLI; MCP here is NOT read by agy)" "$H/.gemini/settings.json"
count_dir "~/.gemini/extensions/ (import with: agy plugin import gemini)" "$H/.gemini/extensions"

hdr "Workspace: $WS"
file_row "AGENTS.md" "$WS/AGENTS.md"
file_row "GEMINI.md" "$WS/GEMINI.md"
file_row ".agents/AGENTS.md" "$WS/.agents/AGENTS.md"
file_row ".agents/mcp_config.json" "$WS/.agents/mcp_config.json"
file_row ".agents/hooks.json" "$WS/.agents/hooks.json"
file_row ".agents/environment.json (Remote Agents)" "$WS/.agents/environment.json"
for f in skills.json rules.json agents.json plugins.json; do
  file_row ".agents/$f" "$WS/.agents/$f"
done
for d in rules skills agents plugins; do
  count_dir ".agents/$d/" "$WS/.agents/$d"
done
file_row ".gemini/config.json (personal_customization_dir)" "$WS/.gemini/config.json"
count_dir ".gemini/skills/ (NOT read: move to .agents/skills/)" "$WS/.gemini/skills"
for d in .agent _agents _agent; do
  count_dir "$d/ (legacy name; prefer .agents/)" "$WS/$d"
done

hdr "Environment variables (names only)"
for v in AGY_CLI_DISABLE_AUTO_UPDATE AGY_ADC_AUTH GOOGLE_CLOUD_QUOTA_PROJECT GOOGLE_CLOUD_LOCATION \
         GEMINI_API_KEY GOOGLE_GEMINI_BASE_URL GOOGLE_API_KEY \
         AGY_CLI_GRAPHICS CLI_GRAPHICS AGY_CLI_OSC94 AGY_CLI_MAC_OPTION_AS_ALT AGY_CLI_HIDE_LOGO \
         AGY_CLI_HIDE_ACCOUNT_INFO AGY_CLI_DISABLE_LATEX AGY_CLI_DISABLE_ESCAPE_SEQUENCE_OPTIMIZATIONS \
         AGY_CLI_CMD_OUTPUT_PERCENTAGE AGY_CLI_AUTO_COMPACT_OVERRIDE AGY_LLM_GATEWAY_MODELS \
         ANTIGRAVITY_DISABLE_EMBEDDED_RIPGREP ANTIGRAVITY_MIC ANTIGRAVITY_PYTHON \
         HTTP_PROXY HTTPS_PROXY ALL_PROXY all_proxy NO_PROXY EDITOR; do
  eval "isset=\${$v+x}"
  if [ -n "$isset" ]; then printf '  [set] %s\n' "$v"; fi
done
[ -n "${GOOGLE_API_KEY+x}" ] && printf '  NOTE: GOOGLE_API_KEY is not read by agy; use GEMINI_API_KEY + "modelProvider": "gemini"\n'
[ -n "${CLI_GRAPHICS+x}" ] && printf '  NOTE: CLI_GRAPHICS is no longer read (1.5.25+); rename to AGY_CLI_GRAPHICS\n'
if [ -n "${GEMINI_API_KEY+x}" ] && ! grep -q '"modelProvider"' "$C/settings.json" 2>/dev/null; then
  printf '  NOTE: GEMINI_API_KEY is set but settings.json has no modelProvider key; the key has no effect\n'
fi

printf '\nDone. Nothing was modified.\n'

# ## Sources
# https://antigravity.google/docs/install
# https://antigravity.google/cli/install.sh
# https://antigravity.google/docs/cli/troubleshooting
# https://antigravity.google/docs/settings
# https://antigravity.google/docs/customization-discovery
# https://antigravity.google/docs/mcp
# https://antigravity.google/docs/hooks
# https://antigravity.google/docs/cli/gcli-migration
# https://antigravity.google/docs/cli/statusline
# https://antigravity.google/docs/cli/commands/resume
# https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md
# Fetched: 2026-12-14

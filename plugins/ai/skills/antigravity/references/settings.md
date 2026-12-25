# settings.json and the config layout

Load this to edit `~/.gemini/antigravity-cli/settings.json`, to find which file holds what, or to understand precedence between settings, flags and project configs.

## Where things live
> Source: https://antigravity.google/docs/settings
> Source: https://antigravity.google/docs/customization-discovery
> Source: https://antigravity.google/docs/cli/gcli-migration

| Path | Owner | Holds |
|---|---|---|
| `~/.gemini/antigravity-cli/` | CLI only | `settings.json`, `keybindings.json`, `statusline.sh`, `updater/`, `mcp/<server>/` schema cache, `cache/` (`last_conversations.json`, `projects.json`, `CHANGELOG.md`), `conversations/`, `cli.log`, `skills/`, `antigravity-oauth-token` (fallback token file) |
| `~/.gemini/config/` | Shared App + CLI | `mcp_config.json`, `hooks.json`, `config.json`, `rules/`, `skills/`, `agents/`, `plugins/`, `projects/`, `sidecars/`, manifests `rules.json`, `skills.json`, `agents.json`, `plugins.json`, `workflows.json`, `AGENTS.md`/`GEMINI.md` |
| `~/.gemini/GEMINI.md`, `~/.gemini/AGENTS.md`, `~/.gemini/skills/` | Shared (skills dir CLI-only) | Global rules; CLI-only shared skills |
| `<workspace>/.agents/` | Project | Same layout as `~/.gemini/config/` plus `environment.json` for Remote Agents |
| `~/.gemini/antigravity/` | App | App data, `mcp_oauth_tokens.json`, `sidecar_data/` |
| `~/.gemini/antigravity-ide/` | Standalone IDE | IDE data |

- The settings path (`antigravity-cli/`) and the MCP path (`config/`) are different on purpose: per-surface UI settings vs shared customizations. This is not a conflict.

## Precedence
> Source: https://antigravity.google/docs/settings
> Source: https://antigravity.google/docs/permissions
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

1. Launch flags (`--mode`, `--model`, `--sandbox`, `--settings <json|file>`) override the file for that session only and are not saved.
2. Project configs in `~/.gemini/config/projects/` take precedence over global `settings.json` (changelog 1.0.12; not restated in current docs).
3. `settings.json`.
4. Built-in defaults.

- Permission rules: Deny > Ask > Allow; `strict` and `always-proceed` presets beat auto mode. `/permissions` writes to Project, Shared or Global scope.
- Organizations without Gemini Enterprise cloud admin controls can enforce `agentControls`, `browserControls`, `mcpControls` and `featureControls` with an MDM-deployed `admin_settings.json` (1.5.32+; cloud controls take precedence). Its path is not stated in the changelog. Other changelog-only admin keys: `pluginControls.pluginsDisabled`, `marketplaceDisabled`, `gateway.routeWebFetch`, `models.list[]`, `proxy.address`.

## File behaviour
> Source: https://antigravity.google/docs/settings

- Keep `"$schema": "https://antigravity.google/schemas/v1/settings.json"` for editor validation; it is preserved.
- The CLI writes sparsely (only non-default keys), with mode 0600, normalizes at startup, and preserves unknown keys.
- Invalid file -> **Settings Error** screen: Exit and fix / Continue with defaults / Overwrite (backs up to `settings.json.corrupted.<timestamp>`).
- A `hooks` key in settings.json is never loaded; hooks belong in `hooks.json`.
- A UTF-8 BOM was silently ignored before 1.5.8; it now errors properly.
- Telemetry has no key: **Enable Telemetry** in `/config` is stored with the account; always off for business accounts and Pay As You Go.

## Scalar keys
> Source: https://antigravity.google/docs/settings

| Key | Default | Values / notes |
|---|---|---|
| `agentMode` | `"auto"` where available (v1.5.7+), else `""` | `""` (default), `accept-edits`, `auto`, `plan` |
| `model` | `""` | Saved by label; falls back with a warning in the TUI |
| `modelProvider` | `""` | Only `gemini` (API-key mode) |
| `toolPermission` | `"request-review"` | `proceed-in-sandbox`, `always-proceed`, `strict` |
| `artifactReviewPolicy` | `"asks-for-review"` | `agent-decides` (same as asks-for-review), `always-proceed` |
| `enableTerminalSandbox` | false | |
| `allowNonWorkspaceAccess` | false | |
| `trustedWorkspaces` | `[]` | |
| `useG1Credits` | false | AI credits overage (not business accounts) |
| `colorScheme` | `"terminal"` | light, solarized light, colorblind-friendly light, dark, solarized dark, colorblind-friendly dark, tokyo night, terminal, adaptive (1.5.23+) |
| `lightColorScheme` / `darkColorScheme` | `"light"` / `"dark"` | Used by `adaptive` |
| `altScreenMode` | `"default"` | `always`, `never` (`never` only via the file) |
| `verbosity` | `medium` | `high`, `medium`, `low` (default changed from high in 1.3.0) |
| `editor` | `"auto"` | `$EDITOR`, then vim (edit/notepad on Windows) |
| `editorMode` / `vimInsertFirst` | `default` / false | `vim` |
| `historySize` | 2000 | -1 keep all, 0 clear |
| `disableSlashCommands` | false | |
| `showThinking` | false | |
| `notifications` | false | |
| `showTips` / `showFeedbackSurvey` | true / true | |
| `runningLightSpeed` | `medium` | `fast`, `medium`, `slow`, `off` |
| `copyOnSelect` | true | |
| `usageIndicators` | `[]` | `context`, `quota`, `reset` |
| `hideActiveItems` | false | |
| `pickerGrouping` | `none` | `grouped` |
| `queuedMessages` | `queue` | `send-immediately` |
| `clearScrollbackOnResize` | true | |
| `useTerminalCursor` | false | |
| `terminalTitle` | `off` | Tab title with status, session and project (1.6.4) |
| `showHeadlessSessions` | `on` | Show headless runs in `/resume` and Agent View (1.6.4) |

## Object keys
> Source: https://antigravity.google/docs/settings
> Source: https://antigravity.google/docs/enterprise
> Source: https://antigravity.google/docs/models

- `permissions`: `{ "allow": [], "ask": [], "deny": [] }` with rules like `command(git)` (see permissions-and-sandbox.md).
- `statusLine`, `title`: objects `{command, type:"command", enabled:true, padding:0, stack_with_default:false}`; never booleans.
- `sandboxProxy`: `{ "http": { "address": "host:port", "certFile": "...", "username": "...", "password": "..." } }`. Only applies with the sandbox on; your proxy must enforce `read_url` rules; an incomplete address/cert or username/password pair makes the CLI ignore the block.
- `customModelsConfig`: `customModels[]` with `modelName` (`gemini-api://<base_url>/models/<model>`) and optional `label` (API-key mode).
- `gcp`: `project`, `location` saved by Cloud-project sign-in to prefill later sign-ins.
- `orchestrator`: `planner`, `executor` (Pro/Ultra only).
- `voice`: `voiceMode` (`auto`, `live`, `dictation`), `voice` (Fola, Arlo, Cleo, Finn, Gero, Lora, Neno, Olin, Tari), `fullDuplex` (false), `volume` (0-100), `playbackSpeed` (0); the legacy `live` key is still read.

## Example: safe baseline
> Source: https://antigravity.google/docs/settings
> Source: https://antigravity.google/docs/cli/headless

```json
{
  "$schema": "https://antigravity.google/schemas/v1/settings.json",
  "agentMode": "",
  "toolPermission": "request-review",
  "enableTerminalSandbox": true,
  "permissions": {
    "allow": ["command(git status)", "command(regex:npm run (build|lint|test))"],
    "deny": ["command(sudo)", "command(rm -rf)", "write_file(.git/)"]
  },
  "usageIndicators": ["context", "quota", "reset"]
}
```
A fuller CI-oriented version is in `assets/settings.ci.json`.

## Sources
- https://antigravity.google/docs/settings
- https://antigravity.google/docs/customization-discovery
- https://antigravity.google/docs/cli/gcli-migration
- https://antigravity.google/docs/permissions
- https://antigravity.google/docs/enterprise
- https://antigravity.google/docs/models
- https://antigravity.google/docs/cli/headless
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14. Re-verified 2026-12-25 against: repo CHANGELOG (other pages not re-read).

---
name: antigravity
description: "Google Antigravity CLI (`agy`) operations, plus the Antigravity App where configuration is shared: install and update, sign-in, plans and quotas, models and Orchestrator, settings, permissions, modes and sandbox, headless runs, MCP, skills, rules, hooks, plugins, Remote Control, editor integration, Gemini CLI migration, encryption status. Use when a task involves Antigravity or agy. Do NOT use for other harnesses (claude-code, codex, github-copilot, cursor, pi), choosing a harness (overview), Google ADK (google-adk), Gemini pricing or tiers (model-selection), the MCP spec or writing servers (mcp), SKILL.md authoring (agent-skills), isolation and egress design (sandboxing), threat modeling (ai-security), or Gemini API code (not covered)."
license: MIT
---

# Google Antigravity CLI (`agy`)

Antigravity is Google's agent harness with three surfaces sharing one sign-in and one customization tree: the **Antigravity App** (desktop, "Antigravity 2.0"), the **Antigravity CLI** (`agy`, a Go binary) and IDE extensions. This skill centres on the CLI. It replaced Gemini CLI for free and Google AI Pro/Ultra users on 2026-06-18.

Version gate: the latest CLI is **1.6.4**, as of 2026-12-25 (repo `CHANGELOG.md`). Always ask for `agy --version` when behaviour matters; several defaults changed inside 1.5.x and 1.6.x. Model IDs and plan tables change often: confirm with `agy models`.

## Routing

| Request | Load |
|---|---|
| Install, PATH, updater lock, update hosts, uninstall | `references/install-and-update.md` |
| Sign-in mode, API key, ADC, Pay As You Go, WIF, keyring, Workspace accounts, plans, Terms of Service | `references/auth-and-plans.md` |
| Exact flags, defaults, `agy mcp/plugin/conversations/remote-control/acp` | `references/cli-reference.md` |
| Slash commands, keybindings, vim mode, status line, rewind vs fork | `references/slash-commands-and-shortcuts.md` |
| `settings.json` keys, config layout, precedence | `references/settings.md` |
| Rules, skills, custom agents, hooks, plugins, manifests, workflows | `references/customization.md` |
| MCP servers, OAuth, lazy tool loading | `references/mcp.md` |
| Allow/ask/deny rules, modes, sandbox, skip-permissions | `references/permissions-and-sandbox.md` |
| `agy -p`, JSON/stream-json, `--json-schema`, exit codes, CI | `references/headless-and-ci.md` |
| Model IDs, defaults, effort, Orchestrator, reading quota | `references/models-and-quotas.md` |
| App vs CLI, Remote Control, Remote Agents, voice, `/browser` | `references/app-and-remote.md` |
| Error strings, logs, proxy, platform quirks | `references/troubleshooting.md` |
| Moving from Gemini CLI, Claude Code, Codex, Cursor | `references/gemini-cli-migration.md` |
| Behaviour by version | `references/versions/1.6.md`, `references/versions/1.5.md`, `references/versions/1.0-1.4.md` |
| Storage and transport encryption, post-quantum status | `references/encryption.md` |

Run `scripts/01-antigravity-inventory.sh [workspace]` first when diagnosing a machine: it reports the binary, version, config files present and env var names, without reading secrets or touching the network.

## Mental model: two config roots

| Path | Scope | Contents |
|---|---|---|
| `~/.gemini/antigravity-cli/` | CLI only | `settings.json`, `keybindings.json`, `statusline.sh`, `conversations/`, `cache/`, `updater/`, `mcp/` schema cache, `cli.log`, CLI-only `skills/` |
| `~/.gemini/config/` | App + CLI | `mcp_config.json`, `hooks.json`, `config.json`, `rules/`, `skills/`, `agents/`, `plugins/`, `projects/`, discovery manifests |
| `<repo>/.agents/` | Project | Same layout as `~/.gemini/config/`, committed with the repo |
| `AGENTS.md`, `GEMINI.md` | Project or `~/.gemini/` | Always-on rules |

- Always put UI/behaviour settings in `~/.gemini/antigravity-cli/settings.json` and customizations (MCP, hooks, skills, rules, agents, plugins) under `~/.gemini/config/` or `.agents/`. The split is deliberate, not a conflict.
- Never put hooks in `settings.json` (a `hooks` key is never loaded) and never put MCP servers there (Gemini CLI habit).
- Workspace = the folder where `agy` starts plus `--add-dir` folders; parents up to the repo root are read, subfolders below are not.

## Install and update

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash   # macOS/Linux -> ~/.local/bin/agy
irm https://antigravity.google/cli/install.ps1 | iex          # Windows PowerShell -> %LOCALAPPDATA%\agy\bin
agy --version
agy update
```
- Re-running the installer does not upgrade an existing binary; use `agy update`.
- Always set `AGY_CLI_DISABLE_AUTO_UPDATE=true` on CI runners and locked-down hosts. A stale `~/.gemini/antigravity-cli/updater/update.lock` blocks updates; delete it.
- brew/winget/npm installs, pinned-version installs, `agy uninstall`, WSL guidance and CLI OS/RAM minimums: docs do not state them. Do not invent them.

## Sign-in: pick the mode deliberately

| Situation | Mode |
|---|---|
| Personal use, Free/Plus/Pro/Ultra | `agy login` (Google OAuth); `--no-browser` over SSH |
| Company Google Cloud, seat licence | **Use a Google Cloud project** > **Continue with Google Cloud** > Subscriptions |
| External IdP (Okta, Entra) | **Use advanced SSO config** + provider name at `SSO Endpoint:`; never **Continue with Google Cloud** |
| Pay per token on your project | Cloud project > **Pay As You Go** (CLI 1.4.11+, `roles/aiplatform.user`) |
| CI or headless with a key | `"modelProvider": "gemini"` in settings.json AND `GEMINI_API_KEY` |
| CI on Google Cloud | ADC: `gcloud auth application-default login`, `AGY_ADC_AUTH=true` |

- Always set both halves of API-key mode. `GEMINI_API_KEY` alone has no effect; `GOOGLE_API_KEY` and `.env` are never read; a bad key fails only at the first conversation.
- Check auth in scripts with `agy login --status` (0 signed in, 1 not).
- Workspace (business) Google accounts get only a limited "Antigravity Starter Quota" via OAuth; route them to a personal account, Pay As You Go, or Gemini Enterprise.
- Never extract Antigravity OAuth tokens for other tools, use `agy` as a raw model proxy, or share one subscriber's login across users; the Terms of Service prohibit it. Calling unmodified `agy -p` from another harness is allowed.

## Models and effort

- Run `agy models` for the account's exact IDs. Core IDs: `gemini-4-neon`, `gemini-4-carbon`, `gemini-helium`, `gemini-4-hydrogen`, `gemini-pro-orchestrator`; Enterprise adds `gemini-4-argon`, Gemini 3.x Flash and 3.1 Pro; Claude Sonnet 5.5 and Opus 5.5 are offered on paid Pro (non-trial), Ultra and Enterprise.
- There is no single default model: Neon for new conversations on Pro/Ultra/Enterprise; Helium on Free, Plus and Pro trials.
- Set effort per run with `--effort low|medium|high|xhigh|max` or an ID suffix (`gemini-4-neon-xhigh`); `/effort <level>` persists. `xhigh` (shown as Extra) exists for Neon, Helium and Hydrogen.
- Orchestrator pairs a planner (Neon by default) with an executor (Helium by default; Hydrogen as fallback, Neon or Claude Sonnet 5.5). Configure it in `/model` (Tab picks the executor, v1.5.14+); `--effort` does not apply.
- Headless never falls back on an unknown model: exit 1. Pin `--model` in CI.
- Context windows are documented only for Neon and Helium (up to 512K). Per-model quota numbers are not published; read live quota with `/usage` or `agy usage --json` (v1.5.22+).

## Permissions, modes, sandbox

- Rules are `action(target)`: `command(git)` (word prefix), `command(regex:npm run (build|lint|test))`, `read_file(...)`, `write_file(...)`, `read_url(host)`, `execute_url(host)`, `mcp(server/tool)`. Priority Deny > Ask > Allow (since 1.6.2 a saved `allow` never overrides an `ask` for the same target).
- On Windows shells, and for commands that set hijack-prone env vars, rules must match exactly; use `regex:`.
- Modes cycle with Shift+Tab: `default` > `accept-edits` > `auto` > `plan`. Since 1.5.7 an unset `agentMode` means `auto` where available, including headless. Always pin `--mode` or `agentMode` in automation.
- `auto` needs a working sandbox and a personal account; it still asks before touching `.git`, `hooks.json` or `mcp_config.json`.
- Sandbox: Linux namespaces, macOS `sandbox-exec`, Windows AppContainer (Windows 11 24H2 + Aug 2026 update). It blocks `~/.ssh`, `.env`, `~/.git-credentials`, `~/.config`, and has no network beyond `read_url` grants. Where unavailable, `--sandbox` silently does nothing since 1.4.4; verify via `/config` before trusting isolation.
- `--dangerously-skip-permissions` approves everything AND disables the sandbox; Deny rules still apply. Use it only on disposable isolated runners; prefer scoped `permissions.allow`.
- Never rely on a crashing hook to block: user/workspace hooks fail open since 1.5.25. Gates must exit 0 and print `{"decision":"deny","reason":"..."}`.

## Headless and CI

```bash
set -euo pipefail
# mode pinned via "agentMode": "" in settings.json (assets/settings.ci.json) or --mode <m>
out=$(agy -p "Summarize risky changes on this branch" \
        --output-format json --print-timeout 10m --model gemini-4-hydrogen)
[ "$(printf '%s' "$out" | jq -r .status)" = SUCCESS ] || exit 1
printf '%s' "$out" | jq -r .response
```
- Always pass `--print-timeout`; the default is unlimited and headless waits for background tasks (1.5.0).
- Exit codes: 0 success or soft-deny; 1 invalid model/agent/schema/stream input; 2 print-mode usage errors (including `/usage` or `--remote-*` with an API key); 3 model/API failure (`AGY_ERROR:` JSON on stderr) or timeout expiry. Interactive and unauthenticated-CI exit codes: docs do not state them.
- Soft-deny means a blocked tool does not fail the run: exit 0, notice on stderr. Always check `.status`, stderr, and `.structured_output` when using a schema.
- `--json-schema`: always use an object root. Primitive roots are disputed (docs say accepted; changelog 1.2.14 says exit 1). External `$ref` is blocked since 1.5.29.
- `--output-format stream-json` emits `init`, `step_update`, `result`; `--input-format stream-json` takes `{"event":"user","message":{"content":"..."}}` lines for multi-turn runs.
- The docs describe no first-party GitHub Action. `assets/ci-headless.sh` and `assets/settings.ci.json` are documented-flag-only starting points.

## Customization essentials

- Rules: `AGENTS.md`/`GEMINI.md` are always on. Files in `.agents/rules/*.md` MUST have frontmatter `trigger: always_on|model_decision|glob|manual` or they are silently dropped. 24,000 bytes per file; 20,000-token rules budget.
- Skills: `.agents/skills/<name>/SKILL.md` or `~/.gemini/config/skills/` (shared with the App). Each becomes `/<name>`. Run `/skills reload` after edits. Workspace skills in `.gemini/skills/` (Gemini CLI layout) are not recognized.
- Scan depth is one level everywhere; reach nested items with `skills.json`/`rules.json`/`agents.json`/`plugins.json` manifests (`include_only`, no wildcards).
- Name clashes: CLI-only skill folders (`~/.gemini/antigravity-cli/skills/`, `~/.gemini/skills/`) > repo personal folder > workspace > `~/.gemini/config/` > `~/.agents/skills/` > built-ins.
- Custom agents: Markdown in `.agents/agents/` or `~/.gemini/config/agents/`; `subagent: true` makes them invocable; use as main agent with `--agent`.
- Hooks: `.agents/hooks.json` or `~/.gemini/config/hooks.json`, named groups with `PreToolUse`, `PostToolUse`, `SessionStart`, `PreInvocation`, `PostInvocation`, `Stop`. JSON in on stdin, JSON out on stdout, 30 s default timeout.
- MCP: `~/.gemini/config/mcp_config.json` or `.agents/mcp_config.json`; remote servers use `serverUrl` (Streamable HTTP only, no SSE). Tools load lazily through `call_mcp_tool` unless `eager`.
- Subagents nest at most 5 levels in local sessions (1.6.4; was 10). Installing a plugin with hooks shows them for review first (1.6.2+).
- Plugins: `agy plugin install|list|validate --strict`; `agy plugin import gemini|claude` converts other harnesses. Use `/agy-customizations <request>` to have the agent load the official customization guide before editing these files.

## App, Remote Control, Remote Agents

- App and CLI share sign-in, `~/.gemini/config/`, plugins and Remote Control; UI settings do not sync. App-only: built-in browser, MCP Apps, BYOK key, automations/sidecars, SSH windows. CLI-only: headless, `/voice` + `agy mic-serve`, ACP, vim mode, status line scripts.
- `/remote-control` or `agy --remote-control` exposes one session at `https://antigravity.google.com/r/<instance-id>`; `agy remote-control start` installs an always-on daemon. Neither works with ADC or an API key.
- `agy --remote-agent` (Pro/Ultra) runs the conversation in the cloud: no print mode, no local MCP/plugins/skills, no `/fork`; attachments up to 8 MiB. `/diff`, `/rewind` and `/btw` (consumer accounts) work there since 1.6.x.
- 1.6.0 added Agent View (`agy agentview`, `Alt+[`), a shared local server (`agy server`, `/detach`, off by default) and a local Web UI (`--hub`, port 4400). Keep `--hub` on loopback.
- Editors: `agy acp` is an Agent Client Protocol server (Zed: `{"type":"custom","command":"agy","args":["acp"]}`).

## Pitfalls

1. `GEMINI_API_KEY` set but nothing changes: `modelProvider` is missing from settings.json.
2. CI job "passes" but did nothing: soft-denied tools exit 0. Read stderr; pre-grant with `permissions.allow`.
3. A script that expected exit 0 after `--print-timeout` breaks on >= 1.5.0 (exit 3).
4. Upgrading to >= 1.5.7 silently switched headless jobs to `auto` mode. Pin the mode.
5. `/rewind` reverts workspace files, not just the chat. Commit first, or use transcript mode (Esc Esc, `r`) to rewind chat only.
6. `/fork` copies the conversation, not the Git tree. Use a branch or worktree for conflicting edits.
7. A rule file without a valid `trigger` vanishes silently; camelCase triggers are invalid.
8. Skills in `.gemini/skills/` or nested two levels deep never load.
9. `statusLine`/`title` set to `true` run nothing; they must be objects with `command`.
10. `CLI_GRAPHICS` is ignored since 1.5.25; use `AGY_CLI_GRAPHICS`.
11. `/codesearch` was removed in 1.5.28; ask the agent to search instead.
12. `--sandbox` in a container without user namespaces is a silent no-op.
13. The docs' PATH line `export PATH="~/.local/bin:$PATH"` quotes the tilde; bash does not expand it. Use `$HOME`.
14. WIF users who click **Continue with Google Cloud** land in the wrong tenant.
15. Take the current CLI version from the GitHub repo `CHANGELOG.md` or `agy changelog`; the docs changelog page can lag.

## Open conflicts and unverified points

- `--json-schema` primitive roots: headless docs vs changelog 1.2.14 (unresolved; use object roots).
- Third-party models: the models table lists only Claude; the `/usage` page mentions a "Claude and GPT" quota group and the terms page mentions "Anthropic Fable 5 and 5.1". Treat only Claude Sonnet/Opus 5.5 as selectable.
- Sandbox mechanism wording: sandbox page (namespaces, `sandbox-exec`) vs enterprise page (`bubblewrap`, `seatbelt`).
- Plugin skill slash names: unprefixed per the slash-commands page, `/plugin:skill` in the Claude Code migration walkthrough.
- Needs verification: whether `--settings` can carry `modelProvider` for CI; the accepted format of `AGY_CLI_AUTO_COMPACT_OVERRIDE`; the Enterprise/ADC Orchestrator pairing; exact sign-in menu labels, which differ between CLI versions.
- Docs do not state: managed-settings file path, CA-bundle/config-dir/log-level env vars, whether the CLI honours `GOOGLE_GENAI_USE_VERTEXAI` (SDK-only), quota-exhaustion error text, named release channels.

## Scripts

- `scripts/01-antigravity-inventory.sh [workspace]`: read-only inventory of the `agy` binary and version, CLI and shared config files (existence and size only; credential files never opened), workspace `.agents/` layout, legacy Gemini CLI leftovers, and relevant env var names. No network, no writes. Flags common misconfigurations (API key without `modelProvider`, `CLI_GRAPHICS`, `hooks` in settings.json, `.gemini/skills/`).

## Assets

- `assets/ci-headless.sh`: hardened headless runner (timeout, optional mode/model/schema, exit-code mapping, status and `structured_output` checks, stderr surfaced).
- `assets/settings.ci.json`: conservative settings for a CI user (Default mode pinned, sandbox on, scoped allow/deny rules).

## References

All under `references/`; see the routing table for when to load each. Version detail lives only in `references/versions/`.

## Official Vendor Sources
Cite and fetch only these domains for Antigravity; anything else needs owner vetting.
- Vendor: Google
- Domains: `antigravity.google`, `docs.cloud.google.com`, `cloud.google.com`, `developers.googleblog.com`, `github.com/google-antigravity`, `github.com/google-gemini`
- Key pages: https://antigravity.google/docs/models, https://antigravity.google/docs/cli/reference, https://antigravity.google/docs/enterprise, https://github.com/google-antigravity/antigravity-cli

## Post-Quantum Cryptography (PQC)

As of 2026-12-25, the Antigravity pages checked document no post-quantum setting or statement [UNVERIFIED]. Google states that `google.com` and `*.googleapis.com` API endpoints offer hybrid ML-KEM key exchange; that statement does not name `antigravity.google`, the `run.app` update host, third-party MCP servers or your proxy, and the client's TLS stack must also negotiate it.

- Never claim an `agy` session is post-quantum without observing the negotiated group on the wire.
- Treat conversation stores, OAuth token files and logs under `~/.gemini/` as harvest-now-decrypt-later data when backing them up.

Source: https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-25). Last verified 2026-12-25. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

- https://antigravity.google/docs/install
- https://antigravity.google/cli/install.sh
- https://antigravity.google/docs/getting-started
- https://antigravity.google/docs/cli/reference
- https://antigravity.google/docs/cli/headless
- https://antigravity.google/docs/cli/troubleshooting
- https://antigravity.google/docs/cli/conversations
- https://antigravity.google/docs/cli/modes
- https://antigravity.google/docs/cli/gcli-migration
- https://antigravity.google/docs/cli/statusline
- https://antigravity.google/docs/cli/commands/usage
- https://antigravity.google/docs/cli/commands/effort
- https://antigravity.google/docs/settings
- https://antigravity.google/docs/permissions
- https://antigravity.google/docs/sandbox
- https://antigravity.google/docs/learn/permissions-and-unattended-runs
- https://antigravity.google/docs/customization-discovery
- https://antigravity.google/docs/rules
- https://antigravity.google/docs/skills
- https://antigravity.google/docs/subagents
- https://antigravity.google/docs/hooks
- https://antigravity.google/docs/plugins
- https://antigravity.google/docs/mcp
- https://antigravity.google/docs/models
- https://antigravity.google/docs/plans
- https://antigravity.google/docs/pay-as-you-go
- https://antigravity.google/docs/enterprise
- https://antigravity.google/docs/workspace
- https://antigravity.google/docs/remote-control
- https://antigravity.google/docs/remote-agents
- https://antigravity.google/docs/migration/claude-code
- https://antigravity.google/docs/faq
- https://antigravity.google/terms
- https://antigravity.google/pricing
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md
- https://developers.googleblog.com/an-important-update-transitioning-gemini-cli-to-antigravity-cli/
- https://raw.githubusercontent.com/google-gemini/gemini-cli/main/README.md

Fetched: 2026-12-14. Re-verified 2026-12-25: models, plans, enterprise, business/authentication, CLI reference, MCP and CLI troubleshooting pages, and the repo CHANGELOG through 1.6.4; other pages were not re-read.

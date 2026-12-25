# OpenAI Codex CLI — Sandbox Modes and Enterprise Lockdown

Cross-vendor reference for fleets running both Claude Code and Codex CLI. Read when the isolation question spans vendors. As of 2026-12-25 the current Codex CLI is 0.180.0. CLI flags, config paths and requirements keys below were checked against that binary and the `openai/codex` source; other behaviour is from learn.chatgpt.com as of 2026-12-14.

> `developers.openai.com/codex/*` documentation pages 308-redirect to the equivalent `learn.chatgpt.com/docs/*` paths (the same OpenAI-owned documentation site); URLs below reflect the resolved host actually fetched.

## Sandbox policy and mechanics

> Source: https://learn.chatgpt.com/docs/sandboxing
> Source: https://learn.chatgpt.com/docs/agent-approvals-security

Sandbox modes, set via `sandbox_mode` in `config.toml` or `--sandbox` on the CLI:

| Mode | Behavior |
|---|---|
| `read-only` | Agent can inspect files but cannot edit files or run commands without approval (also the default for non-version-controlled folders; version-controlled folders default to `Auto` = workspace-write + on-request) |
| `workspace-write` | Default for local dev — read files, edit within the workspace, run routine local commands inside that boundary |
| `danger-full-access` (alias `--yolo`) | Removes all filesystem and network restrictions; "no sandbox, no approvals" |

OS-specific enforcement:

- **macOS** — native Seatbelt framework (`sandbox-exec` with a profile matching the selected mode).
- **Linux / WSL2** — `bubblewrap` (`bwrap`, user-namespace isolation). Codex uses `bwrap` from `PATH`, falling back to a bundled copy that needs unprivileged user-namespace support. Filesystem-restricted execution requires bubblewrap; `features.use_legacy_landlock` is deprecated and rejected for those policies. On Ubuntu 24.04 AppArmor may require the `bwrap-userns-restrict` profile or `kernel.apparmor_restrict_unprivileged_userns=0`. **WSL1 is not supported.**
- **Windows** — native Windows sandbox implementation when running natively (the `prefer_mxc` feature is under development and off by default); WSL2 uses the Linux implementation.

Network access is enforced through the sandbox layer and also via `[sandbox_workspace_write].network_access = true|false` (documented on the approvals page; off by default). The `network_proxy` feature constrains traffic only when network access is already on: allowlist-first, `deny` beats `allow`, local/private destinations blocked unless opted in. In ChatGPT Work (cloud), separate "Work network access" controls let admins restrict commands to managed allowlists or enable public internet access. Cloud/isolated runs execute in an isolated environment where workspace policy determines available capabilities.

`codex sandbox [OPTIONS] [COMMAND]...` runs a command inside the platform sandbox. There are no `seatbelt`/`landlock` subcommands. Options include `-P/--permission-profile <name>`, `-p/--profile`, `-C/--cd` and `--include-managed-config`. Permission profiles are the preferred mechanism (`/permissions` switches the active one; `allowed_sandbox_modes` in requirements is described as legacy).

## Approval policy vs sandbox mode

> Source: https://learn.chatgpt.com/docs/agent-approvals-security

`approval_policy` values: `"on-request"` (approval needed to edit outside the workspace or access the network), `"never"` (no approval prompts; autonomy still governed by sandbox settings). **`"untrusted"` is removed**: a config that still sets it fails to load with an error, and `--ask-for-approval` accepts only `on-request` and `never`; remove it from configs, profiles, scripts and managed defaults. A granular form is also supported (keys now include `request_permissions` and `skill_approval` in addition to those below). `approvals_reviewer = "auto_review"` (default `"user"`) routes eligible approval requests to a reviewer agent ("Approve for me"; critical-risk denied, failures fail closed; admins constrain via `allowed_approvals_reviewers`). Defaults: command network access off, `web_search = "cached"`, `network_proxy` off.

```toml
approval_policy = { granular = {
  sandbox_approval = true,
  rules = true,
  mcp_elicitations = true
} }
```

The interaction pattern: **sandbox mode determines what is technically possible; approval policy determines when the agent must ask first.** Actions staying within sandbox boundaries proceed automatically under permissive approval policies.

```toml
# Standard safe mode
approval_policy = "on-request"
sandbox_mode = "workspace-write"

[sandbox_workspace_write]
writable_roots = ["/path/to/allow"]
network_access = false
```

`--dangerously-bypass-approvals-and-sandbox` / `--yolo` runs every command without approvals or sandboxing — only inside an externally hardened environment.

## Headless / CI

> Source: https://learn.chatgpt.com/docs/non-interactive-mode

```bash
codex exec --sandbox workspace-write "task prompt"
codex exec --json "task prompt"          # JSONL event stream to stdout
codex exec --ephemeral "task prompt"     # skip persisting session files to disk
```

Other relevant flags: `--ignore-user-config` (skip `$CODEX_HOME/config.toml`), `--ignore-rules` (skip user/project execpolicy `.rules` files), `--output-schema`, `--skip-git-repo-check`.

Authentication in automation: set `CODEX_API_KEY` inline for single invocations only — **never as a persistent environment variable in jobs running untrusted code**. The Codex GitHub Action (`openai/codex-action@v1`) is preferred for GitHub workflows to avoid exposing credentials to build scripts; it installs the CLI, starts the Responses API proxy when given an API key, and runs `codex exec` under specified permissions.

## Enterprise managed configuration

> Source: https://learn.chatgpt.com/docs/enterprise/managed-configuration

Two layers:

**Requirements** (`requirements.toml`) — admin-enforced constraints. System file: `/etc/codex/requirements.toml` (Unix) or `%ProgramData%\OpenAI\Codex\requirements.toml` (Windows); also delivered by enterprise cloud config and by MDM (macOS preference domain `com.openai.codex`, key `requirements_toml_base64`). Keys include `allowed_approval_policies`, `allowed_sandbox_modes` (legacy), `allowed_approvals_reviewers`, `allowed_web_search_modes`, `allowed_permission_profiles`, `default_permissions`, `allowed_login_methods`, `allowed_chatgpt_workspaces`, `allowed_model_providers`, `allow_managed_hooks_only` (only managed hooks run), `allow_local`, `allow_appshots`, `allow_remote_control`, `guardian_policy_config`, and tables `[features]`, `[permissions.<name>]`, `[[remote_sandbox_config]]`, `[rules]` (decision `"prompt"` or `"forbidden"`), `[mcp_servers.<name>]`, `[plugins]`, `[marketplaces]`, `[hooks]`, `[computer_use]`, `[browser_use]`, plus managed network proxy rules incl. `managed_allowed_domains_only`. On conflict the client falls back to a compatible value and notifies the user.

**`managed_config.toml`** is legacy. On Unix, `/etc/codex/managed_config.toml` still loads and is reinterpreted as requirements; do not write new deployments against it. `$CODEX_HOME/managed_config.toml` is no longer supported on Windows. MDM `config_toml_base64` is still read.

```toml
# requirements.toml
allowed_approval_policies = ["on-request"]
allowed_sandbox_modes = ["read-only", "workspace-write"]
allow_appshots = false

[rules]
prefix_rules = [
  { pattern = [{ any_of = ["bash", "sh"] }],
    decision = "prompt",
    justification = "Require approval for shell" }
]
```

Inspect the resolved policy in-session with `/status` (active model, approval policy, writable roots) and `/debug-config` (layers in precedence order plus the source of managed policy requirements).

Environment scrubbing is available through `[shell_environment_policy]` in `config.toml` — `inherit`, `set`, and `filters` with per-variable `include`/`exclude` (e.g. `"AWS_*" = "exclude"`), which is the Codex analogue of stripping credentials from sandboxed subprocesses.

## Sources

- https://github.com/openai/codex
- https://learn.chatgpt.com/docs/sandboxing
- https://learn.chatgpt.com/docs/agent-approvals-security
- https://learn.chatgpt.com/docs/non-interactive-mode
- https://learn.chatgpt.com/docs/enterprise/managed-configuration
- https://learn.chatgpt.com/docs/config-file/config-basic
- https://learn.chatgpt.com/docs/config-file/config-advanced
- https://learn.chatgpt.com/docs/developer-commands?surface=cli

Fetched: 2026-08-05
Re-verified 2026-12-14: https://learn.chatgpt.com/docs/sandboxing, https://learn.chatgpt.com/docs/agent-approvals-security, https://learn.chatgpt.com/docs/enterprise/managed-configuration (first 100k chars)
Re-verified 2026-12-25: https://github.com/openai/codex (source), `codex --help`, `codex sandbox --help`, `codex exec --help` (0.180.0); learn.chatgpt.com pages not re-read on this date

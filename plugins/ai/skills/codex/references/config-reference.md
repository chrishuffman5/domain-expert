# Codex `config.toml` reference

Read when a setting isn't applying, when standardizing config across a team, when pointing Codex at a proxy or gateway, or when wiring telemetry. Facts as of 2026-12-25 (Codex CLI 0.180.0).

> `developers.openai.com/codex/*` pages 308-redirect to `learn.chatgpt.com/docs/*` — the same OpenAI-owned documentation site. URLs below are the resolved hosts actually fetched.

## File locations and precedence

> Source: https://learn.chatgpt.com/docs/config-file/config-basic

Layered files:

| Layer | Path | Note |
|---|---|---|
| User | `~/.codex/config.toml` | `CODEX_HOME` relocates the directory |
| Project | `.codex/config.toml` | In the repo; **loaded only when the project is trusted** |
| System | `/etc/codex/config.toml` | Unix only |
| Profile | `~/.codex/<profile-name>.config.toml` | Activated with `--profile <name>` |

Precedence, highest to lowest:

1. CLI flags, then `-c`/`--config` overrides (deprecated since 0.175.0; legacy keys only)
2. Project config (the one closest to cwd wins)
3. Profile file
4. User config
5. Cloud-managed `config.toml` defaults (when delivered for the workspace)
6. System config
7. Built-in defaults

Two consequences worth stating to users directly: a project file that is silently ignored usually means the project is not trusted; and a profile does **not** beat a project file, so per-repo config wins over a personal profile.

Admin-delivered `requirements.toml` and the legacy `managed_config.toml` sit outside this list — see `enterprise.md`.

## Basic keys

> Source: https://learn.chatgpt.com/docs/config-file/config-basic

```toml
model = "gpt-6.2-sol"
approval_policy = "on-request"    # on-request | never (untrusted retired) | granular
sandbox_mode = "workspace-write"  # read-only | workspace-write | danger-full-access
web_search = "cached"             # cached | indexed | live | disabled
model_reasoning_effort = "high"
personality = "none"              # "none" removes the Personality section; friendly/pragmatic no longer select a style
log_dir = "/absolute/path/to/codex-logs"

[windows]
sandbox = "elevated"

[shell_environment_policy]
ignore_default_excludes = false
inherit = "core"
set = { MY_FLAG = "1" }

[shell_environment_policy.filters]
"PATH" = "include"
"HOME" = "include"
"AWS_*" = "exclude"

[features]
memories = true    # off by default
shell_tool = true
```

`[shell_environment_policy]` is the environment-scrubbing mechanism: `inherit` picks the base set, `set` injects values, and `filters` applies per-variable or glob `include` / `exclude`. Excluding `AWS_*`, `GITHUB_*`, and similar prefixes is the practical way to keep cloud credentials out of agent-spawned subprocesses — do this in addition to, not instead of, sandboxing.

Since Codex 0.134.0 `--profile` no longer reads `[profiles.<name>]` tables and the top-level `profile` selector is unsupported; use profile files. Project config ignores `openai_base_url`, `model_provider(s)`, `notify`, `otel`, `profile(s)` and similar (startup warning). `[features]` also has `apps`, `goals`, `hooks`, `fast_mode` (default true). `web_search_cached`, `web_search_request`, and `use_legacy_landlock` are deprecated; set `web_search = "cached|indexed|live|disabled"` instead. `features.multi_agent` is deprecated: disable subagent tools with `[agents].enabled = false`. `personality` is deprecated (`friendly`/`pragmatic` select nothing). Run `codex features list` for each flag's stage and effective state.

## Advanced keys

> Source: https://learn.chatgpt.com/docs/config-file/config-advanced

```toml
model_provider = "proxy"
approvals_reviewer = "auto_review"   # top-level keys go before the first table

[model_providers.proxy]
name = "OpenAI using LLM proxy"
base_url = "http://proxy.example.com"
env_key = "OPENAI_API_KEY"
http_headers = { "X-Example-Header" = "value" }
# command-backed auth: [model_providers.<id>.auth] with command / args / timeout_ms

[sandbox_workspace_write]
writable_roots = ["/path/to/allow"]
network_access = false

[otel]
exporter = { otlp-http = { endpoint = "https://otel.example.com/v1/logs", protocol = "binary" } }  # protocol is required: binary | json
log_user_prompt = false
```

`[model_providers.<id>]` is the corporate-gateway path: point `base_url` at an internal LLM proxy, name the credential env var in `env_key`, add required headers, and select it with `model_provider`. The nested `[model_providers.<id>.auth]` table takes `command`, `args`, and `timeout_ms` for rotating credentials produced by an external helper rather than a static env var.

`[otel]` ships telemetry to an OTLP/HTTP endpoint. Keep `log_user_prompt = false` unless the privacy decision to log prompt content has been made explicitly and recorded — it is off by default for a reason.

Other advanced keys:

| Key | Purpose |
|---|---|
| `project_root_markers` | Customize how Codex decides where the project root is |
| `project_doc_fallback_filenames` | Additional accepted names for the `AGENTS.md` instruction file |
| `project_doc_max_bytes` | Cap on combined project instruction content; default 32 KiB |
| `file_opener` | Makes citations clickable — `vscode`, `cursor`, … |
| `notify` | External program invoked on agent events |
| `history.max_bytes` | Cap the history file size |
| `hide_agent_reasoning` | Suppress reasoning display |
| `review_model` | Use a different model for `/review` than for chat |
| `skills.max_context_tokens` | Skills-list budget (default 2% of context window; max 10,000 tokens) |
| `approvals_reviewer` | `user` or `auto_review`; eligible OpenAI-provider sessions default to `auto_review` |
| `cli_auth_credentials_store` | `file` (default), `keyring`, `auto`, `ephemeral` |

## Inspecting resolved config

> Source: https://learn.chatgpt.com/docs/config-file/config-basic
> Source: https://learn.chatgpt.com/docs/developer-settings

In a session:

- `/status` — active model, approval policy, writable roots, token usage.
- `/debug-config` — every config layer in precedence order, plus the source of any managed-policy requirement. This is the answer to "who set this?"

From the IDE: gear icon → "Codex Settings > Open config.toml."

`--strict-config` treats unrecognized keys as errors instead of ignoring them. Use it in CI and when validating a rollout — a misspelled key otherwise fails open to the default with no signal.

`--ignore-user-config` skips `$CODEX_HOME/config.toml` entirely while preserving auth settings; pair it with `--ignore-rules` (skips user/project execpolicy `.rules` files) for runs that must be identical on every machine.

## Sources

- https://learn.chatgpt.com/docs/config-file/config-basic
- https://learn.chatgpt.com/docs/config-file/config-advanced
- https://learn.chatgpt.com/docs/developer-commands?surface=cli
- https://learn.chatgpt.com/docs/developer-settings
- https://github.com/openai/codex/blob/main/docs/config.md

Fetched: 2026-08-05
Re-verified 2026-12-25: https://github.com/openai/codex (config schema, feature registry), Codex CLI 0.180.0
Re-verified 2026-12-14: https://learn.chatgpt.com/docs/config-file/config-basic, https://learn.chatgpt.com/docs/config-file/config-advanced, https://learn.chatgpt.com/docs/developer-settings

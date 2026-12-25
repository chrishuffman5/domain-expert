---
name: codex
description: "OpenAI Codex harness operations end-to-end: CLI install and sign-in, layered `config.toml` (user/project/profile/system) and its key catalog, approval policies vs sandbox modes, `AGENTS.md` discovery and merge order, Codex Skills (`.agents/skills`, `$skill`), MCP server wiring, `codex exec` headless/CI and the Codex GitHub Action, Codex cloud tasks and environments, git worktrees, `/review` and `@codex` PR reviews, the IDE extension, model IDs and reasoning effort, and enterprise `requirements.toml` / `managed_config.toml` policy. WHEN: \"Codex\", \"Codex CLI\", \"codex exec\", \"config.toml\", \"approval_policy\", \"sandbox_mode\", \"workspace-write\", \"danger-full-access\", \"--yolo\", \"AGENTS.md\", \"AGENTS.override.md\", \"codex mcp add\", \"codex review\", \"@codex review\", \"Codex cloud environment\", \"codex-action\", \"CODEX_API_KEY\", \"CODEX_HOME\", \"requirements.toml\", \"managed_config.toml\", \"/debug-config\", \"gpt-6.3-astra\", \"gpt-6.2-sol\", \"model_reasoning_effort\". Do NOT use for: Claude Code settings/hooks/permissions (use `claude-code`); GitHub Copilot's coding agent, IDE features, or CLI (use `github-copilot`); Cursor's editor and agents (use `cursor`); the pi harness (use `pi`); building agents with the OpenAI Agents SDK (use `openai-agents-sdk`), the Claude Agent SDK (`claude-agent-sdk`), or Google ADK (`google-adk`); harness-vs-SDK-vs-API selection and Gemini CLI comparison (use `overview`); the MCP spec itself or writing servers (use `mcp`); authoring SKILL.md content (use `agent-skills`); deep sandbox/egress isolation architecture (use `sandboxing`); prompt-injection threat modeling (use `ai-security`); cross-vendor model catalog comparison (use `model-selection`). Platform security tooling (SIEM/EDR/WAF/SAST) is the security plugin; container and Kubernetes runtime depth is the containers plugin."
license: MIT
---

# OpenAI Codex (the harness)

Configure, secure, and operate OpenAI Codex across all four of its surfaces: the CLI, the IDE extension, the desktop/web app, and Codex cloud. This skill owns the harness — config layering, approvals and sandboxing, `AGENTS.md`, Skills, MCP wiring, headless/CI, cloud environments, code review, and enterprise policy.

Latest stable Codex CLI: **0.180.0** (released 2026-12-23), as of 2026-12-25. Check with `codex --version`; update with `codex update`.

Re-verified 2026-12-25 against the 0.180.0 CLI, the `openai/codex` GitHub repo, and the `learn.chatgpt.com/docs` models, pricing and changelog pages (other pages carry their own dates in the reference files). Note that `developers.openai.com/codex/*` pages 308-redirect to the equivalent `learn.chatgpt.com/docs/*` paths — same OpenAI-owned site; cite the resolved host.

## Answering rules

Always separate the two independent controls before answering any "why did Codex do that?" question: **`sandbox_mode` determines what is technically possible; `approval_policy` determines when Codex must ask first.** Most reported surprises are a permissive approval policy sitting on top of a restrictive sandbox, or the reverse.

Always establish which **config layer** a setting should live in before editing — system (`/etc/codex/config.toml`), user (`~/.codex/config.toml`), profile (`~/.codex/<name>.config.toml`), project (`.codex/config.toml`), or an admin's `requirements.toml`. Wrong layer is the most common cause of "my setting isn't applying", and project config loads **only when the project is trusted**.

Always reach for `/status` and `/debug-config` in-session before reasoning about files. `/status` shows the active model, approval policy, writable roots, and token usage; `/debug-config` prints the config layers in precedence order plus the source of any managed-policy requirement. Both exist in the CLI and the IDE extension.

Never recommend `--dangerously-bypass-approvals-and-sandbox` / `--yolo` / `sandbox_mode = "danger-full-access"` outside an environment that is already hardened externally (a container or VM you control). It removes all filesystem and network restrictions and all approval prompts simultaneously.

Never set `CODEX_API_KEY` as a persistent environment variable in a job that runs untrusted code. Set it inline for a single invocation, or use the Codex GitHub Action, which keeps credentials out of build scripts.

Never treat `AGENTS.md` or memories as enforcement. They shape behavior; `requirements.toml`, sandbox mode, and execpolicy `.rules` are the parts an admin can actually rely on.

## Install and sign-in

```bash
npm install -g @openai/codex
brew install --cask codex

curl -fsSL https://chatgpt.com/codex/install.sh | sh                                  # macOS/Linux
powershell -ExecutionPolicy ByPass -c "irm https://chatgpt.com/codex/install.ps1|iex" # Windows
```

Binary archives are published on the latest GitHub Release (`codex-aarch64-apple-darwin.tar.gz`, `codex-x86_64-apple-darwin.tar.gz`, `codex-{x86_64,aarch64}-unknown-linux-musl.tar.gz`) — extract and rename the binary to `codex`.

Two auth paths, chosen on first run:

| Path | Use for | Caveat |
|---|---|---|
| **ChatGPT account login** (recommended) | Everything; consistent across desktop, web, CLI, IDE | Usage draws on the ChatGPT plan's shared limits |
| **API key** | Developers billing per token | Cloud features (GitHub reviews, Slack integration) are **not** included; docs say "some features might not be available" |

The desktop app and web require no CLI. First run asks which surface you want (ChatGPT / Codex / Quick chat) and then for a working directory or project.

`codex login` (browser OAuth), `codex login --device-auth`, `printenv OPENAI_API_KEY | codex login --with-api-key`, and `codex login status` (exits 0 when logged in) are documented.

## config.toml layering

Locations: `~/.codex/config.toml` (user), `.codex/config.toml` (project — loaded only when the project is trusted), `/etc/codex/config.toml` (system, Unix only). `CODEX_HOME` relocates the user directory.

**Precedence, highest first:** CLI flags (and `-c`/`--config` overrides, deprecated since 0.175.0 and limited to legacy keys) → project config (closest to cwd wins) → profile file (`~/.codex/<name>.config.toml`, activated with `--profile <name>`; `[profiles.<name>]` tables are no longer read since 0.134.0) → user config → cloud-managed `config.toml` defaults (when delivered for the workspace) → system config → built-in defaults.

```toml
model = "gpt-6.2-sol"
approval_policy = "on-request"    # on-request | never (untrusted is retired) | granular table
sandbox_mode = "workspace-write"  # read-only | workspace-write | danger-full-access
web_search = "cached"             # cached | indexed | live | disabled
model_reasoning_effort = "high"
review_model = "gpt-6.2-sol"      # separate model for /review
personality = "none"              # "none" removes the Personality section; friendly/pragmatic no longer select a style

[sandbox_workspace_write]
writable_roots = ["/path/to/allow"]
network_access = false

[shell_environment_policy]
inherit = "core"
set = { MY_FLAG = "1" }
[shell_environment_policy.filters]
"AWS_*" = "exclude"

[features]
memories = true    # off by default
shell_tool = true
```

`[shell_environment_policy.filters]` is the credential-scrubbing lever — use it to keep `AWS_*`, `GITHUB_*`, and similar out of sandboxed subprocesses instead of hoping the sandbox catches an exfiltration attempt.

`--strict-config` turns unrecognized config keys into errors; use it in CI so a typo fails the build rather than silently reverting to a default.

Read `references/config-reference.md` for the full key catalog, profiles, `[model_providers.*]` proxy/gateway wiring, OTel export, and the layering rules in detail.

## Approvals and sandboxing

```
sandbox_mode  →  what CAN happen
approval_policy → when Codex STOPS to ask
```

| `sandbox_mode` | Behavior |
|---|---|
| `read-only` | Inspect files only; no edits and no commands without approval |
| `workspace-write` | Default for local dev — read anywhere allowed, edit inside the workspace, run routine commands in that boundary |
| `danger-full-access` | No filesystem or network restrictions; "no sandbox, no approvals" |

| `approval_policy` | Behavior |
|---|---|
| `untrusted` | **Retired** — no longer supported and can prevent startup; remove it from configs |
| `on-request` | Asks to edit outside the workspace or reach the network |
| `never` | No approval prompts at all; autonomy still bounded by the sandbox |

A granular form exists for per-channel control (keeps selected prompt categories interactive, auto-rejects the rest; categories: sandbox approvals, execpolicy rules, MCP prompts, `request_permissions` prompts, skill-script approvals):

```toml
approval_policy = { granular = { sandbox_approval = true, rules = true, mcp_elicitations = true } }
```

`approvals_reviewer = "auto_review"` routes eligible approval requests to a reviewer agent first. When the key is unset, eligible sessions on the OpenAI provider (`on-request` with `workspace-write`) default to `auto_review`; set `"user"` to review requests yourself. The CLI preset `--approve-for-me` = `workspace-write` + `on-request` + auto review. Auto review does not change the sandbox, costs extra model calls, fails closed, and admins can limit it with `allowed_approvals_reviewers`.

Enforcement is OS-native: **macOS** Seatbelt (`sandbox-exec`), **Linux/WSL2** bubblewrap (first `bwrap` on `PATH`, else a bundled helper needing unprivileged user namespaces; seccomp filtering also used), **Windows** a native sandbox (`[windows].sandbox` = `mxc` | `elevated` | `unelevated`; the docs describe `elevated`/`unelevated` as legacy fallbacks to MXC). `codex sandbox -- <command>` (platform-specific flags such as `--permission-profile/-P`, `--profile/-p`, `-C`) runs an arbitrary command inside a profile — use it to test a policy before wiring it into a job.

Read `references/approvals-and-sandbox.md` for mode-combination recipes and the network-access interaction. For isolation architecture at fleet scale — egress proxies, credential injection, gVisor/Firecracker, cross-vendor comparison — use the `sandboxing` sibling skill; it carries `references/codex-sandbox.md` specifically.

## CLI surface

Global flags worth knowing: `--sandbox/-s <mode>`, `-a` / `--ask-for-approval <on-request|never>`, `--approve-for-me`, `--profile/-p <name>`, `--model/-m`, `--search` (live web search), `--cloud` / `--env <id>` (run on Codex Cloud), `--add-dir`, `--worktree`, `--enable/--disable <feature>`, `--strict-config`, `--dangerously-bypass-approvals-and-sandbox` (`--yolo`). On `codex exec`: `--json`, `--effort <level>`, `--web-search <mode>`, `--approvals-reviewer <user|auto-review>`, `--ignore-user-config` (skip `$CODEX_HOME/config.toml`; auth preserved), `--ignore-rules` (skip user/project execpolicy `.rules`). `--full-auto` is no longer accepted. The `codex cloud` and `codex apply` commands were removed in 0.175.0; use `--cloud`.

| Command | Purpose |
|---|---|
| `codex exec` (alias `codex e`) | Non-interactive task execution — the CI entry point |
| `codex review` | Non-interactive review of uncommitted changes, a base-branch diff, a commit, or custom instructions |
| `codex sandbox` | Run a command inside a Codex sandbox profile |
| `codex debug prompt-input` | Dump the exact model-visible prompt input list as JSON — the tool for "why didn't it read my AGENTS.md?" |
| `codex mcp add/list/login` | MCP server management |
| `codex login` / `logout` / `login status` | Browser OAuth by default; `--device-auth`, `--with-api-key` (key on stdin), `--with-access-token` |
| `codex resume` / `fork` / `archive` / `delete` | Session management |
| `codex agents` / `codex queue` | Switch between sessions on a shared server; queue a message for an existing session |
| `codex plugin` / `codex plugin marketplace` | Install/list/remove plugins and manage marketplaces |
| `codex update` / `codex doctor` / `codex features` | Self-update, diagnostic report, feature flags |
| `codex app-server` (experimental) | Programmatic surface; **replaces the removed `codex mcp-server`** |

In-session: `/status`, `/debug-config`, `/model`, `/review`, `/mention`.

## AGENTS.md

Codex builds an instruction chain once per run (once per launched TUI session), then merges files **root-down, joined by blank lines** — files closer to the cwd land later in the prompt and therefore override earlier guidance.

Discovery order:

1. **Global** (Codex home, default `~/.codex`): `AGENTS.override.md` first, else `AGENTS.md`. Only the first non-empty file at this level is used.
2. **Project**: walk from the Git root down to the cwd; in each directory check `AGENTS.override.md`, then `AGENTS.md`, then any `project_doc_fallback_filenames`. At most one file per directory.

`AGENTS.override.md` is the temporary-replacement form and takes precedence over `AGENTS.md` in the same directory. `project_doc_max_bytes` defaults to 32 KiB and caps the combined project instruction content, not each file. Keep instructions within the budget; Codex warns when it is exhausted.

Codex reads `AGENTS.md`, not `CLAUDE.md`. A repo shared with Claude Code needs both files (Claude Code can bridge with an `@AGENTS.md` import — see the `claude-code` sibling).

Division of labor to quote when a user asks "where does this instruction go?": **AGENTS.md** shapes behavior and is the source of truth for rules that must always apply; **memories** carry local context forward and are a recall layer, not policy; **Skills** package repeatable processes; **MCP** connects Codex to systems outside the workspace.

Read `references/agents-md-and-skills.md` for the full discovery/merge semantics and the Skills system below.

## Skills

Codex Skills are the open agent-skills standard: a folder with a required `SKILL.md` (frontmatter `name` + `description`, then instructions) plus optional `scripts/`, `references/`, `assets/`, and `agents/openai.yaml`.

Discovery scans upward through `.agents/skills` directories — repository scope (cwd, parents, repo root), user scope `$HOME/.agents/skills`, admin scope `/etc/codex/skills`, then skills built into Codex. `$CODEX_HOME/skills` is still read as a deprecated user location.

Activation is explicit (`$skill` in Codex, `@skill` in ChatGPT) or implicit (selected from the description). Progressive disclosure caps the always-loaded skills list at **2% of the model context window** (8,000 characters when the window is unknown; `skills.max_context_tokens` raises it, max 10,000 tokens) — if a skill stops being selected after a team adds more skills, that budget is the first thing to check. In the CLI/IDE use `/skills` or `$`. `$skill-creator` scaffolds a new one; `$skill-installer` installs curated skills.

`agents/openai.yaml` configures app appearance (`interface`), `policy.allow_implicit_invocation` (default true), and `dependencies.tools` (e.g. MCP servers). For *authoring* good skill content, defer to the `agent-skills` sibling skill.

## MCP configuration

Client side only — for the protocol, transports, and writing servers use the `mcp` sibling.

```toml
[mcp_servers.context7]
command = "npx"
args = ["-y", "@upstash/context7-mcp"]
env_vars = ["LOCAL_TOKEN"]
required = true            # codex exec exits with an error if this server fails to init
startup_timeout_sec = 30   # set explicitly (see below)
tool_timeout_sec = 120     # set explicitly (see below)

[mcp_servers.context7.env]
MY_ENV_VAR = "MY_ENV_VALUE"
```

Other keys: `cwd`, `enabled` (disable without deleting config), `enabled_tools` / `disabled_tools`, `default_tools_approval_mode` (`auto|prompt|writes|approve`), `startup_readiness`; Streamable HTTP servers use `url`, `auth` (`oauth` default, or `chatgpt`), `bearer_token_env_var`, `http_headers`. Set `required = true` for any server whose absence would make a CI run produce a wrong-but-successful result — otherwise `codex exec` continues without it.

Set both timeouts explicitly when they matter: the MCP docs page gives defaults of 10 s and 60 s, while the 0.180.0 source uses 30 s and 300 s.

CLI: `codex mcp add <name> -- <stdio-command>` (or `--url <url>` for Streamable HTTP), `codex mcp list`, `codex mcp login <name>` (OAuth; `--scopes`, `--no-browser`). Local Codex clients (desktop app, CLI, IDE extension) connect to MCP servers directly and can share configuration for the same Codex host.

Read `references/mcp-integration.md` for the full key table. `codex mcp-server` was removed; use `codex app-server` to drive Codex from another agent.

## Headless and CI

```bash
codex exec "task prompt"
codex exec --json "task prompt"                                  # JSONL events on stdout
codex exec --ephemeral "task prompt"                             # don't persist session files
codex exec --trust "task prompt"                                 # save project trust so project config/MCP load (persists even with --ephemeral; not with --ignore-user-config)
codex exec --sandbox workspace-write --ignore-user-config "task" # reproducible across machines
codex exec --output-schema ./schema.json -o ./out.json "task"    # structured result
npm test 2>&1 | codex exec "summarize failures and propose a fix"
cat prompt.txt | codex exec -                                    # stdin is the whole prompt
```

`--full-auto` is no longer accepted: use `--sandbox workspace-write` (or `--approve-for-me`). Pair `--ignore-user-config` with `--ignore-rules` when you need a run to behave identically on every machine — otherwise a developer's `~/.codex/config.toml` changes CI behavior invisibly.

`--json` emits one event object per line; documented types include `thread.started` (carries `thread_id`), `turn.started` / `turn.completed` (token usage; fields `input_tokens`, `cached_input_tokens`, `output_tokens` as observed 2026-08), `turn.failed`, `error`, and `item.*` for commands, file changes, MCP calls, and messages. Parse `turn.completed` for cost telemetry.

**Exit-code semantics are not documented in the fetched corpus.** Do not promise a specific non-zero code for a specific failure; if a pipeline must branch on outcome, parse the `--json` stream or the `--output-last-message` file rather than relying on an undocumented code.

GitHub Actions: prefer `openai/codex-action@v1` over hand-rolling. It installs the CLI, starts the Responses API proxy when given an API key, and runs `codex exec` under specified permissions — keeping the credential out of build scripts.

Read `references/exec-and-ci.md` for the complete flag list, event stream detail, and automation auth patterns.

## Codex cloud

Cloud runs tasks in parallel, isolated environments so work continues unattended. Delegate from the ChatGPT web, desktop, or mobile app ("Work in > Cloud"), from the CLI with `codex --cloud` / `codex exec --cloud` (`--env <id>` picks a saved environment), a **GitHub pull request**, or **Slack**.

The environment settings below describe **Codex Cloud (Legacy)**, which still serves Code Review and the Linear and GitHub integrations; the current web, desktop, and mobile experience has its own Cloud environments guide, not covered here.

An **environment** defines what gets installed and run:

- **Setup script** — runs at container creation, **with internet access**, so dependency installs work.
- **Maintenance script** — runs when a cached container resumes.
- **Environment variables** — visible for the whole chat (setup *and* agent phase).
- **Secrets** — encrypted, available **only during setup**, stripped before the agent phase. Put anything the agent must not see here, not in environment variables.
- **Container image** — defaults to `universal`; reference Dockerfile at `github.com/openai/codex-universal`.

Agent-phase internet is **off by default**. When enabled, it is three-layered: toggle → domain allowlist (`None` / `Common dependencies`, a preset of 71 domains / `All (unrestricted)`) → HTTP method restriction (optionally `GET`/`HEAD`/`OPTIONS` only). The docs' own recommendation: start from `Common dependencies`, then restrict. The domain list is not enumerated in the fetched corpus.

The docs name the risks explicitly — prompt injection from untrusted web content, exfiltration of code or secrets, malware/vulnerable dependency downloads, license violations — with the worked example of an agent following hidden instructions in a web page or GitHub issue and leaking commit messages. Method restriction is the cheap mitigation: read-only verbs make exfiltration much harder.

Caches persist **up to 12 hours** and invalidate when the setup script, maintenance script, environment variables, or secrets change. Business/Enterprise workspaces **share caches workspace-wide** — a relevant fact when a cached container could carry one team's state into another's run.

**Git worktrees** (ChatGPT desktop app only, Git repos only) run multiple chats in parallel on the same repo, each with its own working directory over shared `.git`. Root defaults to `$CODEX_HOME/worktrees`; `.worktreeinclude` copies git-ignored files like `.env` into new worktrees; **Handoff** moves a chat and its changes between Local and Worktree, doing the Git safety work Git otherwise refuses (same branch checked out twice). ~15 Codex-managed worktrees are retained by default, oldest auto-removed; pinned/active/permanent ones are protected.

Read `references/cloud-and-environments.md` for the full environment, internet-access, and worktree detail.

## Code review and GitHub

`/review` works in ChatGPT Work, the CLI, and the IDE extension (IDE requires a Git repo), with four scopes: base-branch diff, uncommitted changes (staged + unstaged + untracked), a single commit, or custom instructions. Findings land as inline comments in the review pane; hover a line and use **+** to reply with guidance for the follow-up.

Set `review_model` in `config.toml` to review with a stronger model than you chat with. Set `chatgpt.reviewDelivery = "detached"` (IDE) to keep reviews out of the working chat.

GitHub PR reviews: set up Codex cloud for the repo, then configure at `chatgpt.com/settings/code-review` (turn on **Automatic review**, with a **Review trigger**). Comment `@codex review` on a PR — Codex reacts 👀 and posts a review covering **only P0 and P1 severity issues**. Add focus inline (`@codex review for security regressions`). Any `@codex` mention that isn't "review" starts a cloud task with the PR as context. `@codex security review` (research preview) produces a Security Report tab.

Codex can read PR diffs, post reviews, follow `AGENTS.md`, and **push fixes** when permitted. Scope its review checks with a **"Code Review Rules"** section in `AGENTS.md`, root-level or per-service. The GitHub App's exact OAuth permission scopes are not stated in the fetched corpus — have the user read the consent screen before approving.

For the in-editor PR sidebar (PR context and reviewer comments alongside diffs), install the GitHub CLI and run `gh auth login`.

## IDE extension

VS Code and VS Code-compatible editors (Cursor, Windsurf), plus native Xcode and JetBrains integrations. Install from the marketplace, open the sidebar (or run "Codex: Open Codex Sidebar"), sign in.

The IDE **automatically includes open files as context** — the CLI does not, which is why the same prompt behaves differently across surfaces. In both, `@` + path triggers autocomplete; in the CLI, `/mention` attaches. Highlight lines and use "Add to Codex Thread" to narrow context to a selection.

IDE-only `chatgpt.*` settings: `reviewDelivery` (`inline` | `detached`), `composerEnterBehavior`, `followUpQueueMode` (queue follow-ups vs steer the running turn), `runCodexInWindowsSubsystemForLinux`, font sizes. Agent-level settings still come from `config.toml`, so a team standard in `.codex/config.toml` applies to the IDE too.

Read `references/ide-and-review.md` for the settings layering and review-pane Git actions.

## Models and reasoning effort

| Model | ID | Use for |
|---|---|---|
| GPT-6.3 Astra | `gpt-6.3-astra` | Hardest end-to-end work: code, apps, research (default Codex context 272k) |
| GPT-6.2 Sol | `gpt-6.2-sol` | Everyday coding, writing, multi-source work (500k) |
| GPT-6.2 Astra | `gpt-6.2-astra` | Earlier Astra for complex coding and research |
| GPT-6.1 Terra | `gpt-6.1-terra` | Fast, efficient writing, visual understanding, computer use (needs Codex CLI 0.159.0+) |
| GPT-6 Luna | `gpt-6-luna` | Most efficient; focused high-volume tasks |
| GPT-6 Astra / GPT-6.1 Sol / GPT-6 Sol | `gpt-6-astra`, `gpt-6.1-sol`, `gpt-6-sol` | Earlier models, still listed |

Retirements (per the models page, 2026-12-14): `gpt-5.6-sol`/`gpt-5.6-terra` removed from the picker 2026-12-02, threads auto-switched from 2026-12-23 (to `gpt-6.2-sol` / `gpt-6.1-terra`); `gpt-5.5` retired for ChatGPT sign-in 2026-10-14 (API-key sessions unaffected); `gpt-5.4`/`gpt-5.4-mini` retired 2026-08-31; `gpt-5.3-codex-spark` retired 2026-09-14. Flag any pinned retired ID. GPT-6.3 Astra is the default in the bundled catalog (0.177.3) and for new chats on eligible accounts (0.178.0).

`model_reasoning_effort`: low (shown as "Light" in the app), medium, high, extra high, max, plus **ultra**, which uses subagents in parallel (not supported by `gpt-6-luna`; enable "Ultra in model picker slider" in Settings). The CLI catalog also offers a `persistent` level on `gpt-6.3-astra`. Raise effort only when the task needs it; it is the main cost/latency lever after model choice. `model_context_window` goes up to 872,000 tokens for `gpt-6.3-astra` / `gpt-6.2-sol`.

Switch with `/model` in session, `codex -m gpt-6.2-sol` / `codex exec -m gpt-6.2-sol`, `model = "..."` in config, or the GUI selector.

Read `references/models-and-pricing.md` for plan tiers, the rolling 5-hour usage windows, and the credit rates for overage. These figures are time-sensitive — re-verify before quoting. For choosing models *across* vendors, use the `model-selection` sibling.

## Enterprise controls

Two independent layers, and users hit both:

**Workspace RBAC** governs who can reach which surface at all. The docs model administration as **six control boundaries** — ChatGPT workspace, local clients, Codex cloud, Platform API, plugins, connected systems — with the operative rule: *"A request must pass every boundary that applies to it."* Access at one boundary never implies access at another. Concrete role names and seat types are deferred to Help Center articles and are **not in the fetched corpus** — do not assert that a role named "Codex Admin" exists.

**Config-file policy** governs what settings are allowed once someone is on a surface:

| File | Force | Behavior |
|---|---|---|
| `requirements.toml` | Non-overrideable | On conflict the client falls back to a compatible value and notifies the user |
| `managed_config.toml` | Legacy managed defaults | Applied at launch; users may change mid-session, defaults reapply next startup. Do not use it for new deployments |

Paths: `/etc/codex/requirements.toml` (Linux/macOS) or `%ProgramData%\OpenAI\Codex\requirements.toml` (Windows); legacy `/etc/codex/managed_config.toml` (Unix only, `CODEX_HOME/managed_config.toml` is ignored on Windows); or macOS MDM preference domain `com.openai.codex` with keys `config_toml_base64` / `requirements_toml_base64`.

`requirements.toml` can constrain approval policy, sandbox mode, permission profiles, web search, MCP servers, plugin marketplace sources, feature flags (browser use, computer use, plugins, hooks), network allow/deny domain lists, filesystem deny-read patterns, appshot and device-remote-control toggles, `allowed_approvals_reviewers`, `allowed_web_search_modes`, `[network_proxy]`, `[browser_use]` / `[computer_use]` policies, and managed-hook enforcement (`allow_managed_hooks_only`; pin `[features].hooks = true`).

```toml
# requirements.toml
allowed_approval_policies = ["on-request"]
allowed_sandbox_modes = ["read-only", "workspace-write"]
allow_appshots = false

[rules]
prefix_rules = [
  { pattern = [{ any_of = ["bash", "sh"] }], decision = "prompt", justification = "Require approval for shell" }
]
```

Read `references/enterprise.md` for the full policy schema, the RBAC boundary model, and how the two layers compose.

## Official Vendor Sources
Cite and fetch only these domains for Codex; anything else needs owner vetting.
- Vendor: OpenAI
- Domains: `developers.openai.com`, `learn.chatgpt.com`, `chatgpt.com`, `platform.openai.com`, `openai.com`, `trust.openai.com`, `github.com/openai`
- Key pages: https://learn.chatgpt.com/docs/auth, https://learn.chatgpt.com/docs/agent-approvals-security, https://openai.com/enterprise-privacy/, https://github.com/openai/codex

## Post-Quantum Cryptography (PQC)

As of 2026-12, OpenAI documents no PQC setting for Codex; PQC on the CLI's connection to OpenAI and to Streamable HTTP MCP servers is decided by the TLS library the Rust CLI is built with. The `codex-rs` workspace pins rustls 0.23 with the aws-lc-rs provider (websocket path), but the `reqwest` HTTPS backend is not determined from the manifest [UNVERIFIED]. No source verified here says OpenAI API endpoints accept hybrid ML-KEM [UNVERIFIED].

- Never assume a corporate TLS-inspecting proxy preserves hybrid key exchange; verify the negotiated group on both legs (see `sandboxing`).
- Always verify an endpoint before claiming PQ: `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+).
- Keep credentials and session logs under `~/.codex` out of long-lived backups that are not AES-256 encrypted; they are harvest-now-decrypt-later data. `auth.json` is plaintext; the default store is `file`, so set `cli_auth_credentials_store = "keyring"`.

Sources: https://github.com/openai/codex/blob/main/codex-rs/Cargo.toml (fetched 2026-12-05); https://learn.chatgpt.com/docs/auth (fetched 2026-12-05). Last verified 2026-12-05. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference files

- `references/encryption.md` — credential storage, local state, TLS/CA settings, OpenAI at-rest/in-transit statements, PQ status and actions
- `references/config-reference.md` — full `config.toml` key catalog, layering and profiles, model providers/proxies, OTel, diagnostics
- `references/approvals-and-sandbox.md` — approval policies, sandbox modes, OS enforcement, mode-combination recipes
- `references/agents-md-and-skills.md` — `AGENTS.md` discovery/merge/limits, Codex Skills layout, discovery, activation, progressive disclosure
- `references/mcp-integration.md` — `[mcp_servers.*]` key table, CLI commands, Codex as an MCP server
- `references/exec-and-ci.md` — `codex exec` flags, JSONL event stream, stdin patterns, GitHub Action, automation auth
- `references/cloud-and-environments.md` — cloud task delegation, environment setup/secrets/caching, agent internet access, git worktrees
- `references/ide-and-review.md` — IDE install and features, `chatgpt.*` settings, `/review` scopes, GitHub PR integration
- `references/models-and-pricing.md` — model IDs, reasoning effort, plans, usage windows, credits (time-sensitive)
- `references/enterprise.md` — `requirements.toml` / `managed_config.toml`, RBAC control boundaries, rollout areas

## Diagnostic script

- `scripts/01-codex-inventory.sh` — read-only inventory: CLI version, which config layers exist, managed policy presence, the `AGENTS.md` chain that would be discovered from the cwd, `.agents/skills` directories, and configured MCP servers. Run it first when a setting "isn't applying".

## Known documentation gaps

Treat these as unverified rather than guessing: `codex exec` exit-code enumeration (documented only: error exit when a `required` MCP server fails; `codex login status` exits 0 when logged in); the `review_model` key (absent from the config-basic/advanced pages 2026-12-14); `codex cloud-tasks` and the Linear integration; `allow_managed_hooks_only`; named enterprise RBAC roles and their capability matrices; the Linear and Slack cloud integrations; the GitHub App's OAuth scope list; the verbatim 89-domain "Common dependencies" allowlist; USD-to-credit conversion and Enterprise/Edu pricing; SSO/SCIM provisioning, workspace analytics, and the compliance API; the `codex-sdk` / `app-server` programmatic surfaces; the `agents/openai.yaml` schema beyond MCP dependency declaration.

## Sources

- https://github.com/openai/codex/blob/main/README.md
- https://github.com/openai/codex/blob/main/docs/config.md
- https://github.com/openai/codex/releases/latest
- https://learn.chatgpt.com/docs/quickstart
- https://learn.chatgpt.com/docs/config-file/config-basic
- https://learn.chatgpt.com/docs/config-file/config-advanced
- https://learn.chatgpt.com/docs/developer-commands?surface=cli
- https://learn.chatgpt.com/docs/sandboxing
- https://learn.chatgpt.com/docs/agent-approvals-security
- https://learn.chatgpt.com/docs/agent-configuration/agents-md
- https://learn.chatgpt.com/docs/build-skills
- https://learn.chatgpt.com/docs/extend/mcp?surface=cli
- https://learn.chatgpt.com/docs/non-interactive-mode
- https://learn.chatgpt.com/docs/cloud
- https://learn.chatgpt.com/docs/cloud/internet-access
- https://learn.chatgpt.com/docs/environments/cloud-environment
- https://learn.chatgpt.com/docs/environments/git-worktrees
- https://learn.chatgpt.com/docs/code-review
- https://learn.chatgpt.com/docs/third-party/github
- https://learn.chatgpt.com/docs/ide
- https://learn.chatgpt.com/docs/prompting
- https://learn.chatgpt.com/docs/developer-settings
- https://learn.chatgpt.com/docs/models
- https://learn.chatgpt.com/docs/pricing
- https://learn.chatgpt.com/docs/enterprise/managed-configuration
- https://learn.chatgpt.com/docs/enterprise/admin-setup
- https://learn.chatgpt.com/docs/enterprise/roles-and-workspace-permissions
- https://github.com/openai/codex/releases

Fetched: 2026-08-05
Re-verified 2026-12-14: https://learn.chatgpt.com/docs/models, /pricing, /config-file/config-basic, /config-file/config-advanced, /developer-commands?surface=cli, /developer-settings, /non-interactive-mode, /sandboxing, /agent-approvals-security, /agent-configuration/agents-md, /build-skills, /extend/mcp?surface=cli, /enterprise/managed-configuration, /cloud, /cloud/internet-access, /environments/cloud-environment, /environments/git-worktrees, /code-review, /third-party/github, /quickstart, /ide (all under learn.chatgpt.com/docs); https://github.com/openai/codex/blob/main/README.md; https://github.com/openai/codex/releases

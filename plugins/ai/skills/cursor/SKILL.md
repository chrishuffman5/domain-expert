---
name: cursor
description: "Cursor editor and its agents end-to-end: Agent/Plan/Ask modes and checkpoints, Run Modes and `.cursor/permissions.json`, sandboxing, the `.cursor/rules/*.mdc` rule format and AGENTS.md precedence, @-mention context and codebase indexing, Tab completions, `.cursor/mcp.json`, `.cursor/hooks.json` lifecycle hooks, Cloud/background agents and `.cursor/environment.json`, the `cursor-agent` CLI incl. headless CI, Agent Review/Bugbot, model pools and Max Mode, and enterprise SSO/SCIM/Privacy Mode. WHEN: \"Cursor\", \"Cursor IDE\", \"cursor-agent\", \".cursor/rules\", \".mdc rule\", \"alwaysApply\", \"globs frontmatter\", \"Cursor Plan Mode\", \"Shift+Tab modes\", \"Run Mode\", \"auto-review\", \"cursor permissions.json\", \"cursor hooks.json\", \"beforeShellExecution\", \"cursor mcp.json\", \"environment.json\", \"Cursor cloud agent\", \"background agent\", \"Bugbot\", \"BUGBOT.md\", \"Cursor Tab\", \"Composer 2.5\", \"Grok Build\", \"Grok 4.7\", \"grok CLI\", \"Max Mode\", \"Auto Cost\", \"Cursor Privacy Mode\", \"CURSOR_API_KEY\", \"@cursor on a PR\". Do NOT use for: Claude Code harness config, settings.json, or its hooks (use `claude-code`); OpenAI Codex CLI/cloud/IDE extension (use `codex`); GitHub Copilot IDE features, coding agent, or enterprise policies (use `github-copilot`); pi/pi.dev (use `pi`); Gemini CLI or choosing between harnesses/SDKs/raw API (use `overview`); building agents with an SDK (use `claude-agent-sdk`, `openai-agents-sdk`, `google-adk`); the MCP spec itself or writing MCP servers (use `mcp`); authoring SKILL.md Agent Skills (use `agent-skills`); cross-vendor model catalog and tier choice (use `model-selection`); prompt-injection threat modeling (use `ai-security`); sandbox/egress architecture at fleet scale (use `sandboxing`). SIEM/EDR/WAF/SAST belong to the security plugin; Kubernetes and container runtime depth to the containers plugin."
license: MIT
---

# Cursor (the editor and its agents)

Configure, secure, and operate Cursor: the desktop IDE agent, its rule and context system, MCP and hook wiring, cloud agents, the CLI, and enterprise/privacy administration.

Corpus fetched 2026-08-05 from `cursor.com/docs`, `cursor.com/pricing`, `cursor.com/security`, and `cursor.com/privacy`; re-verified 2026-12-14, with releases, models, plans, and the `grok` CLI re-checked 2026-12-25. **Latest releases listed as of 2026-12-25: Desktop 3.35 (2026-12-16), CLI 2.0.13 (2026-12-05), iOS 1.19.0, Android 0.4.0 beta** (https://grok.com/product/build/changelog). Several documented sub-pages were not retrieved — see **Documentation gaps** before asserting anything not stated here.

**Rebrand:** Cursor was acquired by SpaceX (announced 2026-08-14). `cursor.com/docs/*` now redirects to `docs.grok.com/build/agents-window/*`, where the product is called **Grok Build** ("Agents Window" = the desktop editor; the `grok` CLI is documented at `docs.grok.com/build/overview`), and `cursor.com/pricing` redirects to `grok.com/pricing`. cursor.com marketing, the changelog, and the installer still say "Cursor". Config paths are unchanged (`.cursor/rules`, `.cursor/mcp.json`, `.cursor/hooks.json`, `.cursor/permissions.json`, `.cursor/environment.json`, `~/.cursor/`). Treat "Cursor" and "Grok Build (Agents Window)" as the same editor and mirror the user's wording; CLI 2.0.5 (2026-11-30) unified Grok Build 2.0 with Cursor's agent harness, so confirm which binary and version the user has before quoting `agent` flags from the section below.

## Answering rules

Always confirm **which config scope** a change belongs in before editing. Cursor keeps parallel user-level (`~/.cursor/`) and project-level (`<repo>/.cursor/`) files for MCP servers, hooks, and permissions, plus enterprise-level hook paths. Wrong scope is the usual cause of "my Cursor config isn't applying".

Always spell rule files `*.mdc`, never `*.md`, inside `.cursor/rules/`. A plain `.md` file in that directory is silently ignored — this is the single most common Cursor rules bug.

Always prefer a **hook or a permissions rule** over an instruction written into a rule file when the user wants a guarantee. Rules are advisory model context; `.cursor/hooks.json` and `.cursor/permissions.json` are enforced by the harness.

Never present Run Mode "Run Everything" as acceptable outside an isolated VM or container — it disables every approval gate and sandboxing at once.

Never claim Cursor has a Memories feature separate from Rules. No such documentation page was findable on 2026-08-05 (see gaps); say so and route the user to Rules + `AGENTS.md` for persistent instructions.

Never state per-model context-window sizes beyond what the models-and-pricing page says (e.g. Grok 4.7 256k default / 500k variant, Opus 5.6 300k default, up to 1M); other per-model sizes are unverified.

## Install and platforms

macOS 12+ (Apple Silicon and Intel, `.dmg`), Windows 10+ (`.exe`), Linux via `apt` (Debian/Ubuntu), `dnf`/`yum` (RHEL/Fedora), or a portable AppImage.

Prefer the `apt`/`yum` packages over the AppImage on Linux — they install desktop icons, automatic updates, and the CLI tools; the AppImage gives none of that.

## Agent: modes and control

Open Agent with **Cmd+I** (sidepane). It edits files, searches by name/pattern, reads directory structure, reads images (`.png .jpg .gif .webp .svg`), runs shell commands and watches output, drives a browser to screenshot and verify visual changes, generates images into an `assets/` folder, performs web searches, retrieves rules by type/description, and asks clarifying questions mid-task. Tool calls per task are unlimited.

**Checkpoints** snapshot automatically before significant changes. Preview or restore any checkpoint from the chat timeline — this is rollback that does not touch Git history, so recommend it before suggesting `git reset`.

| Key | Effect |
|---|---|
| `Cmd+I` | Open Agent in sidepane |
| `Shift+Tab` | Cycle Agent modes (also works in the CLI) |
| `Enter` | Queue a follow-up, runs after the current task |
| `Cmd+Enter` | Send immediately, interrupting current work |

**Plan Mode** is for complex features, multi-file changes, unclear requirements, and architectural decisions. Agent asks clarifying questions, researches the codebase, writes an implementation plan, then the user edits it (in chat or directly as markdown) before any code is written. Skip it for routine changes.

Plans save to the **home directory by default**; "Save to workspace" moves a plan into the repo so teammates can see it. Tell users this explicitly — plans they expect to be committed are not, by default.

When Agent Mode output misses the intent, **revert and refine the plan** rather than patching with follow-up prompts. That is Cursor's own documented recovery strategy.

Ask mode exists in the CLI (`--mode=ask`, read-only exploration) and in the `grok` TUI (Shift+Tab cycles Agent → Plan → Ask → Auto → Always-approve). A dedicated IDE Ask-mode docs page was not found; treat IDE Ask behavior as unverified.

Read `references/agent-and-permissions.md` for the full mode/tool detail, Agent Review triggers and depths, and Tab configuration.

## Run Modes, permissions, and sandboxing

Shell execution behavior is governed by the **Run Mode**:

| Run Mode | Behavior | Use for |
|---|---|---|
| **Auto-review** (recommended) | Allowlisted calls run immediately; other shell commands run sandboxed when possible; a classifier evaluates higher-risk operations | Default day-to-day |
| **Allowlist** | Only pre-approved actions run without prompting; optional sandboxing | Deterministic, repeated trusted workflows |
| **Run Everything** | Every tool call runs automatically — no approval gates, no sandboxing | Isolated VM/container only |

Permissions live in two merged files, **team settings override local config**:

```
~/.cursor/permissions.json          # user-level, all projects
<project>/.cursor/permissions.json  # project-specific
```

```json
{
  "autoRun": {
    "allow_instructions": [],
    "block_instructions": [
      "Every AWS CLI command should go through approval first."
    ]
  }
}
```

Instructions are **plain English**, not regex — the classifier interprets them. Agent can edit these files itself from a described preference.

Three actions always require approval regardless of Run Mode: **browser tool execution, file deletion, and modifying files outside the workspace.**

Sandbox defaults: workspace read/write (respecting `.cursorignore`), protected paths (`.git/config`, `.vscode`, sensitive configs), **network blocked by default**, writable temp dirs. Network policy has three modes — custom domains from `sandbox.json`, custom plus Cursor's defaults (package managers, language tools), or unrestricted. Implementation is Seatbelt (`sandbox-exec`) on macOS, Landlock on Linux (kernel 6.2+, seccomp fallback), AppArmor on some distros for Remote/CLI.

Sandboxed processes get `CURSOR_SANDBOX`, `CURSOR_ORIG_UID`, and `CURSOR_ORIG_GID`. The UID/GID pair matters for Docker workflows where the container needs the host user identity.

**Read Access** (Settings → Agents → Approvals & Execution, Cursor/Grok Build 3.23+): `System` (default) lets the agent read outside the workspace; `Workspace` asks first for outside reads unless on the Read Allowlist; set per project via `readBoundary` / `additionalReadPaths` in `sandbox.json`. Auto-review's classifier uses Gemini 3.5 Flash Lite with a Haiku fallback; blocking the fallback model via enterprise model controls can disable Auto-review. A team Auto-review configuration in the dashboard overrides user/project `permissions.json`.

For isolation architecture and egress control beyond Cursor's own mechanics, defer to the `sandboxing` sibling.

## Rules: `.cursor/rules/*.mdc`

```
.cursor/rules/
  rule-name.mdc        # recognized
  plain-file.md        # IGNORED — wrong extension
  frontend/
    components.mdc     # folders are fine
```

```yaml
---
description: "Purpose of this rule"
alwaysApply: false
globs: src/**/*.tsx, src/**/*.ts
---
```

| Rule type | Trigger | Frontmatter |
|---|---|---|
| Always Apply | Every chat session | `alwaysApply: true` |
| Apply Intelligently | Agent judges relevance | `description` + `alwaysApply: false` |
| Apply to Specific Files | A file matches a glob | `globs` + `alwaysApply: false` |
| Apply Manually | Only when `@`-mentioned | Omit both `globs` and `description` |

`alwaysApply: true` wins outright — `globs` and `description` are ignored on that rule. Globs: `*` matches one filename segment, `**` recurses directories, and multiple patterns are comma-separated (`docs/**/*.md, docs/**/*.mdx`).

Keep each rule under 500 lines, split large ones across files, reference other files instead of pasting their content, and write concrete actionable guidance — not vague principles or duplicated codebase docs.

**`AGENTS.md`** is plain markdown with no frontmatter, placed at the project root or in subdirectories. Nested files are supported and **deeper instructions win** over parent directories. The CLI additionally loads root `AGENTS.md` and `CLAUDE.md` as rules.

Precedence when guidance conflicts: **Team Rules → Project Rules → User Rules** (earlier wins). Enterprise teams manage org-wide rules at `cursor.com/dashboard/team-content`.

Read `references/rules-and-context.md` for full rule mechanics, @-mention types, and indexing behavior.

## Context and indexing

`@`-mentions attach specific context: `@auth.ts` (file), `@src/components/` (folder), `@Terminals`, `@Past Chats`, `@Browser`, `@Commit (Diff of Working State)`, `@Branch (Diff with Main)`. Repeat `@` to attach several.

Guidance straight from the docs: use `@` when you know which files matter; **skip it when you do not** — Agent's own search finds relevant files.

Indexing builds embeddings **without storing raw source**: filenames obfuscated, chunks encrypted, file paths encrypted before transmission, code held in memory during indexing then discarded, decryption client-side at retrieval. **Instant Grep**, Cursor's search engine (documented as outperforming `ripgrep` on large codebases), runs automatically with regex and word-boundary matching.

Multi-root workspaces index all codebases automatically, but **worktrees are disabled** there and **Cloud Agents do not support multi-root workspaces** — flag this before recommending a multi-root setup to a cloud-agent user.

## Tab completions

Tab is the inline autocomplete: ghost text ahead of the cursor, driven by recent edits, surrounding code, and linter errors. It does multi-line edits (including inserting missing imports), **jump-in-file** (press Tab again after accepting to navigate to the predicted next edit), and **cross-file suggestions** surfaced in a portal window at the editor bottom.

Accept with `Tab`, reject with `Escape` or by continuing to type, accept word-by-word with `Cmd+→` / `Ctrl+→`. Remap via "Accept Cursor Tab Suggestions" in Keyboard Shortcuts.

Configure from the status indicator at the bottom-right: snooze for a duration, disable globally, or disable per file extension. Detailed settings under **Cursor Settings → Tab**.

## MCP configuration

Client side only — for the protocol, primitives, and writing servers use the `mcp` sibling.

```
.cursor/mcp.json     # project
~/.cursor/mcp.json   # global
```

```json
{
  "mcpServers": {
    "local-server": {
      "command": "python",
      "args": ["${workspaceFolder}/tools/mcp_server.py"],
      "env": { "API_KEY": "${env:API_KEY}" }
    },
    "remote-server": {
      "url": "https://api.example.com/mcp",
      "headers": { "API_KEY": "value" }
    }
  }
}
```

Transports: **stdio** (local, Cursor-managed, single user, manual auth), **SSE** and **Streamable HTTP** (local or remote, server-deployed, multi-user, OAuth).

Interpolation resolves in `command`, `args`, `env`, `url`, and `headers`: `${env:NAME}`, `${userHome}`, `${workspaceFolder}`, `${workspaceFolderBasename}`, `${pathSeparator}` / `${/}`. `envFile` is **stdio-only** — it does nothing on a remote server entry.

OAuth uses an `auth` block (`CLIENT_ID` required, `CLIENT_SECRET` optional for confidential clients, `scopes` optional). Server authors must register both static redirect URLs if users authenticate from both surfaces: `https://www.cursor.com/agents/mcp/oauth/callback` (web/cloud) and `http://localhost:8787/callback` (desktop).

Debug via Output panel (`Cmd+Shift+U`) → **MCP Logs**. Server failures are isolated — one crashing server does not affect others.

Read `references/mcp-config.md` for the full field tables, distribution paths (marketplace, extension API, enterprise dashboard), and troubleshooting.

## Hooks

Hooks are spawned processes speaking JSON over stdio that observe, block, or modify the agent loop. Config is `hooks.json`; Cursor **hot-reloads it on save**.

```json
{
  "version": 1,
  "hooks": {
    "afterFileEdit": [
      { "command": ".cursor/hooks/format.sh", "timeout": 30, "failClosed": false }
    ]
  }
}
```

Precedence, highest first: **Enterprise → Team → Project → User**. Project hooks are `<repo>/.cursor/hooks.json` with paths relative to the project root; user hooks are `~/.cursor/hooks.json` with paths relative to `~/.cursor/`. Getting that relative-path base wrong is a common "hook never fires" cause. `chmod +x` the scripts.

Exit codes: `0` = success (stdout JSON used), **`2` = block the action**, anything else **fails open**. Set `failClosed: true` when a hook failing must not silently allow the action.

Key events — lifecycle `sessionStart`/`sessionEnd`; tools `preToolUse`/`postToolUse`/`postToolUseFailure`; subagents `subagentStart`/`subagentStop`; shell and MCP `beforeShellExecution`/`afterShellExecution`/`beforeMCPExecution`/`afterMCPExecution`; files `beforeReadFile`/`afterFileEdit`; workflow `beforeSubmitPrompt`/`preCompact`/`stop`/`afterAgentResponse`/`afterAgentThought`; Tab `beforeTabFileRead`/`afterTabFileEdit`; app `workspaceOpen`.

Cloud agents run **command-based hooks only**, from project `.cursor/hooks.json` (team/enterprise hooks also load). Not available there: `sessionStart`, `sessionEnd`, MCP hooks, Tab hooks, `workspaceOpen`, and any user-level hook.

Read `references/hooks.md` before writing a hook — it carries every event, matcher values, prompt-type hooks, I/O schemas, the auto-continue `stop` loop, and the hook environment variables.

## Cloud (background) agents

Cloud Agents run in **isolated Ubuntu VMs** with full dev environments, working for minutes or hours in parallel with independent internet access. Launch from Cursor Desktop ("Cloud" in the agent dropdown), the web app, the iOS app or Android PWA, a `@cursor` comment on a GitHub PR/issue (`@build` on Bitbucket PRs), `@Build` in Slack, Microsoft Teams, or Linear, the API, or scheduled Automations. Cloud Agents are now **multiplayer** (2026-12-07 changelog): on shared surfaces they run under team-owned service accounts, teammates in the same team can steer, and personal secrets/files/skills are not loaded. Agents can run multi-repo environments, on Ubuntu or Windows, or on **Self-Hosted Machines**. Cloud Agents and Automations require the Premium plan or above (or a Teams/Enterprise seat).

Agents attach videos, screenshots, and logs to pull requests so results can be validated without checking out the branch; remote desktop access allows direct testing.

Prerequisites: an account admin connects source control (GitHub, GitLab, Bitbucket Cloud, Azure DevOps) with **read-write** repository privileges; dependent repos and submodules need their own permissions; each user connects a personal source-control account to view shared runs.

```json
{
  "build": { "dockerfile": "Dockerfile", "context": ".." },
  "install": "pnpm install && ./custom_script.sh",
  "start": "sudo service docker start"
}
```

`.cursor/environment.json` sections: `build`, `install` (once per Build — **must be idempotent**, no long-running processes/DBs/Docker/dev servers), `start` (every boot), `terminals` (processes kept alive in shared tmux sessions), `snapshot`. Resolution order (first match wins; changed since August): **personal saved environment → team saved environment → repo `.cursor/environment.json`** (single-repo runs only; Self-Hosted Machine runs never read the file). New fields: `baseInstall` (beta, long-lived toolchains), `image`, `clone`, `repositoryDependencies`; `install` was formerly the "update script".

Secrets live in the dashboard Secrets tab, never the repo — environment-scoped or standard/global, plus AWS IAM role assumption via `CURSOR_AWS_ASSUME_IAM_ROLE_ARN` and TOTP via a stored shared secret.

**Pricing:** cloud agents are charged at API pricing for the selected model, scaling with the selected context window; users set a spend limit on first activation.

Read `references/cloud-agents-and-cli.md` for networking (Tailscale userspace mode, Cloudflare Tunnel, Docker-in-agent), secrets detail, and the full CLI surface.

## CLI and headless CI

```bash
curl https://cursor.com/install -fsS | bash            # macOS/Linux/WSL; installs `agent` (primary) and `cursor-agent` (legacy name)
irm 'https://cursor.com/install?win32=true' | iex      # Windows PowerShell

agent "refactor the auth module to use JWT tokens"     # interactive with an objective
agent ls | agent resume | agent --resume="chat-id"     # session history
agent --mode=plan --worktree feature-x                 # isolated worktree
agent -p "review this diff" --output-format json       # headless
```

Modes map to the IDE: **Agent** (default, full tools), **Plan** (`--plan` / `/plan`), **Ask** (`--mode=ask`, read-only). Cycle with `Shift+Tab`.

Prefixing a prompt with `&` hands the task off to a **Cloud Agent** for background processing.

In headless mode, `--force` (alias `--yolo`) lets the agent write files directly; **without it changes are only proposed**. `--output-format` is `text` (default, final answer only), `json` (structured), or `stream-json` (message-level progress). `--stream-partial-output` streams response deltas. CI requires `CURSOR_API_KEY`.

The CLI reads `.cursor/rules`, loads root `AGENTS.md` and `CLAUDE.md` as rules, and auto-detects `mcp.json`. Worktrees land in `~/.cursor/worktrees/<reponame>/<name>`.

The `agent` CLI docs (`cursor.com/docs/cli/*`) redirect to Grok Build pages. The current CLI is `grok`: install `curl -fsSL https://x.ai/cli/unified/install.sh | bash` (Windows: `irm https://x.ai/cli/unified/install.ps1 | iex`); headless `grok -p "..."` with `--output-format plain|json|streaming-json` and `--always-approve` (alias `--yolo`); `--allow`/`--deny`, `--sandbox`, `--max-turns`; `grok agent stdio` for ACP; sign-in via browser, `grok login --device-auth`, or `XAI_API_KEY`; config in `~/.grok/config.toml`; `grok update`. Add `--no-auto-update` in CI. The `agent` commands and flags above date from 2026-08-05 pages and are unverified against the unified CLI, including whether `CURSOR_API_KEY` still applies.

## Agent Review and Bugbot

Agent Review analyzes local changes in the editor. Trigger it automatically after each committed change (when enabled), by typing `/agent-review` in the agent input, or from the Source Control tab (all local modifications vs. the main branch). Current docs say configure it under **Settings → Source Control → Agent Review**.

Depth is **Quick** (fast, low-cost, minor changes and formatting) or **Deep** (thorough, higher-cost, complex logic, security-critical code, large refactors).

Repo-specific review guidelines go in **`BUGBOT.md`** files. Settings location moved over time (Agents → Agent Review, then Git & PRs, now documented as Source Control) — see `references/versions/3.11.md`.

Bugbot is billed usage-based on Pro and above, and is the agentic code-review offering bundled into Teams.

## Models, pools, and cost

Plans changed (docs.grok.com/build/agents-window/models-and-pricing, grok.com/pricing): Grok Build is sold through **The X Subscription** — Free, Plus ($8/mo), Premium ($30), Super ($100), Ultra ($200), plus Teams and Enterprise. Paid plans have **one weekly pool** of included usage (Plus 1x, Premium 4x, Super 15x, Ultra 50x) covering Grok 4.7, 4.6, 4.5 and Composer 2.5, shared across the editor, TUI, Cloud Agents, and Grok apps. Third-party models (Claude, GPT, Gemini, Muse) are available from Premium up at API list price from prepaid credit; Teams/Enterprise add the **Grok Build Token Rate** on eligible models. Cloud Agents/Automations/Bugbot start at Premium. The old Pro / Pro+ / Ultra / Start / Teams Standard-Premium plans are now "legacy plans" that keep their two monthly pools; Max Mode applies only to legacy request-based plans (+20%).

**Newest third-party models listed (2026-12-25):** Claude Opus 5.6 ($4 / $20 per 1M), Claude Sonnet 5.6 ($2 / $10), Claude Fable 5.2, GPT-6.3 Astra, Gemini Helium ($1.50 / $7.50).

**Auto modes:** Auto/Router optimizes for Cost, Balance, or Intelligence (Cursor Router announced 2026-07-22; now "Grok Build Router" on Teams/Enterprise, which picks among included and third-party models per request). Auto is not available on the Plus plan.

**Max Mode** extends a model's context window beyond the default and applies **only to legacy request-based plans**, billed at API rate **+20%**. Some current capabilities (for example Fast mode and 1M context on Claude Opus 5.6) require Max Mode on those legacy plans. On Teams/Enterprise the surcharge is the **Grok Build Token Rate** of $0.25 per million tokens on eligible third-party requests. Regional data residency adds a 10% uplift.

Prices checked 2026-12-25: https://docs.grok.com/build/agents-window/models-and-pricing

For cross-vendor model capability comparison and tier choice, defer to `model-selection`. Plan tiers and per-model rates as of 2026-12-25 are in `references/models-and-pricing.md`.

## Enterprise and privacy

**SSO:** SAML 2.0 with Okta, Azure AD, Google Workspace, OneLogin. Orgs can require SSO and disable password login; multi-team orgs share org-level SSO via Organizations. (The pricing page says "SAML/OIDC SSO"; the IAM docs page names only SAML 2.0 — treat standalone OIDC as unconfirmed.)

**SCIM 2.0** is Enterprise-plan-only and requires SSO enabled. It provisions on IdP group join, revokes immediately on departure, and syncs group changes; Organization Groups reuse directory groups across teams.

**RBAC:** three roles — Members, Admins, Unpaid Admins.

Admin dashboard controls: role-based permissions, model and MCP server allow/block lists, repository access controls, global agent execution settings, and analytics (adoption, per-team/individual usage, AI-assisted code stats) with API export.

**Privacy Mode** is enabled per team from the dashboard and can be **enforced** so members cannot disable it. Pair it with the MDM "Allowed Team IDs" policy to stop users signing into personal accounts on corporate devices — without that, enforcement has a hole.

Under Privacy Mode most models run under Cursor's **Zero Data Retention** agreements, so providers neither store nor train on inputs/outputs. **Exception: Claude Fable 5, 5.1 and 5.2 require data retention** — Anthropic stores inputs and outputs to run automatic and human harm-prevention reviews, and guardrail-tripping requests are routed to Claude Opus — and need explicit data-retention approval from an admin before use on Enterprise and Privacy-Mode teams. Privacy Mode is on by default for Enterprise teams. Surface this whenever a ZDR-committed org asks about those models.

Compliance posture: SOC 2 Type II, AIUC-1, ISO/IEC 27001:2022 and ISO/IEC 42001:2023 (reports and certificates via trust.cursor.com), at-least-annual third-party penetration testing, no infrastructure or subprocessors in China, published subprocessor list, MFA-enforced least-privilege access, CMEK, audit logging. Vulnerability reports go to security-reports@cursor.com, acknowledged within 5 business days.

**Hard limitation:** Cursor runs on AWS only — **no on-premises or VPC deployment** is available (per cursor.com/enterprise, re-confirmed 2026-12-14). Data residency is US-only per the current docs ("contact your account executive … to ask about other regions"; the August "EU/APAC in development" wording is gone). Say this plainly to any org with a residency or self-hosting requirement.

Training: Cursor does not use inputs or suggestions to train models, or permit third parties to, except when flagged for security review, explicitly reported as feedback, or explicitly agreed to.

Read `references/enterprise-and-privacy.md` for the full IAM, governance, and security-practice detail.

## Documentation gaps (do not fill from memory)

State these as unknown rather than guessing:

- **Memories** — no official page for a Memories feature distinct from Rules was findable on 2026-08-05 (direct URL attempts 404'd, `llms.txt` has zero "memor" hits, no changelog entry). Do not describe its storage, scope, or UI.
- **`.cursorignore`** — referenced by the agent/sandbox docs but its file format and precedence were never documented on a fetched page.
- **Per-model context windows** beyond those on the pricing page — per-model reference pages were not fetched.
- **Legacy `agent` CLI reference** — the cursor.com/docs/cli pages redirect to Grok Build pages; `agent` flags and their fate after the CLI 2.0 unification are unconfirmed since August.
- **Debug Mode and Design Mode**, and the browser/search/canvas tool pages — listed but not fetched.
- **Enterprise sub-pages** — admin-setup-guide, organizations, network-configuration, endpoint-security, llm-safety-and-controls, pooled-usage, compliance-and-monitoring, BAA, deployment-patterns, security-hardening. Admin API endpoints/schemas, service-account setup, and audit-log schema are unconfirmed.
- **Whether Privacy Mode changes indexing behavior** (e.g. skipping embeddings) is not stated on the indexing page.
- **IDE Ask mode** has no dedicated docs page; only the CLI `--mode=ask` is documented.

## Official Vendor Sources
Cite and fetch only these domains for Cursor; anything else needs owner vetting.
- Vendor: Anysphere (Cursor)
- Domains: `cursor.com`, `trust.cursor.com`, `docs.grok.com`, `grok.com`
- Key pages: https://cursor.com/security, https://cursor.com/privacy, https://trust.cursor.com/faq

## Post-Quantum Cryptography (PQC)

As of 2026-12, Cursor documents no PQC setting; the editor's traffic is decided by its embedded Chromium/Node TLS stack, and its version and default groups are not confirmed in a source verified here [UNVERIFIED]. Cloud/background agents run on Cursor-managed infrastructure whose TLS termination is not documented here [UNVERIFIED].

- Never assume a TLS-inspecting corporate proxy preserves hybrid `X25519MLKEM768`; verify the negotiated group on both legs (see `sandboxing`).
- Always treat each `.cursor/mcp.json` URL server as its own TLS endpoint to verify; stdio servers have no transport crypto.
- Verify with `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+).

Sources: https://cursor.com/security (fetched 2026-12-05; no PQC or TLS statement). Last verified 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference files

- `references/rules-and-context.md` — `.mdc` rule types and globs, AGENTS.md nesting, team/project/user precedence, @-mentions, codebase indexing and Instant Grep
- `references/agent-and-permissions.md` — Agent capabilities and checkpoints, Plan Mode workflow, Run Modes, `permissions.json`, sandboxing internals, Agent Review, Tab
- `references/hooks.md` — every hook event, matchers, command vs prompt hooks, I/O schemas, exit codes, env vars, cloud-agent limitations
- `references/mcp-config.md` — transports, field tables, interpolation, OAuth, distribution, troubleshooting
- `references/cloud-agents-and-cli.md` — cloud agent launch paths, `environment.json`, secrets, networking, CLI commands and headless/CI
- `references/enterprise-and-privacy.md` — SSO/SCIM/RBAC, admin controls, Privacy Mode and ZDR, security certifications, privacy policy
- `references/models-and-pricing.md` — plan tiers, usage pools, third-party rates, Max Mode, Auto modes, Cursor Token Rate
- `references/versions/3.11.md` — behavior gated on Cursor 3.11+
- `references/encryption.md` — storage and transport encryption, retention/CMEK, PQ status, actions and sources

## Diagnostic script

- `scripts/01-cursor-config-inventory.sh` — read-only inventory of which Cursor config files exist at enterprise/project/user scope (`mcp.json`, `hooks.json`, `permissions.json`, `.cursor/rules/*.mdc`, `environment.json`, `AGENTS.md`, `BUGBOT.md`) plus CLI presence. Run it first when a Cursor config "isn't applying".

## Sources

- https://docs.grok.com/build/agents-window/models-and-pricing (cursor.com/docs/models redirect target)
- https://docs.grok.com/build/overview (Terminal UI)
- https://docs.grok.com/build/agents-window/cloud-agent/configuration-in-code
- https://cursor.com/blog/joining-spacex
- https://cursor.com/changelog
- https://grok.com/pricing
- https://cursor.com/docs/get-started/installation
- https://cursor.com/docs/agent/overview
- https://cursor.com/docs/agent/modes
- https://cursor.com/docs/agent/plan-mode.md
- https://cursor.com/docs/agent/tools/terminal.md
- https://cursor.com/docs/agent/security/run-modes.md
- https://cursor.com/docs/agent/agent-review.md
- https://cursor.com/docs/agent/hooks
- https://cursor.com/docs/tab/overview
- https://cursor.com/docs/context/rules
- https://cursor.com/docs/context/@-symbols
- https://cursor.com/docs/context/codebase-indexing
- https://cursor.com/docs/context/mcp
- https://cursor.com/help/customization/context.md
- https://cursor.com/docs/mcp.md
- https://cursor.com/docs/hooks.md
- https://cursor.com/docs/background-agent
- https://cursor.com/docs/cloud-agent/setup.md
- https://cursor.com/help/ai-features/background-agents.md
- https://cursor.com/docs/cli/overview
- https://cursor.com/docs/cli/using.md
- https://cursor.com/docs/cli/headless.md
- https://cursor.com/docs/models
- https://cursor.com/docs/models-and-pricing.md
- https://cursor.com/pricing
- https://cursor.com/enterprise
- https://cursor.com/docs/enterprise/identity-and-access-management.md
- https://cursor.com/docs/enterprise/privacy-and-data-governance.md
- https://cursor.com/security
- https://cursor.com/privacy

Fetched: 2026-08-05
Re-verified 2026-12-14: cursor.com/docs/* (all redirect to docs.grok.com/build/...; fetched models-and-pricing, run-modes, rules, hooks, mcp, cloud-agent, cloud-agent/setup, cloud-agent/configuration-in-code, agent-review, enterprise IAM and privacy pages, TUI overview/modes/headless), cursor.com/changelog (pages 1-7), cursor.com/blog, cursor.com/install, cursor.com/enterprise, cursor.com/security, grok.com/pricing

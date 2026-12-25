# Rules, skills, custom agents, hooks, plugins, workflows

Load this when a rule, skill, subagent, hook or plugin does not load, when deciding where a customization belongs, or when writing `hooks.json`. For SKILL.md content authoring in general, use the `agent-skills` skill.

## Discovery: where Antigravity looks
> Source: https://antigravity.google/docs/customization-discovery

- Two scopes with the same layout: workspace `.agents/` (plus `AGENTS.md`, `GEMINI.md`) and personal `~/.gemini/config/` (plus `~/.gemini/AGENTS.md`, `~/.gemini/GEMINI.md`, and `~/.agents/skills/`). Personal customizations apply to both App and CLI.
- Workspace = folder where `agy` starts plus `--add-dir`/`/add-dir` folders. Antigravity also reads each parent up to the repo root (`.git`, or a non-colocated `.jj`). It never reads subfolders below the workspace (opening the repo root does not load `src/routes/AGENTS.md`).
- Scan depth is one level: `skills/<name>/SKILL.md`, `rules/<file>.md`, `agents/<name>.md` or `agents/<name>/agent.md`. Deeper items need a manifest.
- Versioned skills `skills/<package>/<version>/SKILL.md` resolve to the `stable` channel, else the highest SemVer; since 1.5.21 only one version loads.
- Legacy folder names `.agent/`, `_agents/`, `_agent/` are recognized; use `.agents/` for new work.
- Changes to rules and skills apply on the next turn; refresh the CLI's `/skills` list and slash commands with `/skills reload` or a new conversation.

## Discovery manifests
> Source: https://antigravity.google/docs/customization-discovery

- `skills.json`, `rules.json`, `agents.json`, `plugins.json` (and `workflows.json`) in any `.agents/` between workspace and repo root, or in `~/.gemini/config/`. They add to the standard folders.
- Fields: `entries[]` (`path`, `include_only[]`, `exclude[]`), `inherits[]` (other manifests), top-level `exclude[]` (hides matches everywhere).
- Patterns match by folder name, file name (with or without `.md`) or relative path (`database/migrate-schema`). Wildcards are NOT supported.
- Directory entries are non-recursive (since 1.2.10); use `include_only` for nested items. Leading `~`/`~/` expands since 1.5.30.
- Project manifest paths resolve from the folder containing `.agents/`, then the repo root. Personal `entries` resolve from `~/.gemini/config/`.
- Per-user folders in a shared repo: `.gemini/config.json` at the repo root with `{"personal_customization_dir": "people/{user}"}` (`{user}` from `USER`/`USERNAME`).

## Which skill or agent wins on a name clash
> Source: https://antigravity.google/docs/customization-discovery

1. CLI only: `~/.gemini/antigravity-cli/skills/` and `~/.gemini/skills/` beat everything and ignore manifest `exclude`.
2. Personal folder inside the repo (`personal_customization_dir`).
3. Workspace (including its manifests).
4. `~/.gemini/config/` (including personal manifests).
5. `~/.agents/skills/` (skills only).
6. Built-ins.

- Put a personal skill in `~/.gemini/config/skills/` to share it between App and CLI; the App does not read the two CLI-only folders.
- Plugin skills are namespaced `<plugin>:<skill>` internally, so they do not clash. Rules never replace each other; all are loaded.

## Rules
> Source: https://antigravity.google/docs/rules

- `AGENTS.md` / `GEMINI.md` (workspace, parents, `.agents/AGENTS.md`) and global `~/.gemini/{AGENTS,GEMINI}.md`, `~/.gemini/config/{AGENTS,GEMINI}.md` are always on and need no frontmatter.
- Every file in `rules/` MUST start with frontmatter with a valid `trigger`, or it is silently discarded (camelCase like `alwaysOn` is invalid):

```markdown
---
trigger: glob            # always_on | model_decision | glob | manual
description: "Protobuf compatibility rules."   # required for model_decision
globs: "*.proto, **/*.pb.go"                  # required for glob; quote leading *
---
```
- `manual` rules load only on `@`-mention, which the CLI does not support.
- Includes: `@[label](path)` inlines a file (frontmatter stripped); `@path` only rewrites to an absolute workspace path.
- Limits: 24,000 bytes per rule file (truncated after includes); all always-on/global rules share a 20,000-token budget, and the largest are demoted to `- <path>: <description>` pointers when over.

## Skills
> Source: https://antigravity.google/docs/skills

- Frontmatter: `description` required; `name` optional (defaults to folder name, lowercase-hyphen); `disable-slash-command: true` hides it from the `/` menu but keeps auto-use.
- Every skill becomes `/<skill-name>` in the CLI.
- Budgets: each on-demand file read returns at most 800 lines or 46,080 bytes; preloaded bodies truncate at 24,000 bytes; user skills, custom subagents, workflows and MCP tools share a 20,000-token customization budget (name, path, description per skill); within the same scope, skill, workflow and subagent summaries are evicted before MCP tools (1.6.4). Keep descriptions short.
- Gemini CLI workspace skills in `.gemini/skills/` are NOT recognized; move them to `.agents/skills/`.

## Custom agents (subagents)
> Source: https://antigravity.google/docs/subagents

- Markdown with YAML frontmatter at `.agents/agents/<name>.md`, `.agents/agents/<name>/agent.md`, or `~/.gemini/config/agents/`.
- Fields: `name`, `description`, `mainAgent`, `subagent` (true lets the main agent call it via `invoke_subagent`), `model` (`inherit`, `flash`, `pro`), `tools`, `commandExecutionPolicy` (sandbox default; `off`, `auto`, `eager`), `skills`, `inheritMcp`, `inheritCustomizations`, plus `excludeDefaultComponents`, `mcpServers`, `plugins`, `rules`, `agents`, `hooks`.
- Custom agents inherit ambient skills, rules and subagents by default (1.1.25). Local nesting depth is capped at 5 (1.6.4; previously 10); `--remote-agent` keeps its own limits.
- Run as the main agent with `--agent <name>` or `/agents`. Built-in agent names include `self`, `browser`, `research`, `deepagent`, `review-agent`.

## Hooks
> Source: https://antigravity.google/docs/hooks

- Files: workspace `.agents/hooks.json`, global `~/.gemini/config/hooks.json`, and plugin `hooks.json`. A `hooks` key in `settings.json` is ignored. `/hooks` lists loaded hooks and writes to the global file.
- Format: named groups, each with optional `enabled` and event arrays. `PreToolUse`/`PostToolUse` take `{matcher, hooks:[{type:"command", command, timeout}]}`; `SessionStart`, `PreInvocation`, `PostInvocation`, `Stop` take flat handler arrays (matcher ignored).

```json
{
  "block-force-push": {
    "PreToolUse": [
      { "matcher": "run_command",
        "hooks": [ { "type": "command", "command": "./scripts/deny-force-push.sh", "timeout": 10 } ] }
    ]
  }
}
```
- Matcher is a regex on tool names (`run_command`, `read_file`, `write_file`, `edit_file`, `search_web`, `call_mcp_tool|mcp_.*`, `browser_.*`). Retired names (`view_file`, `write_to_file`) are not rewritten.
- I/O: JSON on stdin (camelCase: `conversationId`, `workspacePaths`, `transcriptPath`, `modelName`, `hookEventName`, `cwd`, `rootConversationId` from CLI 1.5.22), JSON on stdout. Default timeout 30 s.
- `PreToolUse` output: `decision` = `allow` (default), `auto_approve`, `deny`, `ask`, `force_ask`, `deny_unless_prior_grant`; plus `reason`, `overwrite` (shallow arg merge), `permissionOverrides`.
- `PostToolUse` input has `result` (CLI 1.5.22+); output `overwriteResult` replaces tool output (CLI 1.5.21+), e.g. to redact secrets.
- `PreInvocation`/`PostInvocation`: `injectSteps` (`systemMessage`, `userMessage`, `errorMessage`), `terminationBehavior` (`terminate`; `force_continue` for PostInvocation). Inject only when content changes; injected steps stay in history.
- `Stop`: return `{"decision":"continue","reason":"..."}` to keep going; check `continuationActive` first to avoid loops.
- Fail-open (1.5.25+): user/workspace hooks that crash, time out, exit non-zero or print invalid JSON are ignored. Always make safety gates exit 0 and print `{"decision":"deny","reason":"..."}` even on internal errors. Admin-required hooks stay fail-closed.

## Plugins
> Source: https://antigravity.google/docs/plugins

- Location: `~/.gemini/config/plugins/<p>/` or `.agents/plugins/<p>/`. Manifest `plugin.json` at the root or in `.antigravity-plugin/` (or `.gemini-plugin/`); schema `https://antigravity.google/schemas/v1/plugin.json`; `name` is kebab-case. Other fields: displayName, description, version, logo, suggestedPrompts (max 3), skills, disabled, author, homepage, repository, license, keywords, extensions.
- Components: `skills/<n>/SKILL.md` (name must match folder; description up to 1,024 chars), `agents/<n>.md`, `rules/AGENTS.md` or `rules/<n>.md` with `trigger`, `hooks.json`, `mcp_config.json` (servers namespaced `<plugin>_<server>`). Path variables `${PLUGIN_ROOT}`, `${PLUGIN_DATA}`.
- A plugin whose MCP config declares `variables` installs disabled until values are filled in.
- Plugins installed in the App appear in the CLI. Agent Plugins spec 1.0.0 needs CLI v1.5.9+.
- `/plugin` shows a plugin's hooks for review before install or enable; confirm with `y` (1.6.2, 1.6.4).
- Agent Plugins 1.1.0 plugins with portable `hooks.json` load in local sessions (1.6.x); `/hooks` lists them read-only since 1.6.2.
- `agy plugin validate` also checks `auth.json` and `themes/*.json` (1.6.4).
- Always run `agy plugin validate --strict <path>` before publishing a plugin.

## Workflows, schedules, sidecars
> Source: https://antigravity.google/docs/dynamic-workflows
> Source: https://antigravity.google/docs/sidecars
> Source: https://antigravity.google/docs/migration/workflows-to-skills

- `/run-workflow <task>`: the agent writes a Python script using `phase()`, `log()`, `agent(prompt, schema, role, type_name, workspace, model)`, `parallel()`, `pipeline()`; you approve the exact script. Workspace `branch` gives each agent a Git worktree. A different interpreter: `ANTIGRAVITY_PYTHON` (Python 3.8+).
- Legacy Markdown workflows are deprecated; migrate to skills.
- `/schedule` runs inside the open conversation only. `/automation` and sidecars (`~/.gemini/config/sidecars/<id>/sidecar.json`, enabled in `config.json`) are App-only; for CLI cron, call `agy -p` from the system scheduler.
- `/learn` writes a `learning_proposal.md` for you to approve as rules/skills.

## Sources
- https://antigravity.google/docs/customization-discovery
- https://antigravity.google/docs/rules
- https://antigravity.google/docs/skills
- https://antigravity.google/docs/subagents
- https://antigravity.google/docs/hooks
- https://antigravity.google/docs/plugins
- https://antigravity.google/docs/dynamic-workflows
- https://antigravity.google/docs/sidecars
- https://antigravity.google/docs/migration/workflows-to-skills
- https://antigravity.google/docs/migration/claude-code
- https://antigravity.google/docs/learn/permissions-and-unattended-runs
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14. Re-verified 2026-12-25 against: repo CHANGELOG (other pages not re-read).

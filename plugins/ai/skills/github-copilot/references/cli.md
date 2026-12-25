# Copilot CLI reference

Read when working in the terminal with `copilot`: command surface, interactive slash commands, tool-approval flags, model providers, and keyboard shortcuts.

## What it is

> Source: https://docs.github.com/en/copilot/concepts/agents/copilot-cli/about-copilot-cli

A command-line interface giving direct terminal access to Copilot: "answer questions, write and debug code, and interact with GitHub.com" without leaving the terminal.

**Modes**

- **Interactive** — run bare `copilot` for a conversational session. Two sub-modes: standard ask/execute, and **plan mode** (toggle with `Shift+Tab`) where Copilot builds a structured implementation plan and asks clarifying questions before coding.
- **Programmatic** — `-p` / `--prompt` runs a task non-interactively and exits. This is the scripting/automation entry point.

**Task scope**: local development (code changes, file analysis, git operations, scaffolding new apps) and GitHub.com interactions (fetch work item details, create PRs, raise issues, review PR changes, manage workflows). Automatic context compression kicks in as a session approaches token limits.

**Operating systems**: Linux, macOS, Windows (PowerShell and WSL).

**Customization**: custom instructions, MCP servers, custom specialized agents, hooks, skills, and Copilot Memory (persistent repository understanding). Instruction and agent file formats are in `customization-files.md`.

## Security and tool approval

> Source: https://docs.github.com/en/copilot/concepts/agents/copilot-cli/about-copilot-cli

The docs are explicit: "Copilot can perform tasks on your behalf, such as executing or modifying files, or running shell commands."

Approval mechanisms:

| Mechanism | Scope |
|---|---|
| Single-use approval | One tool call |
| Session-wide approval | Rest of the session |
| `--allow-tool` | Named tool, no prompt |
| `--deny-tool` | Named tool, always refused |
| `--allow-all-tools` | Everything, no prompt |

Local and cloud-based sandboxing options are offered to mitigate the risk of automatic approvals. Treat `--allow-all-tools` as container-only; prefer an explicit `--allow-tool` list otherwise. For isolation mechanics, defer to the `sandboxing` sibling; for prompt-injection threat modeling, defer to `ai-security`.

## Models

> Source: https://docs.github.com/en/copilot/concepts/agents/copilot-cli/about-copilot-cli

Switch with the `/model` slash command or the `--model` flag. A self-hosted computer/VM can be registered as a custom environment with `copilot --host-environment "HOST-NAME"` (`--environment-host` was renamed). Latest models support **1M-token context windows** and configurable reasoning levels. **Custom model providers are supported via environment variables** — OpenAI-compatible endpoints, Azure OpenAI, Anthropic, and local instances such as Ollama.

## Top-level commands

> Source: https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference

| Command | Purpose |
|---|---|
| `copilot login [--host HOST]` | Authenticate via OAuth device flow |
| `copilot init` | Initialize Copilot custom instructions for the current repository |
| `/logout` (inside a session) | Sign out; there is no top-level `logout` subcommand |
| `copilot` | Launch the interactive interface |
| `copilot version` | Display version and check for updates |
| `copilot update` | Install the latest version |
| `copilot completion SHELL` | Enable tab completion for bash, zsh, or fish |
| `copilot plugin` | Manage plugins and marketplaces (list, enable, disable, uninstall). `copilot plugins` (plural) is a legacy alias |
| `copilot skill` | Manage agent skills (list, add, remove, enable, disable) |
| `copilot mcp` | Manage MCP server configurations (`copilot mcp list`) |
| `copilot instruction list [--json]` | List custom instruction sources (replaces retired `copilot plugins list --kind instruction`) |
| `copilot lsp list [--json]` | List configured language servers (replaces retired `copilot plugins list --kind lsp`) |
| `copilot config [KEY [VALUE]] [--list] [--global\|--repo\|--local]` | Read/change settings outside a session |
| `copilot sandbox ca` | Manage the sandbox proxy certificate authority |
| `copilot app` | Open the GitHub Copilot app in the current directory |
| `copilot help [TOPIC]` | Access documentation topics |
| `copilot sessions` | Manage saved sessions |
| `copilot memories import FILE` | Import memories from JSONL (`--dry-run` to validate) |
| `copilot workflow run NAME` | Run an extension's dynamic workflow (needs experimental mode) |

Run `copilot plugin list`, `copilot skill list`, `copilot mcp list`, `copilot instruction list --json`, or `/env` in a session first when a skill, MCP server, or instruction file appears not to load — they report what the CLI actually resolved rather than what the filesystem suggests. Note `copilot instruction list` resolves plugin instructions against global user settings only.

## Slash commands (inside interactive sessions)

> Source: https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference

**Context and navigation**

- `/add-dir PATH` — expand file access permissions
- `/cwd [PATH]` (alias `/cd`) — change or display the working directory
- `/env` — show loaded environment details (instructions, MCP servers, skills, agents, hooks, plugins, LSPs, extensions)

**Workflow**

- `/delegate [PROMPT]` — delegate changes to a remote repository with an AI-generated pull request (this is the CLI's handoff to the cloud agent)
- `/diff` — review local changes
- `/plan [PROMPT]` — create an implementation plan
- `/chronicle <standup|tips|improve|reindex|skills create|review|status>` — session history tools and skill proposals (`/charter` is no longer documented)
- `/goal [OBJECTIVE]`, `/autopilot` — start or refocus autopilot; `/worktree` / `/new worktree` — new Git worktree session
- `/remote [on|off]` — steer the session from another device; `/sandbox [config|status|policy|enable|disable]` — filesystem/network sandbox

**Session management**

- `/clear`, `/new`, `/reset [PROMPT]` — start a fresh conversation
- `/exit`, `/quit` — close the session
- `/resume` — open the session picker

**AI control**

- `/model [--session|--global|--repo|--local] [MODEL|auto TIER]` (alias `/models`) — select a model, reasoning effort, context window, or Auto tier
- `/limits` (`/limits set max-ai-credits VALUE`, `/limits unset`) — soft per-response AI-credit cap
- `/ask QUESTION` (alias `/btw`) — a quick side question that does not affect history

**Advanced**

- `/permissions [default|assisted|allow-all|show]` — permission mode; `/allow-all` and `/yolo` are aliases
- `/after [DELAY PROMPT]` — schedule a one-off task (experimental)
- `/every [INTERVAL] PROMPT` — schedule a recurring task (experimental)
- `/fleet [PROMPT]` — enable parallel subagent execution
- `/compact [FOCUS-INSTRUCTIONS]` — summarize the conversation to reduce token usage
- `/context` — show token-usage visualization

## Programmatic options (1.0.129)

> Source: `copilot --help` on 1.0.129; https://github.com/github/copilot-cli/blob/main/changelog.md

| Flag | Effect |
|---|---|
| `--output-format text\|json` | `json` is JSONL |
| `--assisted-approval` | A safety judge reviews permission requests in non-interactive runs; probabilistic, not a security boundary |
| `--decision boolean\|choice` | One-shot decision inference instead of the agent loop (with `-p`; `--choice` at least twice) |
| `--max-ai-credits N` | Session credit cap |
| `--sandbox` | OS-level sandbox for this run's shell commands |
| `--secret-env-vars` | Remove named variables from shell and MCP environments |
| `--trust-folder` | Trust the working directory's configuration for one prompt-mode session |

In non-interactive mode, a tool request that no allow rule (or `--assisted-approval`) approves is denied. Deny rules win over every allow, including `--allow-all`.

## Keyboard shortcuts

> Source: https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference

**Editing**: `Ctrl+A` / `Ctrl+E` (line start/end), `Ctrl+U` / `Ctrl+K` (delete to start/end), `Ctrl+W` (delete previous word), `Ctrl+G` (edit in external editor).

**Navigation**: `Ctrl+R` (reverse history search), `Ctrl+L` (clear screen), `↑` / `↓` (command history).

**Submission**: `Ctrl+Enter` / `Ctrl+Q` (queue a message while busy), `Shift+Enter` / `Option+Enter` (insert newline), `Tab` / `Ctrl+Y` (accept inline completion).

**Mode switching**: `Shift+Tab` (cycle standard / plan / autopilot), `Ctrl+X` then `/` (run a slash command mid-prompt), `$` (hand over to the native shell — **enterprise-configurable**, so it may be disabled by policy).

**Signals**: `Esc` (cancel; press twice to interrupt), `Ctrl+C` (clear input or exit; press twice), `Ctrl+D` (shutdown).

**Diff mode**: `hjkl` / arrow keys to navigate, `c` (comment), `s` (summary), `b` (toggle branches), `w` (hide whitespace), `r` (refresh).

**Timeline**: `Ctrl+F` (search), `Ctrl+O` (expand recent), `Ctrl+E` (expand all), `Ctrl+T` (toggle reasoning).

## Scripting patterns

> Derived from the sourced sections above; no separate source page.

Use `-p` for anything non-interactive, and pair it with an explicit tool allowlist so an unattended run can never sit waiting on an approval prompt:

```bash
copilot -p "run the test suite and summarize failures" --allow-tool <tool> --deny-tool <tool>
```

Audit-log caveat that matters for CI: GitHub's audit log does **not** capture client-session data such as local prompts. If CLI activity must be auditable, forward events to an internal logging service yourself — see `admin-and-governance.md`.

## Sources

- https://docs.github.com/en/copilot/concepts/agents/copilot-cli/about-copilot-cli
- https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference
- https://github.com/github/copilot-cli/blob/main/changelog.md
- https://github.blog/changelog/2026-10-28-work-from-anywhere-with-a-new-connected-copilot-cloud-experience/

Fetched: 2026-08-05
Re-verified 2026-12-14: https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-command-reference, https://docs.github.com/en/copilot/concepts/agents/copilot-cli/about-copilot-cli (fetched; modes/OS list not re-diffed line by line)
Re-verified 2026-12-25: CLI command reference (docs source), changelog, and `--help` on 1.0.129.

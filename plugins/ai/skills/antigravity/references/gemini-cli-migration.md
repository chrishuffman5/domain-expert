# Migrating from Gemini CLI (and other harnesses) to `agy`

Load this when someone moves from `gemini` to `agy`, asks why their Gemini CLI setup stopped working, or wants to import Claude Code, Codex or Cursor configuration.

## Timeline and who must move
> Source: https://developers.googleblog.com/an-important-update-transitioning-gemini-cli-to-antigravity-cli/
> Source: https://raw.githubusercontent.com/google-gemini/gemini-cli/main/README.md
> Source: https://geminicli.com/plans/

- 2026-05-19: Antigravity CLI announced as available to everyone.
- 2026-06-18: Gemini CLI and Gemini Code Assist IDE extensions stopped serving free (Code Assist for individuals) and Google AI Pro/Ultra users; those users moved to Antigravity CLI.
- Gemini CLI remains for Gemini Code Assist Standard/Enterprise and Code Assist for GitHub on Google Cloud, plus paid Gemini API / Vertex keys. Its README says it is not optimized for Gemini 4+.
- `gemini-api` (Gemini API CLI) is a separate stateless API CLI for scripts, not a coding harness.
- The blog promises no 1:1 parity; Agent Skills, Hooks, Subagents and Extensions (as plugins) carry over.

## First-launch migration
> Source: https://antigravity.google/docs/cli/gcli-migration

- On first `agy` launch with legacy Gemini CLI config present, a checklist offers: convert selected extensions and global configs, move session tokens into the OS keyring, map visual/rendering settings. Some themes and overlays are not supported.
- Gemini CLI `settings.json` keys are not documented as carried over beyond that visual mapping; re-create permission and approval behaviour with Antigravity `permissions` rules.

## Mapping table
> Source: https://antigravity.google/docs/cli/gcli-migration
> Source: https://antigravity.google/docs/install

| Gemini CLI | Antigravity CLI |
|---|---|
| `gemini` | `agy` |
| `gemini -p` | `agy -p` / `--print` / `--prompt` |
| Extensions in `~/.gemini/extensions/` | Plugins: `agy plugin import gemini` (commands become skills, MCP moves to `mcp_config.json`) |
| MCP in `~/.gemini/settings.json` | `~/.gemini/config/mcp_config.json` or `.agents/mcp_config.json` |
| `url` / `httpUrl` for remote servers | `serverUrl` (`url` still accepted; `httpUrl` and SSE are not supported) |
| Workspace skills `.gemini/skills/` | MUST move to `.agents/skills/` |
| Global skills `~/.gemini/skills/` | Still read by the CLI (not by the App) |
| `GEMINI.md`, `AGENTS.md`, `~/.gemini/GEMINI.md` | Still read |
| `GEMINI_API_KEY` alone, `GOOGLE_API_KEY`, `.env` | Needs `"modelProvider": "gemini"` + `GEMINI_API_KEY`; `GOOGLE_API_KEY` and `.env` are ignored |
| Settings in `~/.gemini/settings.json` | `~/.gemini/antigravity-cli/settings.json` |

- Both tools use `~/.gemini/` as the parent directory. Whether running `gemini` and `agy` side by side is supported: docs do not state it.
- OpenTelemetry/OTLP token export like Gemini CLI's: docs do not state an equivalent (open feature request #366).

## Importing other harnesses
> Source: https://antigravity.google/docs/migration/claude-code
> Source: https://antigravity.google/docs/learn/extending-antigravity

- `/migrate-agent-settings` (built-in skill, App and CLI) discovers MCP servers, skills, slash commands, subagents and instruction files from Claude Code, Codex, Cursor and Gemini CLI and writes them into one reversible plugin (default name `migrated-settings`) under `~/.gemini/config/plugins/<name>/`. Originals are never modified.
- Claude Code specifics: `~/.claude.json` and `.mcp.json` MCP servers -> `mcp_config.json`; `~/.claude/skills` and `~/.claude/commands/*.md` -> skills (`$ARGUMENTS`/`$1` rewritten into prose); `~/.claude/agents/*.md` -> agents with `subagent: true`, tools mapped (`Read/Glob/Grep` -> `read_file`, `Edit/MultiEdit` -> `edit_file`, `Write` -> `write_file`, `Bash` -> `run_command`, `manage_task`, `WebSearch/WebFetch` -> `search_web`); `~/.claude/CLAUDE.md` -> `rules/claude.md` (`always_on`). Name clashes get a `claude-` prefix.
- Not migrated: Claude Code hooks and permissions in `~/.claude/settings.json`, legacy SSE MCP servers, instruction files over 24 KB (split them).
- Claude Code plugins: `agy plugin import claude` (enabled user-scope installs; project/local scope skipped), or pass a plugin directory path. `agy plugin import` with no argument imports Claude Code and Gemini CLI together; `--force` re-imports.
- Revert: `agy plugin disable <name>` or `agy plugin uninstall <name>`.
- If a plugin declares MCP `variables`, it installs disabled until you fill them in.

## Sources
- https://developers.googleblog.com/an-important-update-transitioning-gemini-cli-to-antigravity-cli/ (vendor blog)
- https://raw.githubusercontent.com/google-gemini/gemini-cli/main/README.md
- https://geminicli.com/plans/
- https://antigravity.google/docs/cli/gcli-migration
- https://antigravity.google/docs/install
- https://antigravity.google/docs/migration/claude-code
- https://antigravity.google/docs/learn/extending-antigravity
- https://antigravity.google/docs/plugins
- https://api.github.com/repos/google-antigravity/antigravity-cli/issues/366 (feature request)

Fetched: 2026-12-14

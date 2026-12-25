# `agy` flags and subcommands

Load this for exact launch flags, defaults, and shell subcommands (`agy plugin`, `agy mcp`, `agy conversations`, `agy remote-control`, `agy acp`, ...).

## Launch flags
> Source: https://antigravity.google/docs/cli/reference
> Source: https://antigravity.google/docs/cli/headless

| Flag | Default | Meaning |
|---|---|---|
| `--mode <m>` | `""` | `accept-edits`, `auto`, `plan` (empty = default mode). `auto` needs v1.3.5+ on macOS/Linux or v1.4.4+ on Windows, an available sandbox, and a personal account |
| `--model <id or label>` | saved setting | Model ID (`gemini-4-neon-xhigh`) or display name (`"Orchestrator (Neon)"`); list with `agy models` |
| `--effort <level>` | model default | `low`, `medium`, `high`, `xhigh`, `max` (per model); applies to this run only, not saved |
| `--agent <name>` | - | Custom agent as the main agent; list with `agy agents` |
| `--add-dir <path>` | `[]` | Extra workspace folder; repeatable |
| `-c`, `--continue` | false | Resume the latest conversation for this workspace |
| `--conversation <id>` | - | Resume by ID; aliases `-r`/`--resume` since 1.5.16 |
| `-i`, `--prompt-interactive <p>` | - | Start interactive with a first prompt |
| `-p`, `--print`, `--prompt <p>` | - | Headless one-shot (see headless-and-ci.md) |
| `--output-format` | `text` | `text`, `json`, `stream-json` |
| `--input-format` | `text` | `stream-json` requires `--output-format stream-json` |
| `--json-schema <schema or file>` | - | Structured output; use an object-rooted schema |
| `--print-timeout <dur>` | `0s` (no limit) | Headless turn limit, e.g. `10m` |
| `--disable-slash-commands` | false | Treat `/...` as plain text |
| `--sandbox` | false | Force the terminal sandbox on; no effect where the sandbox is unavailable (1.4.4+) |
| `--settings <json or file>` | `""` | Inline JSON starting with `{` or a file path; session-only overrides, schema-validated |
| `--dangerously-skip-permissions` | false | Approve every tool call and turn the sandbox off (Deny rules still apply) |
| `--hub`, `--hub-port <n>` | false, 0 | Serve the local Web UI instead of the TUI (default port 4400; 1.6.0+) |
| `--server`, `--no-server` | false | Use or bypass the shared local server (1.6.0+) |
| `--remote-control` | false | Open a Remote Control tunnel for this session |
| `--remote-agent` | false | Run the conversation as a cloud Remote Agent (1.4.12+) |
| `--project <id>` / `--new-project` | - / false | Project selection (used with `--remote-agent`) |
| `--log-file <path>` | - | Write the log elsewhere |

- `--permission-mode` is NOT a flag; use `--mode`.
- `/planning` and `/fast` were removed in 1.1.0.
- Flags override settings.json for the session only; `/config` shows e.g. "on (overridden by --sandbox)".

## Subcommands
> Source: https://antigravity.google/docs/cli/reference
> Source: https://antigravity.google/docs/cli/conversations
> Source: https://antigravity.google/docs/plugins
> Source: https://antigravity.google/docs/mcp

| Command | Purpose |
|---|---|
| `agy agentview` | Agent View (1.6.0+) |
| `agy server start\|status\|stop\|restart\|run` | Shared local CLI server (1.6.0+) |
| `agy acp` | Agent Client Protocol stdio server for editors (Zed, JetBrains, custom); `agy acp --help` for its options |
| `agy agents` (alias `agent`) | List custom agents |
| `agy changelog` | Print release notes (also `agy -p "/changelog"`, no quota used) |
| `agy conversations list\|clean\|compact` | Manage saved conversations on disk |
| `agy help` | Help |
| `agy install [--dir]` | Configure PATH and shell (run by the installer) |
| `agy login [--no-browser\|--status]`, `agy logout` | Sign in/out |
| `agy mcp add\|remove\|list\|enable\|disable` | Manage MCP servers |
| `agy mic-serve [--addr host:port]` | Serve the local microphone for voice over SSH (default `127.0.0.1:4713`) |
| `agy models` | List model identifiers available to the account |
| `agy plugin` (alias `plugins`) | `install`, `uninstall`, `list [--json]`, `enable`, `disable`, `import [gemini\|claude] [--force]`, `validate [--strict] [--json] <path>` |
| `agy remote-control start [--name n]\|status\|stop` | Always-on Remote Control daemon |
| `agy update` | Update the CLI |
| `agy usage [--json\|--output-format f]` | Quota rows (v1.5.22+) |

### `agy mcp add`
- Form: `agy mcp add [flags] <name> <commandOrUrl> [args...]`.
- Flags: `-t/--type stdio|http` (http is auto-detected from a URL), `-e/--env KEY=value`, `-H/--header "Key: Value"`, and `--` to stop flag parsing before server args.

### `agy conversations`
- `list [--sort size|age] [--limit N]`: defaults `size`, 20; `--limit 0` shows all. STATUS is `active` when open in another CLI/App process. Read-only.
- `clean` needs a rule filter (`--older-than 30d`, `--keep-recent N`, `--min-size 100MB`) or explicit IDs, never both. `--dry-run` previews; non-interactive shells refuse to delete without `--yes`/`-y`. Subagent trees are deleted bottom-up; artifacts are kept.
- `compact [ids] [--dry-run] [--undo <id>] [--delete-backups [id]] [--yes]`: by default picks idle SQLite conversations >= 10 MB, unmodified for 10 minutes, not open elsewhere, without an existing backup. Originals move to `conversations_precompact/`; `--undo` discards turns added after compaction.
- Conversations live in `~/.gemini/antigravity-cli/conversations` (SQLite since 1.0.4). Since 1.5.15 the CLI no longer prunes beyond the 500 most recent.

### `agy plugin`
- `install` takes a marketplace name (defaults to `@antigravity-plugins-official`; also `@antigravity-plugins-partners`), a GitHub URL (subpaths allowed), or a local path.
- `import` with no argument imports both Gemini CLI extensions (`~/.gemini/extensions/`) and Claude Code plugins (enabled user-scope installs under `~/.claude/plugins/`); `--force` re-imports.
- `validate` severities: error (non-zero exit), warning (non-zero only with `--strict`), note.

### `agy acp` (editor integration)
- Zed: `agent_servers.Antigravity = {"type":"custom","command":"agy","args":["acp"]}`.
- ACP clients use the same hook locations as the CLI. Since 1.5.26 ACP client MCP servers load lazily via `call_mcp_tool`; 1.5.30 fixed ACP ignoring saved `permissions` rules.

## Sources
- https://antigravity.google/docs/cli/reference
- https://antigravity.google/docs/cli/headless
- https://antigravity.google/docs/cli/conversations
- https://antigravity.google/docs/cli/commands/changelog
- https://antigravity.google/docs/cli/commands/voice
- https://antigravity.google/docs/plugins
- https://antigravity.google/docs/migration/claude-code
- https://antigravity.google/docs/mcp
- https://antigravity.google/docs/hooks
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14. Re-verified 2026-12-25 against: CLI reference (other pages not re-read).

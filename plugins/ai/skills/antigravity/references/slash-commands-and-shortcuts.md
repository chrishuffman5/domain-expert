# Slash commands, keybindings, prompt helpers, status line

Load this for an interactive-TUI question: which slash command does X, default keys, rebinding keys, vim mode, status line or window-title scripts, rewind vs fork.

## Slash commands (CLI)
> Source: https://antigravity.google/docs/cli/reference
> Source: https://antigravity.google/docs/slash-commands

| Command (aliases) | What it does |
|---|---|
| `/add-dir <path>` | Add a workspace folder |
| `/agents` | Agent Manager: pick custom agent, monitor subagents |
| `/agy-customizations [request]` | Load the built-in customization guide, then act on the request |
| `/antigravity-guide [q]` | Answer from the official docs |
| `/artifact` | Artifact review picker (also Ctrl+R) |
| `/boost <task>` | Multi-agent deep reasoning (paid plans) |
| `/browser <task>` | Browser subagent (Chrome v144+ with remote debugging in the CLI) |
| `/btw <q>` | Side question in a read-only fork |
| `/changelog` | Release notes |
| `/clear` (`/new`) | New conversation |
| `/codesearch` (`/cs`, `/search`) | REMOVED in 1.5.28; prints a removal notice. Ask the agent to search instead |
| `/compact [msg]` | Summarize into a checkpoint, optionally continue with `msg` |
| `/config` (`/settings`) | Settings panel |
| `/context` | Context-window usage panel |
| `/copy [n\|btw]` | Copy a response |
| `/credentials [list\|delete <id>]` (`/creds`) | Manage stored credentials |
| `/credits` | AI credit balance |
| `/detach` | Leave a shared-server session running (1.6.0+) |
| `/diff` | Interactive diff viewer |
| `/effort [level]` | Set and persist reasoning effort (v1.2.11+) |
| `/exit` (`/quit`) | Quit |
| `/feedback` | Send feedback |
| `/fork [project_id]` (`/branch`) | Branch the conversation (not files); prints `/resume <id>` to go back |
| `/goal <objective>` | Keep working until the goal is verified |
| `/grill-me [task]` | Interview first; combine as `/plan /grill-me <task>` |
| `/help` | Help (also shows the log path) |
| `/hooks` | Show hooks; writes go to `~/.gemini/config/hooks.json` |
| `/keybindings` | Edit keybindings |
| `/learn [instr]` | Propose rules/skills from the session (`learning_proposal.md`) |
| `/logout` | Sign out (no effect in Gemini API key mode) |
| `/mcp` | MCP Servers panel |
| `/migrate-agent-settings` | Import Claude Code, Codex, Cursor, Gemini CLI setups into one plugin |
| `/model [model] [prompt]` | Pick model; with a prompt, run one prompt on another model |
| `/open <path>` | Open a file |
| `/permissions` | Rules panel with Project, Shared, Global scopes |
| `/plan [task]` | Read-only planning before edits |
| `/plugin` (`/plugins`) | Plugins panel and marketplace |
| `/projects` | Projects |
| `/rename <name>` | Rename conversation |
| `/remote-control [on\|off]` | Toggle a Remote Control tunnel |
| `/resume [id]` (`/switch`, `/conversation`) | Session picker; Ctrl+F toggles workspace grouping |
| `/rewind` (`/undo`) | Roll back the conversation AND revert file changes after that point |
| `/run-workflow <task>` | Dynamic Workflow (agent writes a Python orchestration script) |
| `/schedule <when> <task>` | Wake the agent later in this conversation (CLI must stay open) |
| `/skills` (`/skills reload`) | List or reload skills |
| `/statusline` | Status line on/off/command (`/statusline enable`, `/statusline delete`) |
| `/swarm <task>`, `/swarm board` | Named agents + verifier on a shared board |
| `/tasks` | Background tasks (also Ctrl+T) |
| `/teamwork <task>` | Long multi-milestone agent team (paid plans) |
| `/thinking [on\|off]` | Show thinking (saves `showThinking`) |
| `/title [on\|off]` | Custom terminal title on/off |
| `/theme` | Pick, import, create or delete colour schemes (1.6.0+ custom themes) |
| `/upgrade` | Upgrade plan (consumer accounts) |
| `/usage` (`/quota`) | Models & Quota panel |
| `/voice` | `live` or `dictate`; `/record` always dictates |

- Skills appear as `/<skill-name>` unless `disable-slash-command: true`. Skills cannot override built-ins or `/plugin`.
- CONFLICT: the slash-commands page says plugin skills appear without a plugin prefix; the Claude Code migration walkthrough invokes `/release-tools:deploy-check`. Check the `/` menu rather than assuming either form.
- Chain leading commands: `/plan /grill-me Design the webhook retry queue`; everything from the first non-command word is the prompt.
- App-only commands: `/automation`, `/generative_ui`, `/mcp-app-development`.
- Headless: `agy -p "/usage"`, `agy -p "/changelog"`, `agy -p "/effort"` (read-only; `-p "/effort low"` fails with `/effort takes no arguments`).

## Prompt helpers
> Source: https://antigravity.google/docs/cheatsheet

- `?` opens help, `!` runs a shell command (PowerShell by default on Windows), `@` mentions files or subagents (`@research:Name message` talks to a subagent directly). The CLI does not support `@`-mentioning rules.

## Default keybindings
> Source: https://antigravity.google/docs/cli/reference
> Source: https://antigravity.google/docs/cheatsheet

| Area | Keys |
|---|---|
| Global | Esc; Esc Esc on empty idle prompt = transcript mode (alt-screen) or chat-only rewind (inline), v1.5.19+; Ctrl+C interrupt (twice exits); Ctrl+D exit on empty prompt; Ctrl+L clear |
| Prompt | Enter submit; Shift+Enter, Ctrl+J, Alt+Enter or trailing `\` newline; Shift+Tab cycle mode; Ctrl+V / Alt+V paste (Alt+V on Windows); Ctrl+O toggle trajectory; Ctrl+R artifact review; Ctrl+G external editor (command editor when an approval is pending) |
| Subagents | Alt+J jump to waiting subagent; Ctrl+K approve its pending action; Alt+S swarm board; Alt+X dismiss; Alt+M alternate submit |
| Voice | F5 dictation; F6 live; Shift+F6 mute; F7 stop |
| Pickers | F2 rename; F4 delete; Ctrl+Z suspend; Ctrl+Y yank; Ctrl+Home/End; y/n confirm; Shift+A approve all artifacts |

- Transcript mode keys: `/` search (n / Shift+N), `[` `]` previous/next prompt, `r` rewind (files untouched), `j`/`k`, `g`/Shift+G, `q` close.
- `keybindings.json` at `~/.gemini/antigravity-cli/keybindings.json` maps action -> array of keys. `[]` disables a binding; `cli.exit`, `cli.escape`, `cli.enter` cannot be disabled. Delete the file to reset. Example action: `voice.start_dictation`.
- macOS Option acts as Alt by default (1.5.2); `AGY_CLI_MAC_OPTION_AS_ALT=0` reverts.

## Rewind, fork, compact, btw
> Source: https://antigravity.google/docs/fork
> Source: https://antigravity.google/docs/cli/conversations

| Goal | Use | Effect |
|---|---|---|
| Try an alternative, keep the original | `/fork` | New conversation ID; files untouched; not available headless or in Remote Agents |
| Quick side question | `/btw <q>` | Read-only fork; main history untouched |
| Free context | `/compact [msg]` | Summarize into checkpoint |
| Undo a wrong turn | `/rewind` | Drops later turns AND reverts files; use transcript mode `r` to keep files |

- Always commit or copy edits before `/rewind`; it reverts workspace files in the CLI.
- `/fork` branches conversation history, not the Git tree; use a branch/worktree or stash before conflicting edits.
- `agy -c` uses `~/.gemini/antigravity-cli/cache/last_conversations.json` (workspace path -> last conversation ID); if the ID no longer exists it starts fresh.

## Vim mode
> Source: https://antigravity.google/docs/cli/vim-editor-mode

- Enable with `/settings` > **Editor Mode** > `vim`, or `{"editorMode": "vim", "vimInsertFirst": false}`. Starts in NORMAL; `vimInsertFirst: true` starts in INSERT with bare Enter submitting.
- `editorMode` is unrelated to `editor` (the external program Ctrl+G launches).

## Status line and window title scripts
> Source: https://antigravity.google/docs/cli/statusline
> Source: https://antigravity.google/docs/cli/title

```json
{ "statusLine": { "type": "command", "command": "~/.gemini/antigravity-cli/statusline.sh" },
  "title":      { "type": "command", "command": "~/.gemini/antigravity-cli/title.sh" } }
```
- Runs via `sh -c` (`cmd /c` on Windows) with session-state JSON on stdin; stdout is shown. Leading `~` expands.
- `statusLine` properties: `command`, `type` (`command`), `padding` (0), `enabled` (true), `stack_with_default` (false). `title`: `command`, `type`, `enabled`.
- Always set these to objects, never `true`/`false` (a boolean is read as an object with no command, so nothing runs).
- Throttle: at most once per 300 ms, killed after 5 s; after 30 consecutive failures it is disabled for the session (`/statusline enable` retries).
- Payload fields include `cwd`, `conversation_id`, `model{id,display_name,effort}`, `context_window{...,used_percentage}`, `quota{<bucket>:{remaining_fraction,reset_in_seconds}}`, `agent_state`, `cycle_mode`, `sandbox.enabled`, `subagents[]`, `vim.mode`, `cost{total_usd,estimated}`, `email`, `plan_tier`. Since 1.6.4 `model.id` is the model ID, not the display label.
- Built-in indicators without a script: `"usageIndicators": ["context","quota","reset"]`.
- OSC 9;4 progress bars (1.5.28) are automatic in Ghostty, iTerm2 3.6.6+, Windows Terminal, ConEmu, and by default inside tmux (1.5.31+). Override with `AGY_CLI_OSC94=on|off`.

## Sources
- https://antigravity.google/docs/cli/reference
- https://antigravity.google/docs/slash-commands
- https://antigravity.google/docs/cheatsheet
- https://antigravity.google/docs/fork
- https://antigravity.google/docs/cli/conversations
- https://antigravity.google/docs/cli/commands/resume
- https://antigravity.google/docs/cli/commands/effort
- https://antigravity.google/docs/cli/vim-editor-mode
- https://antigravity.google/docs/cli/statusline
- https://antigravity.google/docs/cli/title
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14. Re-verified 2026-12-25 against: CLI reference and repo CHANGELOG (other pages not re-read).

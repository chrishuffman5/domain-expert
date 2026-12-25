# Hooks reference

Read before writing or debugging any hook. Covers every event, matcher semantics, handler types, exit-code behavior, the JSON output schema, per-event input fields, and common failure modes.

## Hook events

> Source: https://code.claude.com/docs/en/hooks.md

- **Once per session**: `SessionStart`, `SessionEnd`
- **Once per turn**: `UserPromptSubmit`, `Stop`, `StopFailure`, `Interrupt` (matcher `user` | `session` | `system`; no decision control)
- **Per tool call (agentic loop)**: `PreToolUse`, `PostToolUse`, `PostToolUseFailure`, `PostToolBatch`
- **Async/standalone**: `WorktreeCreate`, `WorktreeRemove`, `FileChanged`, `DirectoryAdded`, `CwdChanged`, `ConfigChange`, `InstructionsLoaded`, `Notification`, `MessageDisplay`
- **Permission & MCP**: `PermissionRequest`, `PermissionDenied`, `Elicitation`, `ElicitationResult`
- **Agent/team**: `SubagentStart`, `SubagentStop`, `TeammateIdle`, `TaskCreated`, `TaskCompleted`
- **Compaction**: `PreCompact`, `PostCompact`
- **Setup**: `Setup` (one-time, CLI-flag-triggered)
- **User commands**: `UserPromptExpansion` (slash command expansion, can block), `PreSkillShellCommand` (matcher `Bash` | `PowerShell`; can block a skill/command's inline shell commands as it loads; `prompt`/`agent` handlers cannot run here and block every matching command)
- **Model switching**: `PreModelSwitch` (matcher model name; can block via `permissionDecision` or `decision: "block"`), `PostModelSwitch` (context only)

`onFailure: "block"` (v2.1.295+, v2.1.328+ for `mcp_tool`) on a handler makes any hook failure (cannot start, exit other than 0/2, non-2xx HTTP, MCP error, timeout, invalid JSON) act like exit 2; it has no effect on `Stop`, `SubagentStop`, `TaskCompleted`, `TeammateIdle`, or async hooks.

## Config format

```json
{
  "hooks": {
    "EVENT_NAME": [
      {
        "matcher": "FILTER_PATTERN",
        "hooks": [
          {
            "type": "command|http|mcp_tool|prompt|agent",
            "if": "PermissionRule(pattern)",
            "timeout": 600,
            "statusMessage": "Custom message",
            "once": false,
            "onFailure": "continue|block"
          }
        ]
      }
    ]
  }
}
```

### Locations and scope

| Location | Scope | Shareable |
|---|---|---|
| `~/.claude/settings.json` | All projects | No |
| `.claude/settings.json` | Single project | Yes |
| `.claude/settings.local.json` | Single project (gitignored) | No |
| Managed policy settings | Org-wide | Yes |
| Plugin `hooks/hooks.json` | While plugin enabled | Yes |
| Skill/agent frontmatter | While component active | Yes |

Project-level hooks — including skill/agent frontmatter hooks in project files — require accepting the workspace-trust dialog before they run.

### Matcher patterns

| Pattern | Evaluated as |
|---|---|
| `"*"`, `""`, omitted | Match all |
| Only `[a-zA-Z0-9_\- ,\|]` chars | Exact string or `\|`/`,`-separated list, e.g. `Bash`, `Edit\|Write` (`FileChanged`/`StopFailure`: `\|` only) |
| Contains other chars | Unanchored JS regex, e.g. `^Notebook`, `mcp__memory__.*` |

Matcher values by event:

- `PreToolUse` / `PostToolUse` / `PostToolUseFailure` / `PermissionRequest` / `PermissionDenied` → tool name
- `SessionStart` → `startup` | `resume` | `clear` | `compact` | `fork`
- `Setup` → `init` | `maintenance`
- `SessionEnd` → `clear` | `resume` | `logout` | `prompt_input_exit` | `other`
- `Notification` → `permission_prompt` | `idle_prompt` | `auth_success` | `auth_storage_failure` | `elicitation_dialog` | `elicitation_url_dialog` | `elicitation_complete` | `elicitation_response` | `agent_needs_input` | `agent_completed` | `quota_auto_resume_fired` | `quota_auto_resume_stale`
- `PreSkillShellCommand` → `Bash` | `PowerShell`
- `SubagentStart` / `SubagentStop` → agent type name
- `PreCompact` / `PostCompact` → `manual` | `auto`
- `ConfigChange` → `user_settings` | `project_settings` | `local_settings` | `policy_settings` | `skills`
- `DirectoryAdded` → `slash_command` | `register_repo_root`
- `FileChanged` → literal filenames only
- `StopFailure` → `rate_limit` | `overloaded` | `authentication_failed` | etc.
- `InstructionsLoaded` → `session_start` | `nested_traversal` | `path_glob_match` | `include` | `compact`
- `UserPromptExpansion` → command/skill name
- `Elicitation` / `ElicitationResult` → MCP server name

No matcher support: `UserPromptSubmit`, `PostToolBatch`, `Stop`, `TeammateIdle`, `TaskCreated`, `TaskCompleted`, `WorktreeCreate`, `WorktreeRemove`, `MessageDisplay`, `CwdChanged`.

MCP tool matching: `mcp__<server>__<tool>`, `mcp__memory__.*` (all tools on a server), `mcp__.*__write.*`, `mcp__plugin_my-plugin_db__query` (plugin-scoped).

## Handler types

### `command`

```json
{ "type": "command", "command": "/path/to/script.sh", "args": [], "async": false, "asyncRewake": false, "shell": "bash" }
```

- `args` present → exec form: no shell interpretation, literal args, placeholders substituted as plain strings.
- `args` omitted → shell form: tokenized, expands `$VAR`, pipes, `&&`, globs.
- `shell`: `"bash"` (default; `powershell` on Windows without Git Bash) or `"powershell"`.
- `once` is honored only in skill frontmatter. `async` runs in background; `asyncRewake` runs in background and wakes on exit code 2 (implies async).

### `http`

```json
{ "type": "http", "url": "http://localhost:8080/hooks/pre-tool-use", "timeout": 30,
  "headers": { "Authorization": "Bearer $MY_TOKEN" }, "allowedEnvVars": ["MY_TOKEN"] }
```

2xx with empty body → success; 2xx plain text → success plus context; 2xx JSON → parsed as the output schema; non-2xx, connection failure, or timeout → non-blocking error.

### `mcp_tool`

```json
{ "type": "mcp_tool", "server": "my_server", "tool": "security_scan",
  "input": { "file_path": "${tool_input.file_path}" } }
```

Tool text output is treated like stdout; valid JSON is parsed as decisions. A disconnected server or `isError: true` is a non-blocking error.

### `prompt`

```json
{ "type": "prompt", "prompt": "Is this command safe to run? Command: $ARGUMENTS", "model": "claude-haiku-5-5" }
```

`$ARGUMENTS` is the hook input JSON as text. Default timeout 30s. The model returns a yes/no decision as JSON.

### `agent` (experimental)

```json
{ "type": "agent", "prompt": "Validate that $ARGUMENTS contains safe operations" }
```

Spawns a subagent with Read/Grep/Glob for verification. Default timeout 60s.

## Common input fields

Delivered on stdin for `command` hooks, as the POST body for `http` hooks:

```json
{
  "session_id": "abc123",
  "prompt_id": "550e8400-...",
  "transcript_path": "/home/user/.claude/.../transcript.jsonl",
  "cwd": "/home/user/my-project",
  "permission_mode": "default|plan|acceptEdits|auto|dontAsk|bypassPermissions",
  "effort": { "level": "low|medium|high|xhigh|max" },
  "hook_event_name": "PreToolUse",
  "agent_id": "subagent-123",
  "agent_type": "Explore|general-purpose|custom-name"
}
```

## Exit codes

| Code | Meaning | Behavior |
|---|---|---|
| 0 | Success | stdout parsed for JSON output; stderr → debug log |
| 2 | Blocking error | stdout/JSON ignored; stderr shown to Claude as an error |
| other | Non-blocking error | action proceeds; stderr preview in transcript |

**Blockable via exit 2**: `PreToolUse` (blocks tool), `PermissionRequest` (denies), `UserPromptSubmit` (blocks and erases prompt), `UserPromptExpansion` (blocks expansion), `Stop`/`SubagentStop` (prevents stop, continues), `TeammateIdle` (keeps working), `TaskCreated` (cancels the task), `PreModelSwitch` (cancels the switch), `PreSkillShellCommand` (blocks the inline shell), `WorktreeRemove` (fails removal if the directory remains), `TaskCompleted` (prevents completion), `ConfigChange` (blocks the change, except `policy_settings`), `PreCompact` (blocks compaction), `PostToolBatch` (stops before the next model call), `Elicitation` (denies), `ElicitationResult` (becomes decline), `WorktreeCreate` (any non-zero fails creation).

**Non-blocking / informational**: `PostToolUse`, `PostToolUseFailure` (tool already ran or failed — stderr is shown to Claude), `PermissionDenied` (use JSON `retry: true` instead), `Notification`, `SubagentStart`, `SessionStart`, `Setup`, `SessionEnd`, `CwdChanged`, `DirectoryAdded` (debug log only), `FileChanged`, `PostCompact`, `StopFailure` (output and code ignored), `InstructionsLoaded` (exit code ignored), `MessageDisplay`, `PostModelSwitch`, `Interrupt`.

## JSON output schema (exit 0)

```json
{
  "continue": true,
  "stopReason": "Optional stop message",
  "systemMessage": "Optional warning for user",
  "terminalSequence": "\u001b]777;notify;Title;Message\u0007",
  "decision": "block|allow",
  "reason": "Human-readable reason",
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "additionalContext": "Context for Claude",
    "permissionDecision": "allow|deny|ask|defer",
    "permissionDecisionReason": "Why this decision",
    "updatedInput": { "command": "..." },
    "updatedToolOutput": "Modified output",
    "displayContent": "Replacement display text",
    "worktreePath": "/path/to/worktree",
    "retry": true,
    "action": "accept|decline|cancel",
    "content": { "field": "value" }
  }
}
```

Universal fields: `continue` (default true; false stops all processing), `stopReason`, `systemMessage`, `terminalSequence` (allowlisted OSC 0/1/2 titles, OSC 9/99/777 notifications, and bare BEL only — CSI, palette, and OSC 8/52/1337 are rejected).

- **Top-level `decision` + `reason`** (block): `UserPromptSubmit`, `UserPromptExpansion`, `PostToolUse`, `PostToolUseFailure`, `PostToolBatch`, `Stop`, `SubagentStop`, `ConfigChange`, `PreCompact`, `TeammateIdle`, `TaskCreated`, `TaskCompleted`.
- **`hookSpecificOutput.permissionDecision`**: `PreToolUse` → `allow`/`deny`/`ask`/`defer`, plus `updatedInput` to modify tool arguments.
- **`hookSpecificOutput.decision.behavior`**: `PermissionRequest` → `allow`/`deny`, plus `updatedInput`.
- **`hookSpecificOutput.retry`**: `PermissionDenied` → `retry: true` lets the model retry.
- **`hookSpecificOutput.updatedToolOutput`**: `PostToolUse` replaces the tool result Claude sees.
- **Other**: `WorktreeCreate` → `worktreePath`; `Elicitation`/`ElicitationResult` → `action` + `content`; `MessageDisplay` → `displayContent` (display only — the transcript and Claude still see the original); `SessionStart` → `additionalContext`, `initialUserMessage`, `watchPaths`, `sessionTitle`, `reloadSkills`.

## Path placeholders

- `${CLAUDE_PROJECT_DIR}` — project root
- `${CLAUDE_PLUGIN_ROOT}` — plugin install directory
- `${CLAUDE_PLUGIN_DATA}` — plugin persistent data directory (survives updates)

Env vars exported to the hook subprocess: `CLAUDE_PROJECT_DIR`, `CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA`, `CLAUDE_CODE_REMOTE` (`"true"` in the web environment), `CLAUDE_CODE_BRIDGE_SESSION_ID`, `CLAUDE_EFFORT`, `CLAUDE_PLUGIN_OPTION_<KEY>`.

## Per-event input fields and examples

Every event also gets the common fields; only the event-specific ones are listed.

**`SessionStart`** — `source` (`startup|resume|clear|compact|fork`), optional `model`, `agent_type`, `session_title`; resumes add `seconds_since_last_response`, `context_tokens`, `prompt_cache_likely_expired`. Output can set `additionalContext`, `initialUserMessage`, `watchPaths`, `sessionTitle`, `reloadSkills`. It cannot block.

**`UserPromptSubmit`** — `prompt`. Default timeout 30s. It cannot rewrite the prompt: inject `additionalContext`, set `sessionTitle`, or block (`suppressOriginalPrompt` hides the text).

```json
{"hooks":{"UserPromptSubmit":[{"hooks":[{"type":"command","command":"git rev-parse --short HEAD | jq -nR '{hookSpecificOutput: {hookEventName: \"UserPromptSubmit\", additionalContext: \"Current commit: \\(input)\"}}'","timeout":5}]}]}}
```

**`UserPromptExpansion`** — `expansion_type`, `command_name`, `command_args`, `command_source`, `prompt`. Exit 2 or `decision: "block"` blocks the expansion.

**`PreToolUse`** — `tool_name`, `tool_input`, `tool_use_id`. The `if` field narrows matching, e.g. `"if": "Bash(rm *)"`; it is best-effort, so enforce with permission rules.

```bash
#!/bin/bash
COMMAND=$(jq -r '.tool_input.command')
if echo "$COMMAND" | grep -q 'rm -rf'; then
  jq -n '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:"Destructive command blocked"}}'
else
  exit 0
fi
```

```json
{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","if":"Bash(rm *)","command":"${CLAUDE_PROJECT_DIR}/.claude/hooks/block-rm.sh"}]}]}}
```

**`PostToolUse`** — adds `tool_response`, `duration_ms`. Exit 2 shows stderr to Claude (the tool already ran); `updatedToolOutput` replaces the result Claude sees.

```json
{"hooks":{"PostToolUse":[{"matcher":"Write|Edit","hooks":[{"type":"command","if":"Edit(*.ts)","command":"jq -r '.tool_input.file_path' | xargs eslint --fix","timeout":30}]}]}}
```

**`PostToolUseFailure`** — `error`, `is_interrupt`, `duration_ms` in place of `tool_response`.

**`PostToolBatch`** — `tool_calls` (each with `tool_name`, `tool_input`, `tool_use_id`, `tool_response`). Exit 2 or `decision: "block"` stops before the next model call.

**`Stop`** — `stop_hook_active`, `last_assistant_message`, `background_tasks`, `session_crons`. Exit 2 or `decision: "block"` + `reason` continues the conversation; after eight consecutive continuations without a tool call Claude Code ends the turn anyway.

**`SubagentStop`** — adds `agent_id`, `agent_type`, `agent_transcript_path`. Same decision semantics as `Stop`; frontmatter `Stop` hooks convert to `SubagentStop` at runtime.

**`PermissionRequest`** — `tool_name`, `tool_input`, `permission_suggestions`. Output `hookSpecificOutput.decision.behavior: allow|deny` plus `updatedInput`.

**`PermissionDenied`** — `tool_name`, `tool_input`, `tool_use_id`, `reason`; fires on auto-mode classifier denials. `hookSpecificOutput.retry: true` lets the model retry.

**`Notification`** — `message`, `notification_type`. No blocking.

**`WorktreeCreate`** — `name`. Command hooks print the worktree path on stdout; HTTP hooks return `hookSpecificOutput.worktreePath`. Any non-zero exit aborts creation.

**`WorktreeRemove`** — `worktree_path`.

**`FileChanged`** — `file_path`, `event` (`change|add|unlink`). The matcher builds the watch list from literal filenames; extend it with `watchPaths`.

```json
{"hooks":{"FileChanged":[{"matcher":".envrc|.env","hooks":[{"type":"command","command":"direnv allow"}]}]}}
```

**`CwdChanged`** — `old_cwd`, `new_cwd`. No matcher support.

**`DirectoryAdded`** — `directory`, `source` (`slash_command|register_repo_root`).

**`ConfigChange`** — `source`, `file_path`. Exit 2 or `decision: "block"` blocks the reload, except for `policy_settings`.

**`InstructionsLoaded`** — `file_path`, `memory_type`, `load_reason`. Informational; use it to see which CLAUDE.md and rules loaded and why.

**`PreCompact` / `PostCompact`** — `trigger` (`manual|auto`); `PreCompact` adds `custom_instructions`, `PostCompact` adds `compact_summary`. `PreCompact` can block.

**`PreModelSwitch`** — `from_model`, `to_model`, `requested_model`, `source`, cache and cost fields. **`PostModelSwitch`** adds context only.

**`Elicitation` / `ElicitationResult`** — `mcp_server_name`, `mode`, plus the request or the response (`action`, `content`). Output `hookSpecificOutput: {action: accept|decline|cancel, content}`.

**`MessageDisplay`** — `turn_id`, `message_id`, `index`, `final`, `delta` (batch of new lines). `displayContent` replaces on-screen text only. Default timeout 10s.

**`StopFailure`** — `error`, optional `error_details`, `last_assistant_message`. Matcher values: `rate_limit`, `overloaded`, `authentication_failed`, `oauth_org_not_allowed`, `account_on_hold`, `billing_error`, `invalid_request`, `model_not_found`, `server_error`, `max_output_tokens`, `cloud_credential_error`, `unknown`. Not blockable.

**`Interrupt`** — `source` (`user|session|system`), `reason`, optional `via`. Default timeout 30s.

**`TeammateIdle`** — `teammate_name`, `team_name`. Exit 2 or `decision: "block"` keeps the teammate working.

**`TaskCreated` / `TaskCompleted`** — `task_id`, `task_subject`, `task_description`, optional `teammate_name`, `team_name`. Exit 2 cancels creation or completion.

**`SessionEnd`** — `reason` (`clear|resume|logout|prompt_input_exit|other`). Default 1.5s budget, raised by per-hook `timeout` up to 60s (or `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS`).

**`Setup`** — `trigger` (`init|maintenance`), from `claude --init-only`, `-p --init`, or `-p --maintenance`. Cannot block.

## Hooks in skill/agent frontmatter

```yaml
---
name: secure-operations
description: Operations with checks
hooks:
  PreToolUse:
    - matcher: "Bash"
      hooks:
        - type: command
          command: "./scripts/security-check.sh"
---
```

Scoped to the component, run only while it is active, cleaned up on finish. Project-level subagent frontmatter hooks require workspace-trust acceptance (v2.1.218+).

## Controls and debugging

- Disable everything: `{"disableAllHooks": true}`. Only `disableAllHooks` in managed settings disables managed hooks; a user-level `true` wins over a project's `.claude/settings.json` (v2.1.353+) but not over `settings.local.json`.
- `/hooks` — read-only browser of all hook events, matchers, handler details, and source (User/Project/Local/Plugin/Session/Built-in).
- `claude --debug` or `claude --debug-file <path>` — writes hook execution details to the debug log (`CLAUDE_CODE_DEBUG_LOG_LEVEL=verbose` for matcher counts).

## Common issues

- **JSON validation failed** — a shell profile is printing text on startup; redirect that output to stderr in the profile.
- **Hook not running** — check the matcher and `if` condition via `/hooks`.
- **Exit code 2 doesn't block** — confirm the event supports blocking (see the table above).
- **Path placeholders not substituting** — use exec form with `args` for reliable substitution.
- **Env var not interpolated in an HTTP hook** — add the variable name to `allowedEnvVars`.

## Sources

- https://code.claude.com/docs/en/hooks.md

Fetched: 2026-08-05
Re-verified 2026-12-25: https://code.claude.com/docs/en/hooks.md

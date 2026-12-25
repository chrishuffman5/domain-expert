# Permissions, agent modes, terminal sandbox

Load this to write allow/ask/deny rules, choose a mode or preset, diagnose "sandbox unavailable", or decide whether `--dangerously-skip-permissions` is acceptable. For isolation architecture beyond Antigravity's built-ins (containers, egress proxies), use the `sandboxing` skill.

## Rule syntax
> Source: https://antigravity.google/docs/permissions

- Form `action(target)`, no space before `(`. Put rules in `permissions.allow|ask|deny` in settings.json or manage them with `/permissions` (Project, Shared, Global scopes).
- Actions: `read_file(path)`, `write_file(path)`, `read_url(host)`, `execute_url(host)`, `download_url` (App), `command(prefix)`, `unsandboxed(...)` (business/enterprise only; others get a warning and it is ignored), `mcp(server/tool)`, `mcp(server/*)`, `mcp(*)`.
- `command` matches by word prefix: `command(git)` allows `git status` and `git push`. Prefix `regex:` to make each token an anchored regex: `command(regex:npm run (build|lint|test))`.
- Exact match is required (no prefix) for command substitution, commands that set hijack-prone env vars (PATH, LD_*, GIT_SSH_COMMAND, ...), and every Windows shell (CLI v1.5.8+). On Windows use regex, e.g. `command(regex:rm -rf( .*)?)`.
- `write_file` implies read; denying read implies denying write. Windows paths are normalized.
- Priority: Deny > Ask > Allow. Since 1.6.2 a saved `allow` rule no longer overrides an `ask` rule for the same target unless you approve the action for the conversation. Deny rules still apply under `--dangerously-skip-permissions`.
- Since 1.4.9 approving `execute_url` for `www.google.com` no longer covers `mail.google.com`, `docs.google.com`, `drive.google.com`, `accounts.google.com`, `console.cloud.google.com`.

```json
"permissions": {
  "allow": ["command(git)", "command(regex:npm run (build|lint|test))", "write_file(/tmp/build-output)"],
  "deny":  ["command(rm -rf)", "command(regex:curl .*)", "command(sudo)", "write_file(.git/)", "write_file(/home/user/.ssh)"]
}
```

## Defaults
> Source: https://antigravity.google/docs/permissions
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

- Workspace read/write: allowed. URL fetches, MCP calls, non-workspace access: Ask (URL fetch changed to ask-first in 1.1.28). Shell commands: Ask outside auto mode.
- Approval prompt options: 1 Yes once / 2 always in this conversation / 3 persist to settings.json / 4 No.
- `toolPermission` presets: `request-review` (default), `proceed-in-sandbox`, `always-proceed`, `strict`. `strict` and `always-proceed` override auto mode.

## Agent modes
> Source: https://antigravity.google/docs/cli/modes
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

- Shift+Tab cycles `default` > `accept-edits` > `auto` > `plan`; set at launch with `--mode` or persist with `agentMode`.
- `plan` prepends `/plan` (read-only planning). A pending edit in default mode can be approved by switching mode with Shift+Tab; `f` opens the full diff.
- Since 1.5.7 the default with no saved `agentMode` is `auto` where available, including headless `-p`. Pin `"agentMode": ""` (Default) or pass `--mode` to keep the old behaviour.
- `auto` availability: macOS/Linux from 1.3.5, Windows from 1.4.4; needs a working sandbox; not available for business accounts.
- What auto allows: workspace edits, sandboxed or safe/reversible commands, outside-workspace reads (1.5.14+), outside-workspace edits inside a VCS repo or that only add content (1.5.16+). It always asks for protected paths: `.git`, `hooks.json`, `mcp_config.json`.

## Terminal sandbox
> Source: https://antigravity.google/docs/sandbox

| OS | Mechanism | Requirement |
|---|---|---|
| Linux | Kernel namespaces | Unprivileged user namespaces allowed (some containers block them) |
| macOS | `sandbox-exec` | - |
| Windows | AppContainer | Windows 11 24H2+ with the August 2026 update |

- CONFLICT (wording only): the enterprise page names `bubblewrap` (Linux) and `seatbelt` (macOS). Trust the sandbox page for mechanism.
- Enable with `enableTerminalSandbox: true`, `--sandbox`, or the `proceed-in-sandbox` preset.
- Blocked by default: `~/.ssh`, `.env`, `~/.git-credentials`, `~/.config` (or `XDG_CONFIG_HOME`; 1.5.10), `~/Library/Application Support` (1.3.3), Windows `AppData\Roaming`. Git/Go/npm/Python tool configs stay readable. On Windows, folders outside the profile are read-only.
- Network is off inside the sandbox; `read_url` grants form the allowlist. `sandboxProxy` routes sandboxed traffic through your own HTTP proxy (see settings.md).
- If the sandbox is unavailable (1.4.4+): `--sandbox` and `enableTerminalSandbox` are no-ops, `proceed-in-sandbox` behaves like `request-review`, `auto` is not offered, `/config` hides Sandbox Mode. Never assume isolation in a container until `/config` shows the sandbox on (statusline JSON `sandbox.enabled`).

## `--dangerously-skip-permissions`
> Source: https://antigravity.google/docs/learn/permissions-and-unattended-runs
> Source: https://antigravity.google/docs/cli/headless

- CLI equivalent of the App's Turbo/Always proceed: approves every tool call and turns the sandbox OFF. Deny rules and sensitive browser prompts still apply. 1.6.3 fixed a startup race where the flag could override admin controls; be on 1.6.3 or later in managed environments.
- Since 1.5.2 it blocks commands on the system denylist, and headless runs deny actions a Gemini Enterprise admin requires reviewed. Since 1.3.2 it no longer auto-approves `/plan` plans (set `artifactReviewPolicy`).
- Never use it outside a disposable, isolated environment. Prefer scoped `permissions.allow` rules plus the sandbox.

## Hooks as policy
> Source: https://antigravity.google/docs/hooks

- User/workspace `PreToolUse` hooks fail open since 1.5.25. A gate must exit 0 and print `{"decision":"deny","reason":"..."}` on every path, including its own errors (wrap it).
- `allow` only delegates to normal checks. Use `auto_approve` to skip a prompt.

## Security fixes worth knowing
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

- 1.5.8: sandbox network proxy bypass via percent-encoded paths; Windows always-allow rules bypassable via `cmd`/`powershell.exe`/`pwsh.exe`; Windows hook commands with double quotes silently skipped. Upgrade past 1.5.8 before trusting Windows rules.
- 1.5.14: Windows UNC/device paths in rules, `@` mentions, plugins could leak Windows credentials (changelog read was truncated; see the 1.5.14 entry).
- 1.0.9: exact-match hardening for PowerShell scripts and redirections; `.git` added to sandbox dangerous paths.

## Sources
- https://antigravity.google/docs/permissions
- https://antigravity.google/docs/sandbox
- https://antigravity.google/docs/cli/modes
- https://antigravity.google/docs/cli/headless
- https://antigravity.google/docs/learn/permissions-and-unattended-runs
- https://antigravity.google/docs/hooks
- https://antigravity.google/docs/enterprise
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14. Re-verified 2026-12-25 against: repo CHANGELOG (other pages not re-read).

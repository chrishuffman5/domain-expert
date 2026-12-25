# App vs CLI, Remote Control, Remote Agents, voice, browser

Load this when a question spans the Antigravity App and the CLI, or involves driving `agy` from another device, cloud Remote Agents, voice over SSH, or the `/browser` subagent.

## What App and CLI share
> Source: https://antigravity.google/docs/settings
> Source: https://antigravity.google/docs/customization-discovery
> Source: https://antigravity.google/docs/cli/conversations

| Shared | App only | CLI only |
|---|---|---|
| Sign-in (unified auth) | Built-in browser (personal accounts) | Headless `agy -p` |
| `~/.gemini/config/` customizations (rules, skills, agents, hooks, MCP, plugins) | MCP Apps UI | `/voice`, `agy mic-serve` |
| Plugins (installed in App appear in CLI) | BYOK Gemini API key in Settings | ACP server (`agy acp`) |
| Remote Control | Automations (`/automation`), sidecars | Vim editor mode |
| Voice defaults | SSH remote windows | Status line / title scripts |
| App conversations importable into CLI via the `/resume` picker **Other** tab (a copy) | Generative UI | `~/.gemini/antigravity-cli/skills/`, `~/.gemini/skills/` |

- UI settings are per surface: the CLI's `settings.json` does not change the App, and vice versa.
- Enterprise: App, CLI and IDE extensions support Gemini Enterprise; the standalone Antigravity IDE does not.

## Remote Control (drive a local `agy` from a browser)
> Source: https://antigravity.google/docs/remote-control

- Interactive: `/remote-control` (or `on`) in a session, or launch with `agy --remote-control`. Prints `Open https://antigravity.google.com/r/<instance-id>?p=c%2F<conversation-id> ...`. `/remote-control off` closes the tunnel. The tunnel dies with the process; each session gets its own hostname.
- New headless `-p` runs are left out of Remote Control lists, notifications and search until you take a turn in them interactively (1.6.x).
- Both surfaces stay in sync; approvals can be answered from either; settings can only be changed in the CLI.
- Always-on daemon: `agy remote-control start [--name "my-workstation"]`, `status`, `stop`. Registers a systemd user service (Linux, starts at boot), LaunchAgent (macOS, starts at login) or Scheduled Task (Windows; start-at-boot needs an Administrator prompt, otherwise starts at login).
- Rename: `--name` again, or edit `cliRemoteControlHostname` in `~/.gemini/config/config.json` and re-run `start`. `remoteControlHostname` is the App's entry, not the daemon's.
- Daemon logs: Linux `journalctl --user -u antigravity-cli-daemon -n 50`; macOS `~/Library/Logs/antigravity-cli-daemon.log`; Windows newest `cli-*.log` under `%USERPROFILE%\.gemini\antigravity-cli\log`.
- Errors: `Remote control is not enabled for your account.` (plan or admin policy; admin key `featureControls.remoteControlEnabled`). Not supported with ADC (1.3.3) or a Gemini API key (exit 2, 1.5.12). Repeated reconnects: an old script-installed daemon may compete; re-run `agy remote-control start` to remove it.

## Agent View, shared server, local Web UI (1.6.0+)
> Source: https://antigravity.google/docs/cli/reference
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

- `agy agentview [--needs-you]` or `Alt+[`: full-screen list of conversations.
- `agy server start|status|stop|restart|run`, `--server`/`--no-server`, `/detach`, and the **Shared Server** setting (`off` default, `attach`, `auto-start`): turns keep running after you detach.
- `--hub` and `--hub-port` (default 4400) serve the Web UI locally instead of the TUI. Keep it on loopback and tunnel with `ssh -L`; the CLI warns when it is bound to `0.0.0.0`.

## Remote Agents (cloud conversations)
> Source: https://antigravity.google/docs/remote-agents

- Pro/Ultra personal accounts. Start with `agy --remote-agent` (1.4.12+), with `--project`, `--new-project`, `-c`, `--conversation`.
- Not available there: print mode, `--conversation-path`, Gemini API key, `/fork`, `/voice live`, `@` messaging, local MCP servers, local plugins and local-only skills.
- Added in 1.6.x: `/diff` (1.6.3), `/rewind` and `/undo` (1.6.2), and `/btw` on consumer accounts (1.6.0).
- Rules and skills that do load: `AGENTS.md`/`GEMINI.md` and `.agents/skills` in attached GitHub repos, the persistent remote `~/.gemini`, skills uploaded in Customizations, built-in `/env-setup`. Environment setup file: `.agents/environment.json`.
- `/config` has **TUI** and **Remote Agent** tabs (renamed in 1.5.1). Remote Agent permission presets: `proceed-in-sandbox` and `always-proceed (turbo)`; `request review` was retired in 1.5.26.
- Inline attachments: 8 MiB per file (1.5.29; was 20 MB), rejected client-side.
- Remote conversations always use plan quota, never a BYOK key.

## Voice
> Source: https://antigravity.google/docs/cli/commands/voice

- `/voice live` or F6 for spoken conversation; `/voice dictate`, `/record` or F5 for dictation into the prompt (not auto-submitted). Not in print mode. Live voice is not for business/enterprise accounts; Business-licensed accounts have dictation when a dictation model is enabled.
- First use after the feature shipped may need `/logout` and a fresh sign-in for the new permission.
- Over SSH: run `agy mic-serve` locally (default `127.0.0.1:4713`; keep it on loopback), tunnel with `ssh -R 24713:127.0.0.1:4713 <host>`, then on the remote `ANTIGRAVITY_MIC=127.0.0.1:24713 agy`. Test with `timeout 5 nc 127.0.0.1 24713 > /tmp/mic.raw` (about 32 kB/s means audio flows).

## Browser subagent in the CLI
> Source: https://antigravity.google/docs/commands/browser

- `/browser <task>` drives Chrome v144+ with remote debugging enabled (`chrome://inspect/#remote-debugging`) through `npx chrome-devtools-mcp`. MP4 recording needs CLI v1.5.9+. The App uses its built-in browser instead.

## App-only features worth recognising
> Source: https://antigravity.google/docs/ssh
> Source: https://antigravity.google/docs/sidecars

- SSH remote windows: App v2.33.0+, remote 64-bit Linux with glibc 2.26+, server installed under `~/.antigravity-hub-server`; env vars `ANTIGRAVITY_SSH_BIN`, `ANTIGRAVITY_RESOLVING_ENVIRONMENT`.
- Sidecars and automations: `~/.gemini/config/sidecars/<id>/sidecar.json`, enabled per sidecar in `~/.gemini/config/config.json`; runtime data in `~/.gemini/antigravity/sidecar_data/`.
- App log (macOS): `~/Library/Logs/Antigravity/language_server.log`.

## Sources
- https://antigravity.google/docs/settings
- https://antigravity.google/docs/customization-discovery
- https://antigravity.google/docs/cli/conversations
- https://antigravity.google/docs/remote-control
- https://antigravity.google/docs/remote-agents
- https://antigravity.google/docs/cli/commands/voice
- https://antigravity.google/docs/commands/browser
- https://antigravity.google/docs/ssh
- https://antigravity.google/docs/sidecars
- https://antigravity.google/docs/models
- https://antigravity.google/docs/enterprise
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14. Re-verified 2026-12-25 against: CLI reference and repo CHANGELOG (other pages not re-read).

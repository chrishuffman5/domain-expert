# Troubleshooting `agy`

Load this when the user pastes an error string or describes a broken install, sign-in, sandbox, proxy, update or customization. Start with `scripts/01-antigravity-inventory.sh` to see what is installed and configured.

## Documented errors and fixes
> Source: https://antigravity.google/docs/cli/troubleshooting
> Source: https://antigravity.google/docs/pay-as-you-go
> Source: https://antigravity.google/docs/enterprise

| Symptom / exact text | Cause | Fix |
|---|---|---|
| `bash: agy: command not found` | Install dir not on PATH | Add `$HOME/.local/bin` (or `%LOCALAPPDATA%\agy\bin`) to PATH; restart the shell |
| `Error: failed to retrieve token: secret keyring is locked` | Locked/absent OS keyring | macOS: allow `agy` on Keychain item `Antigravity CLI`, or `security unlock-keychain` over SSH; Linux: `export $(dbus-launch)` |
| `Error: local pasteboard is empty or unreachable over SSH connection` | SSH does not forward the clipboard | iTerm2/Ghostty with OSC 52 clipboard access; tmux `set -s set-clipboard on` |
| `Warning: another background updater process is already active (update.lock)` | Stale updater lock or unwritable install dir | `rm -f ~/.gemini/antigravity-cli/updater/update.lock`; fix ownership; or `AGY_CLI_DISABLE_AUTO_UPDATE=true` |
| `agy update` connection error | Update hosts blocked | Allowlist the CLI updater host and `storage.googleapis.com/antigravity-public/` |
| `authentication required` in CI | No cached credentials | Use Gemini API key mode or ADC; or sign in once interactively as that user |
| CLI exits at startup about `GEMINI_API_KEY` | `modelProvider: "gemini"` without the env var | Export the key or remove `modelProvider` |
| Generic model error mid-session in API-key mode | Invalid/revoked key | Check the key in AI Studio |
| `Permission aiplatform.endpoints.predict denied` | Missing IAM role | Grant `roles/aiplatform.user`; enable billing and `aiplatform.googleapis.com` |
| `Selected model is not supported in the selected location` | Region/model mismatch | Sign out/in with another region or model |
| No licenses at sign-in | License or AI developer tools not enabled for the region | Admin assigns license and enables AI developer tools for `global`/`us`/`eu` |
| `x509` certificate mismatch in `us`/`eu` | Private Google Access / PSC wildcard cert | PSC regional endpoints + private DNS; keep `businessaicode.googleapis.com` and `cloudcode-pa.googleapis.com` reachable |
| `PERMISSION_DENIED` with WIF | Picked **Continue with Google Cloud** | Use **Use advanced SSO config** and the provider resource name |
| `Remote control is not enabled for your account.` | Plan or org policy | Check plan; ask admin |
| `invalid model selection (--model "x" ...)` (exit 1) | Unknown model ID | `agy models` |

## Logs and diagnostics
> Source: https://antigravity.google/docs/enterprise
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

- CLI log: `~/.gemini/antigravity-cli/cli.log` (`/help` shows the path; `--log-file` redirects it). Attach it to support requests.
- Model/API failures in headless runs print `AGY_ERROR: {...}` on stderr and exit 3.
- Settings file broken -> Settings Error screen; a backup `settings.json.corrupted.<timestamp>` is written if you choose Overwrite.
- A customization that does not load: check location, one-level depth, file name (`SKILL.md`, `.md`, `mcp_config.json`, `plugin.json`), required frontmatter (`trigger` for rules), manifest JSON validity and `exclude` patterns, and name-clash precedence (customization.md). Then `/skills reload`.

## Sandbox and permissions surprises
> Source: https://antigravity.google/docs/sandbox
> Source: https://antigravity.google/docs/cli/headless

- `auto` mode missing or `--sandbox` ignored: the sandbox is unavailable (Windows older than 11 24H2 + Aug 2026 update; Linux without unprivileged user namespaces, common in containers). Since 1.4.4 these are silent no-ops.
- A tool "worked" in CI but did nothing: soft-deny. Read stderr; add a scoped `permissions.allow` rule.
- A `PreToolUse` safety hook did not block: hooks fail open on errors since 1.5.25. Make it exit 0 with `{"decision":"deny"}` on all paths.
- Windows always-allow rules not matching: Windows shells need exact or `regex:` rules (1.5.8+).

## Proxy, VPN, TLS
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md
> Source: https://antigravity.google/docs/settings

- Standard `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`/`all_proxy` (1.5.28), `NO_PROXY`; OS system-proxy fallback on macOS/Windows when unset (1.5.25/1.5.28). These come from release notes; docs do not state a CLI proxy page.
- Since 1.5.21 a corporate proxy `407` or captive-portal HTML no longer clears saved OAuth tokens.
- Sandboxed commands use the built-in proxy unless `sandboxProxy` is set.
- Custom CA bundle variable: docs do not state one.
- DPI firewalls resetting TLS were fixed in 1.0.12; SIGILL on CPUs without AES-NI fixed in 1.0.8 (x86) and 1.0.9 (ARM64).

## Platform notes
> Source: https://antigravity.google/docs/cli/troubleshooting
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

- Windows: paste with Alt+V; `!` uses PowerShell; CRLF and non-UTF-8 editing issues fixed through 1.5.x; agent commands run with `PYTHONUTF8=1` unless you set it.
- macOS: Option acts as Alt (1.5.2); sandbox blocks `~/Library/Application Support` and `~/.config`.
- Terminal graphics: `AGY_CLI_GRAPHICS=kitty|iterm2|off` (renamed from `CLI_GRAPHICS` in 1.5.25, which is no longer read); in tmux 3.3+ add `set -g allow-passthrough on`.
- Linux remote-control daemon: systemd user service; 1.5.30 fixed unescaped `%`, `$`, `;` in its arguments.

## Community-reported, unconfirmed (do not present as documented)
> Source: https://github.com/google-antigravity/antigravity-cli/issues

- Eligibility `PERMISSION_DENIED (code 403)` after OAuth, location `UNSUPPORTED_LOCATION` despite a supported country, SIGILL on very old x86 CPUs, linux_arm64 aborts on 39-bit VA kernels, quota drain when a safety pre-check hits HTTP 429, background task output rewritten continuously. These are open user reports (issues #785, #219, #378, #64, #1886, #1641 and others); mention them only as "reported" and prefer the documented fixes above.

## Sources
- https://antigravity.google/docs/cli/troubleshooting
- https://antigravity.google/docs/pay-as-you-go
- https://antigravity.google/docs/enterprise
- https://antigravity.google/docs/sandbox
- https://antigravity.google/docs/cli/headless
- https://antigravity.google/docs/settings
- https://antigravity.google/docs/remote-control
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md
- https://github.com/google-antigravity/antigravity-cli/issues (community reports)

Fetched: 2026-12-14

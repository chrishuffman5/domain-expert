# Install, update, uninstall

Load this when installing `agy`, fixing PATH, dealing with the self-updater, or locking down update hosts.

## Install commands per platform
> Source: https://antigravity.google/docs/install
> Source: https://antigravity.google/docs/getting-started

| Platform | Command | Binary lands in |
|---|---|---|
| macOS / Linux / Googlebook | `curl -fsSL https://antigravity.google/cli/install.sh \| bash` | `~/.local/bin/agy` |
| Windows PowerShell | `irm https://antigravity.google/cli/install.ps1 \| iex` | `%LOCALAPPDATA%\agy\bin\agy.exe` |
| Windows CMD | `curl -fsSL https://antigravity.google/cli/install.cmd -o install.cmd && install.cmd && del install.cmd` | `%LOCALAPPDATA%\agy\bin\agy.exe` |

- Verify with `agy --version`.
- Docs-level installer flags: `--skip-aliases` (do not purge or update legacy `agy`/`antigravity` shell aliases) and `--skip-path` (do not edit PATH).
- First launch walks through colour scheme, rendering mode (Alt-Screen vs Inline) and workspace trust.
- Package managers: docs do not state brew, winget or npm installs. Treat any such instructions as unverified.
- Pinned-version install: docs do not state one. The manifest only serves the latest version (see below).
- WSL: docs do not state WSL-specific CLI install guidance.
- CLI minimum OS version and RAM: docs do not state them (the App lists macOS 13+, Windows 10 64-bit/11, Linux glibc >= 2.28; do not assume the CLI shares them).

## What the installer script actually does
> Source: https://antigravity.google/cli/install.sh

- Options: `-d/--dir <path>` and `-h/--help`; any unknown parameter exits 1. `install.ps1` accepts `-d/--dir` and passes other arguments through to `agy install`.
- Needs `curl` or `wget`.
- Reads a manifest at `https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/<platform>.json` with fields `version`, `url`, `sha512`. A SHA512 mismatch aborts with "Security Halt".
- Platforms: darwin, linux, linux_musl (amd64/arm64), android (Termux), windows (amd64/arm64). 32-bit is unsupported.
- Stages downloads in `~/.cache/antigravity/staging` (`%LOCALAPPDATA%\antigravity\staging` on Windows). On macOS it removes the quarantine attribute (`xattr -d com.apple.quarantine`); on Windows it runs `Unblock-File`.
- Finishes by running `agy install [--dir]`, which configures PATH and shell startup files. Since 1.5.30 it writes POSIX and Fish startup files and rejects `--dir` values containing newline, NUL or `:`.
- If `agy` already exists the script exits 0 with a notice to delete the binary first. Re-running the installer does not upgrade; use `agy update`.

## Updates
> Source: https://antigravity.google/docs/cli/troubleshooting
> Source: https://antigravity.google/docs/cli/reference
> Source: https://antigravity.google/docs/enterprise

- `agy update` updates the CLI on demand.
- A background self-updater keeps `~/.gemini/antigravity-cli/updater/last_check.timestamp` (15-minute TTL debounce) and `update.lock` (advisory lock).
- Symptom `Warning: another background updater process is already active (update.lock)` or upgrades that hang: remove the stale lock with `rm -f ~/.gemini/antigravity-cli/updater/update.lock` and make sure your user can write the install dir (`~/.local/bin/` or `%LOCALAPPDATA%\agy\bin`).
- Opt out of background updates: `export AGY_CLI_DISABLE_AUTO_UPDATE=true` (do this in CI and on locked-down hosts).
- Update hosts (TCP 443): `antigravity-cli-auto-updater-974169037036.us-central1.run.app` and `storage.googleapis.com` path `/antigravity-public/`. If blocked, `agy update` fails with a connection error. The App uses `antigravity-hub-auto-updater-974169037036.us-central1.run.app` and stops updating silently.
- Release channels: docs do not state any (no preview/nightly selector). Releases ship roughly daily on weekdays as `1.MINOR.PATCH`.

## PATH problems
> Source: https://antigravity.google/docs/cli/troubleshooting

- Symptom: `bash: agy: command not found`. The install dir is not on PATH.
- The docs suggest adding `export PATH="~/.local/bin:$PATH"` to `~/.bashrc`/`~/.zshrc`. The tilde inside double quotes is not expanded by bash; prefer `export PATH="$HOME/.local/bin:$PATH"`. (Curator note: this correction is shell semantics, not a docs statement.)
- Windows PowerShell: the docs give a snippet that appends `$env:LOCALAPPDATA\agy\bin` to the user `Path` via `[System.Environment]::SetEnvironmentVariable(..., "User")`; restart the terminal afterwards.

## Uninstall
> Source: https://antigravity.google/docs/install

- Docs only say to delete the binary. An `agy uninstall` command: docs do not state one.
- State lives under `~/.gemini/antigravity-cli/` and shared customizations under `~/.gemini/config/`; remove those only if you also want to drop settings, conversations and customizations shared with the App.

## Sources
- https://antigravity.google/docs/install
- https://antigravity.google/docs/getting-started
- https://antigravity.google/cli/install.sh
- https://antigravity.google/docs/cli/troubleshooting
- https://antigravity.google/docs/cli/reference
- https://antigravity.google/docs/enterprise
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14

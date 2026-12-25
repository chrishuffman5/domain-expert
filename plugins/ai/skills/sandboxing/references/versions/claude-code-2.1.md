# Claude Code 2.1.x — Sandbox Feature Version Gates

Read before promising a sandbox capability to a fleet on a pinned Claude Code version. As of 2026-12-25 the latest release is 2.1.358 and the stable channel is 2.1.352, so gates above 2.1.352 are not yet on stable. Anything not listed has no documented minimum version.

## Version gate table

> Source: https://code.claude.com/docs/en/sandboxing

| Minimum version | Capability |
|---|---|
| v2.1.187+ | `sandbox.credentials` — credential file and env-var protection (`mode: "deny"`) |
| v2.1.191 | Approving a network prompt with Yes allows that host **for the rest of the session** (prior behavior did not persist the grant) |
| v2.1.199+ | `sandbox.credentials.envVars` with `mode: "mask"`; `sandbox.network.tlsTerminate` (experimental) |
| v2.1.210+ | Symlink targets resolving to a protected settings path are also write-denied |
| v2.1.212+ | A bare `Bash` or `Bash(*)` ask rule is skipped for sandboxed commands, **except in plan mode** where it still prompts |
| v2.1.216+ | `sandbox.filesystem.disabled` — network-only sandbox (macOS/Linux/WSL2 only) |
| v2.1.218+ | Classifier routing in auto mode for `rm`/`rmdir` targeting `/`, home, or critical paths (superseded in behavior by the v2.1.345 auto-allow/auto-mode change below) |
| v2.1.219+ | `sandbox.network.strictAllowlist` — deny rather than prompt for non-allowlisted hosts |
| v2.1.221+ | `sandbox.credentials.files` with `mode: "mask"` (sentinel file contents; Linux/WSL2 only in effect — macOS degrades to deny) |
| v2.1.257+ | `permissions.blockReadsOutsideWorkingDirectories`  |
| v2.1.285+ | Managed `sandbox.enabled: true` plus `allowManagedDomainsOnly: true` or `allowUnsandboxedCommands: false` makes Claude Code ignore loosening entries in repo `.claude` settings (sandbox-admin-config) |
| v2.1.327+ | `/status` shows a `Sandbox not running` line with the reason |
| v2.1.330+ | Sandboxed Bash commands follow the normal permission flow by default (`autoAllowBashIfSandboxed: true` restores prompt-free runs); `sandbox.allowNestedUserNamespaces` |
| v2.1.341+ | Common credential locations (`~/.ssh`, `~/.aws`, `~/.config/gcloud`, `~/.azure`, `~/.okta`, `~/.vault-token`, Terraform creds, `~/.gnupg`, Claude sign-in tokens) hidden from sandboxed commands by default; `sandbox.credentials.preset` (`"standard"`/`"none"`); symlinked-home warning |
| v2.1.345+ | Auto-allow sandbox mode no longer approves commands in *auto* permission mode (earlier: could skip the classifier); some commands naming a `Read`/`Edit`-denied path still prompt under auto-allow |
| v2.1.345+ | Managed `sandbox.allowManagedExcludedCommandsOnly` |
| v2.1.346+ | `sandbox.allowNewRepositories` (macOS); Linux starts the system `bwrap`/`socat`, with managed `bwrapPath`/`socatPath` overrides; Claude Code's own program is read-only in the sandbox |
| v2.1.349+ | An unlisted host fails the command at once and the prompt follows the turn (this session or always); shell startup files run in an empty folder, so project-only aliases and functions do not load |
| v2.1.352+ | `sandbox.network.allowLocalPorts` (macOS) |
| v2.1.353+ | `claude doctor` warns on Windows-style sandbox paths and on a managed `sandbox.enabled: false` that overrides yours |
| v2.1.354+ | `sandbox.filesystem.ask` |

## Related non-Claude-Code version dependencies

> Source: https://code.claude.com/docs/en/network-config

- **Node 22.15+** — required for npm installs to read the OS certificate store via `CLAUDE_CODE_CERT_STORE` (needs a runtime with `tls.getCACertificates`). The native installer always has it.
- **Node 24+** — `NODE_USE_ENV_PROXY=1` makes Node's `fetch()` honor `HTTP_PROXY`/`HTTPS_PROXY`; below that, `fetch()` ignores proxy env vars entirely, so agent code using `fetch()` bypasses a proxy-based egress control unless traffic is intercepted transparently.
- **v2.1.232** — mTLS client cert/key re-read on connection errors (before that, only on settings apply/restart); **v2.1.327** — proxy values lacking `http://` tolerated only in non-TTY starts; write the full URL.
- **Pre-v2.1.116** — the native installer used `storage.googleapis.com`; newer versions use `downloads.claude.ai`. Allowlist both when supporting mixed fleets.

## Practical implications for rollout planning

- A fleet pinned below **v2.1.187** has **no credential protection at all** in the Bash sandbox; between v2.1.187 and v2.1.340 only explicitly listed credentials are protected and the default read policy allows `~/.aws/credentials` and `~/.ssh/`; from **v2.1.341** the common locations are hidden by default. Use `filesystem.denyRead` on older versions, or move the whole process into a container.
- A fleet pinned below **v2.1.219** cannot hard-deny non-allowlisted hosts; it can only prompt. For unattended runs on those versions, enforce egress outside the process (container firewall or corporate proxy) rather than relying on `allowedDomains`.
- Credential masking is only safe from **v2.1.199** (env vars) / **v2.1.221** (files) *and* requires `tlsTerminate`, itself experimental from v2.1.199. Prefer `mode: "deny"` plus a credential-injecting proxy on any version where masking is unavailable or unproven.

## Sources

- https://code.claude.com/docs/en/sandboxing
- https://code.claude.com/docs/en/network-config
- https://code.claude.com/docs/en/sandbox-reference
- https://code.claude.com/docs/en/sandbox-setup
- https://code.claude.com/docs/en/sandbox-admin-config

Fetched: 2026-08-05
Re-verified 2026-12-25: https://code.claude.com/docs/en/sandbox-reference.md, https://code.claude.com/docs/en/sandbox-admin-config.md, https://code.claude.com/docs/en/settings-reference.md, https://code.claude.com/docs/en/network-config.md, https://github.com/anthropics/claude-code/blob/main/CHANGELOG.md

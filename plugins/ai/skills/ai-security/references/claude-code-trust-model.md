# Claude Code trust and security model

Read when answering enterprise approval questions about Claude Code: what it can touch by default, where trust decisions happen, and what governance levers exist. Configuration syntax for permissions, hooks, and settings files belongs to the `claude-code` skill.

## Security foundation

> Source: https://code.claude.com/docs/en/security

Claude Code is developed according to Anthropic's security program. The SOC 2 Type 2 report and ISO 27001 certificate are available via the Anthropic Trust Center (`trust.anthropic.com`).

## Permission-based architecture

> Source: https://code.claude.com/docs/en/security

- **Permission mode sets what runs without asking.** As of 2026-12-25 the page says **Auto mode is the built-in starting mode for interactive terminal and VS Code sessions** (a separate classifier model reviews actions and blocks those it judges unsafe; explicit ask/deny rules still apply; an organization can turn auto mode off). Which mode a session starts in on other surfaces/older versions: `https://code.claude.com/docs/en/permission-modes.md#which-mode-a-session-starts-in`. For enterprise reviews state which mode is in force — "read-only by default" is only true of **Manual mode**.
- **Manual mode: strict read-only permissions.** Additional actions — editing files, running tests or commands — require explicit approval; users choose to approve once or allow automatically.
- In Manual mode, Bash commands that can modify the system require approval. A built-in set of **read-only commands** (`ls`, `cat`, `git status`, and similar) runs without a prompt.
- Permissions are configured directly by users or organizations.

## Built-in protections

> Source: https://code.claude.com/docs/en/security

- **Sandboxed bash tool** — filesystem and network isolation for bash commands, reducing prompts while maintaining security. Boundaries configured via `/sandbox`.
- **Working directory boundary** — in Manual mode the file tools ask before reading *or* writing outside the folder Claude Code was started in and its subfolders (some of its own files, e.g. auto memory, are read/written without asking). **The boundary is a permission prompt, not OS enforcement: a Bash command you approve can still write anywhere your user account can.** Extend it with additional directories, or restrict Bash at the OS level by turning on sandboxing (filesystem isolation).
- **Prompt fatigue mitigation** — allowlisting of frequently used safe commands per user, per codebase, or per organization.
- **Accept Edits mode** — auto-approves file edits and a fixed set of filesystem bash commands (`mkdir`, `touch`, `rm`, `mv`, `cp`, `sed`) scoped to the working directory; other bash commands and out-of-scope paths still prompt.
- **User responsibility** — Claude Code only has the permissions granted to it; users are responsible for reviewing proposed code and commands before approval.

## Prompt-injection-specific protections

> Source: https://code.claude.com/docs/en/security

- **Permission system** — sensitive operations require explicit approval.
- **Context-aware analysis** — detects potentially harmful instructions by analyzing the full request rather than matching keywords.
- **Input sanitization** — processes user inputs to prevent command injection.
- **Network command approval** — in Manual mode `curl`/`wget`-style commands prompt by default. Can be allow-listed (`Bash(curl *)`) or blocked via `permissions.deny`; a deny rule matches the command *as written*, so for network enforcement that does not depend on command text use sandbox network isolation.
- **Web page summaries** — for most WebFetch fetches a separate model call reads the page and Claude receives that call's answer instead of the raw page (replaces the older "isolated context window" wording).
- **Trust verification** — the workspace trust dialog appears in interactive sessions for untrusted folders; `.mcp.json` servers have their own approval prompt. **A `-p` session shows neither prompt** (the docs list "what runs before you trust a folder" in the permissions page). When started directly in the home directory, trust acceptance is session-only, not persisted, and there is no setting to persist it.
- **Command injection detection** — suspicious bash commands require manual approval even if previously allow-listed.
- **Prompts for commands Claude Code can't analyze** — in Manual mode an allow rule for part of a command (e.g. `Bash(git *)`) does not skip the prompt; sandboxed commands in auto-allow mode can run without it.
- **Fail-closed matching** — in Manual mode unmatched commands default to requiring manual approval.
- **Natural-language command explanations** — complex bash commands include plain-language explanations for user review.
- **Secure credential storage** — API keys and tokens are stored in the macOS Keychain where available and on Linux in a file with mode `0600`, on Windows in a file inheriting the user-profile ACLs.

### Windows-specific warning

> Source: https://code.claude.com/docs/en/security

Avoid enabling WebDAV or allowing access to paths like `\\*` that may contain WebDAV subdirectories. WebDAV is deprecated by Microsoft for security reasons, and enabling it may let Claude Code trigger network requests to remote hosts, **bypassing the permission system**.

### Official recommendations for untrusted content

> Source: https://code.claude.com/docs/en/security

1. Review suggested commands before approval.
2. Avoid piping untrusted content directly to Claude.
3. Verify proposed changes to critical files.
4. Use VMs to run scripts and make tool calls, especially against external web services.
5. Report suspicious behavior with `/feedback`.

Explicit caveat from the documentation: "While these protections significantly reduce risk, no system is completely immune to all attacks. Always maintain good security practices when working with any AI tool."

## MCP security

> Source: https://code.claude.com/docs/en/security

- Project-scoped servers live in `.mcp.json` (checkable into source control), but servers at other scopes, claude.ai connectors, and plugins are configured outside the repo, so reviewing `.mcp.json` does not show every server a session can load. Restrict org-wide with Managed MCP configuration (`https://code.claude.com/docs/en/managed-mcp.md`).
- Anthropic recommends writing your own MCP servers or using only servers from trusted providers.
- Permissions for MCP servers are independently configurable.
- Anthropic reviews connectors against listing criteria before adding them to the Anthropic Directory (`claude.ai/directory`) but does **not** security-audit or manage any MCP server.

## Cloud execution security (Claude Code on the web)

> Source: https://code.claude.com/docs/en/security

- **Isolated VMs** — each cloud session runs in an isolated, Anthropic-managed VM by default; sessions routed to a **self-hosted environment** run on your infrastructure, where isolation, egress and git credentials are your responsibility.
- **Network access controls** — limited by default; configurable to disable entirely or allow only specific domains.
- **Credential protection** — GitHub credentials are stored encrypted server-side and never enter the VM; the VM holds a short-lived session-scoped credential and GitHub traffic goes through an Anthropic proxy that attaches the real credential.
- **Push restrictions** — the proxy rejects branch deletions and non-branch pushes (e.g. tags); which branches can be updated is decided by your repo's branch protection/rulesets applied to the connected GitHub access (a rule that access can bypass does not block a push). This replaces the older "push restricted to the current branch" wording.
- **Audit logging** — all cloud-session operations are logged for compliance and audit.
- **Automatic cleanup** — session VMs are reclaimed after inactivity.

**Remote Control** (a web UI driving a locally-running Claude Code process) works differently: code execution and file access stay local; session traffic travels over the Anthropic API via TLS; the session transcript is stored on Anthropic servers to sync across devices. No cloud VMs or sandboxing are involved. It uses multiple short-lived, narrowly-scoped credentials, each limited to a specific purpose and expiring independently, to limit blast radius from any single compromised credential.

## Security best practices

> Source: https://code.claude.com/docs/en/security

**Working with sensitive code**
- Review all suggested changes before approval.
- Use project-specific permission settings for sensitive repos.
- For additional isolation run the whole local Claude Code process inside the sandbox runtime or a dev container.
- Regularly audit permission settings with `/permissions`.

**Team security**
- Use managed settings to enforce organizational standards.
- Share approved permission configurations through version control.
- Train team members on security best practices.
- Monitor usage via OpenTelemetry metrics.
- Audit or block settings changes during sessions with `ConfigChange` hooks.

**Reporting vulnerabilities** — do not disclose publicly. Report via the Claude Code HackerOne program (`hackerone.com/4f1f16ba-10d3-4d09-9ecc-c721aad90f24/embedded_submissions/new`) with detailed reproduction steps, and allow time for a fix before public disclosure.

## Related first-party resources

> Source: https://code.claude.com/docs/en/security

- Security guidance plugin — has Claude review and fix vulnerabilities in its own changes during a session.
- `/security-review` — on-demand security pass over current-branch changes.
- Auto mode / permission modes doc (`permission-modes.md`) — how the classifier evaluates actions.
- Sandbox environments doc — compares isolation approaches by threat model.
- Sandboxing doc — filesystem and network isolation mechanics for the bash tool.
- Permissions doc — full permission and access-control configuration reference.
- CISO's guide to agentic AI (`claude.com/blog/ciso-guide-to-agentic-ai`).

## Sources

- https://code.claude.com/docs/en/security

Fetched: 2026-08-05
Re-verified 2026-12-25: https://code.claude.com/docs/en/security

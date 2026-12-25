# pi: Security Model, Containment, and Design Exclusions

Read this before answering any enterprise-readiness, isolation, or "how do I restrict pi" question. pi's security posture is deliberately minimal and explicitly documented as such; represent it accurately rather than mapping other harnesses' features onto it.

Scope note: this file covers what pi's own docs say. Isolation architecture, egress control, and multi-tenant sandbox design belong to the `sandboxing` sibling skill; prompt injection and agent threat modeling belong to `ai-security`.

## Permission model

> Source: https://pi.dev/docs/latest/security

pi runs with the **same access level as the user who starts it** — a normal user-account process, not a privileged one. Any file writable by that user is inside the same trust boundary as pi itself.

There is no documented permission-rule syntax, no allow/deny policy file, and no admin-enforced managed-settings equivalent anywhere in the fetched documentation. The available controls are: which tools are enabled, whether project-local resources load, and what the OS/container permits.

Tool-surface controls (see `modes-and-cli.md`): `--tools`/`-t` allowlist, `--exclude-tools`/`-xt`, `--no-builtin-tools`/`-nbt`, `--no-tools`/`-nt`. An extension may also call `pi.setActiveTools()` at runtime.

## No built-in sandbox or approval prompts

> Source: https://docs.pi.dev/latest/security

The security doc: pi "can read, change, and execute files with the permissions of the account that started it, and it does not ask for approval before every tool call." Extensions, package installers, language servers, and child processes run with the same permissions unless an operating-system or virtualization boundary restricts them. Files, comments, command output, and model responses can steer the model through prompt injection.

To add an approval gate, use a blocking `tool_call` handler with `ctx.ui.confirm` (see `extensions.md`; example `examples/extensions/permission-gate.ts`). A gate is your code, in-process, and has no human to ask in `print`/`json` modes. Design it to fail closed if it is meant to be a control.

## Project trust is an input guard, not a boundary

> Source: https://docs.pi.dev/latest/security

Project trust controls whether pi loads most settings and resources from a working folder, so a folder cannot silently load executable extensions. It "does not limit what tool calls can access or affect."

Mechanics (see also the context-files section of the main SKILL.md): decisions are saved in `~/.pi/agent/trust.json`; `/trust` saves interactively; `-a`/`--approve` trusts project-local files for one invocation; `-na`/`--no-approve` ignores them.

Trust gates `.pi/settings.json`, `.pi/mcp.json`, project-local skills (including project `.agents/skills`), prompts, themes, extensions, and `.pi/SYSTEM.md`/`APPEND_SYSTEM.md`. `AGENTS.md`/`AGENTS.override.md`/`CLAUDE.md` load **regardless of trust**, and the project `sessionDir` setting is read before the trust decision. It does **not** gate what the model does with repository *content* it reads. Without a prompt (print/JSON/RPC), the global `defaultProjectTrust` (`"ask"` default, `"always"`, `"never"`) applies unless `--approve`/`--no-approve` or an extension handling `project_trust` decides. Docs also say pi does not ask before every tool call and extensions/package installers run with the full user permissions.

## Recommended containment for untrusted code

> Source: https://docs.pi.dev/latest/security

Use OS-level isolation:

- Containers or VMs with minimal mounted paths
- Read-only mounts where possible
- Restricted API keys and network access
- Review outputs before copying results back to trusted systems

## Containerization patterns

> Source: https://pi.dev/docs/latest/containerization

### Gondolin (micro-VM)

```bash
cp -R packages/coding-agent/examples/extensions/gondolin ~/.pi/agent/extensions/gondolin
cd ~/.pi/agent/extensions/gondolin
npm install --ignore-scripts
```

```bash
cd /path/to/project
pi -e ~/.pi/agent/extensions/gondolin
```

Key behavior: pi and file-based provider credentials stay on the host; the extension mounts the host cwd at `/workspace` and routes the built-in tools and user `!` commands into the VM. Requirements: Node.js 23.6 or newer and QEMU.

Because Gondolin works by overriding the built-in tools, a custom tool registered by another extension is **not** automatically routed into the VM. Audit the loaded extension set when relying on it.

### Plain Docker

```dockerfile
FROM node:24-bookworm-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends bash ca-certificates git ripgrep \
  && rm -rf /var/lib/apt/lists/*
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent

WORKDIR /workspace
ENTRYPOINT ["pi"]
```

```bash
docker build -t pi-sandbox -f Dockerfile.pi .

docker run --rm -it \
  -e ANTHROPIC_API_KEY \
  -v "$PWD:/workspace" \
  -v pi-agent-home:/root/.pi/agent \
  pi-sandbox
```

The named `pi-agent-home` volume persists `~/.pi/agent` — settings, `auth.json`, sessions, and installed packages — across container runs. Note that this also persists credentials inside the container image's data volume; scope the API key accordingly.

### Docker Sandboxes

Runs the whole pi process in a managed sandbox whose proxy can keep the real provider credential on the host. Configure credentials before creating the sandbox and do not run `/login` inside it (that writes a real credential into the sandbox). See the containerization doc for the commands.

### OpenShell (policy-controlled)

```bash
openshell gateway add <gateway-url> --name <name>
openshell gateway select <name>
openshell sandbox create --name pi-sandbox --from pi -- pi
```

## What pi leaves out

> Source: https://github.com/earendil-works/pi/tree/main/packages/coding-agent

The README: "Pi ships with powerful defaults but skips features like sub-agents and plan mode. Ask Pi to build what you want, or install a package that does it your way." Example extensions cover both (`examples/extensions/subagent/`, `plan-mode/`), plus `todo.ts` and `permission-gate.ts`. MCP is built in since 0.99.0.

How to present this to an evaluator:

- Every alternative shifts work and risk to the operator. An extension is in-process code with full user privileges; a package is third-party code with the same reach.
- Centrally enforced policy, an audited denylist, and a review gate that cannot be turned off locally have no documented equivalent in pi. The containment story is external: containers, VMs, restricted credentials, network policy.

## Package execution risk

> Source: https://pi.dev/docs/latest/packages

"Packages execute with full system access; review source code before installing." There is no sandboxing of package code. Pin versioned specs (`pi install npm:@scope/pkg@1.2.3` is pinned and skips auto-updates) and prefer package entries that exclude the `extensions` category (`"extensions": []`) when you only want its skills or prompts. See `resources-and-packages.md`.

## Documented gaps

- No audit-logging or centrally managed policy documentation was found.

## Sources

- https://pi.dev/docs/latest/security
- https://pi.dev/docs/latest/containerization
- https://pi.dev/docs/latest/packages
- https://pi.dev/docs/latest/usage
- https://pi.dev/docs/latest/environment-variables
- https://github.com/earendil-works/pi/tree/main/packages/coding-agent
- https://docs.pi.dev/latest/mcp
- https://pi.dev

Fetched: 2026-08-05
Re-verified 2026-12-25: docs/security.md, docs/containerization.md, README in github.com/earendil-works/pi
Re-verified 2026-12-14: https://docs.pi.dev/latest/security, /containerization (Gondolin Node >= 23.6 + QEMU, node:24-bookworm-slim Dockerfile, OpenShell gateway commands: confirmed), /how-pi-works, https://pi.dev (exclusion list), github packages/coding-agent README

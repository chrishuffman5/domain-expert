# Agent Skills Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- A skill is a plain folder (`SKILL.md`, `scripts/`, `references/`, `assets/`); the format defines no encryption, signing or integrity field.
- Local skills sit unencrypted on disk wherever the client loads them (e.g. `~/.claude/skills/`). Never bundle secrets, keys or certificates.
- Skills uploaded via the Claude API (`/v1/skills`) are retained under Anthropic's standard policy and are **not** ZDR-eligible; Anthropic-side disk encryption and optional CMEK apply (see the `claude-api` skill).

## Transport encryption

- None in the format. Distribution TLS is the host's: git/HTTPS, plugin marketplaces, the Skills API (TLS 1.2+), or claude.ai upload.
- Bundled scripts inherit the TLS stack of the interpreter that runs them.

## Post-quantum status

- Nothing PQ-specific in the format. Hybrid key exchange for bundled scripts comes from the runtime (OpenSSL 3.5+, Node.js 22.20+, Go 1.24+ with `go.mod` >= 1.24); don't pin classical curve lists.

## Actions

1. Keep secrets out of skill folders; read them from the environment or a secret manager at run time.
2. Pin third-party skills to a reviewed commit, since there is no signature to verify.
3. Avoid Skills API upload for regulated data that needs ZDR.

## Sources

- https://platform.claude.com/docs/en/manage-claude/api-and-data-retention (fetched 2026-12-05)
- https://agentskills.io (fetched 2026-12-05)
- https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview (fetched 2026-08-05 for this skill)

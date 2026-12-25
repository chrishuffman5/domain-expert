# Claude Code 2.1.x — skill feature version gates

Read before relying on any Claude-Code-specific skill feature: behavior below is gated on the minimum Claude Code version shown. Check the running version with `claude --version` (or `/doctor`).

## Version gate table

> Source: https://code.claude.com/docs/en/skills

| Minimum version | Behavior gated |
|---|---|
| v2.1.129+ | `${CLAUDE_SKILL_DIR}` substitution inside `allowed-tools` Bash rules (substitution in skill markdown itself is not gated to this version) |
| v2.1.145+ | The `/run`, `/verify`, and `/run-skill-generator` bundled skills |
| v2.1.196+ | `${CLAUDE_PROJECT_DIR}` substitution in skills; `disable-model-invocation: true` also blocking scheduled-task firing |
| v2.1.202+ | Re-invoking a skill with identical rendered content adds a short "already loaded" note instead of duplicating the content in context |
| v2.1.215+ | `/verify` and `/code-review` run only on explicit invocation, not automatically |
| v2.1.233+ | `claude plugin validate <dir>` run on a skills directory (e.g. `.claude/skills`, `~/.claude/skills`) to find SKILL.md files whose frontmatter doesn't parse |
| v2.1.218+ | Boolean frontmatter fields accept `yes`/`no`/`on`/`off`/`1`/`0` in any case (earlier: `true`/`false` only); `background: false` with `context: fork` to wait for the result in the invoking turn |
| v2.1.252+ | `/skill-doctor` |
| v2.1.257+ | `/add-dir` on a subdirectory loads its nested skills early |
| v2.1.273+ | Terminal sessions sync skills enabled on claude.ai |
| v2.1.309+ | Prefixed names (`/dir:skill`) for clashing added-directory skills |
| v2.1.331+ | Skills from MCP servers (claude.ai connectors: v2.1.347+) |
| v2.1.340+ | Skills, commands, and agents from a project or plugin do not load if their frontmatter exceeds 64 KB (`/status` names the file) |

## Practical guidance

- Write boolean frontmatter as `true`/`false` unless you control the fleet's Claude Code version — that form works on every version.
- Before shipping a skill that relies on `${CLAUDE_PROJECT_DIR}` or `${CLAUDE_SKILL_DIR}`-in-`allowed-tools`, state the minimum version in the skill body; there is no frontmatter enforcement of Claude Code version (`compatibility` is accepted but unused by Claude Code).
- `background: false` silently has no effect on pre-v2.1.218 clients, so a forked skill you expect to block will instead run in the background there. Design the skill so background execution is still correct, or document the requirement.

## Sources

- https://code.claude.com/docs/en/skills
- https://raw.githubusercontent.com/anthropics/claude-code/main/CHANGELOG.md

Fetched: 2026-08-05
Re-verified 2026-12-14: https://code.claude.com/docs/en/skills.md, https://raw.githubusercontent.com/anthropics/claude-code/main/CHANGELOG.md (first ~100k chars only, v2.1.336-2.1.346 range)
Re-verified 2026-12-25: https://code.claude.com/docs/en/skills.md, claude-code CHANGELOG.md

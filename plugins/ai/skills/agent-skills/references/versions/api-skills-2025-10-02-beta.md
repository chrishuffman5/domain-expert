# Skills API — GA status, and the legacy `skills-2025-10-02` beta

State as of 2026-12-25. Read before writing API calls that use Skills.

## Current state: GA, no beta headers

> Source: https://platform.claude.com/docs/en/build-with-claude/skills-guide
> Source: https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview
> Source: https://platform.claude.com/docs/en/release-notes/overview.md

The Skills API is out of beta and needs no beta header (the skills guide: "The Skills API is out of beta and needs no beta header"). Using Skills via the API requires:

1. Authentication (API key, or CLI sign-in per the quickstart)
2. The **code execution tool** enabled — Skills run inside its container. Any current code execution tool version satisfies this (`code_execution_20250825`, `code_execution_20260120`, `code_execution_20260521`); use the `type` listed on the code execution tool page.
3. `anthropic-version` header (docs examples send `2026-10-21`)

The Files API is also GA; downloading generated files needs no `files-api-2025-04-14` header. Per the platform release notes, GA landed 2026-08-19 (requests that still send the headers continue to work unchanged) and SDKs from 2026-08-27 stop sending the old headers on `client.beta.files`/`client.beta.skills`.

## Migrating from `skills-2025-10-02` (optional)

> Source: https://platform.claude.com/docs/en/build-with-claude/skills-guide

Requests that still send `anthropic-beta: skills-2025-10-02` keep working and keep returning the beta response shapes. Removing the header switches to the GA shapes:

| | With `skills-2025-10-02` | Without the header |
|---|---|---|
| Skill label | `display_title` (≤64 chars, unique per workspace) | `display_name` (≤255 chars, not unique); derived from SKILL.md `name` when omitted |
| Newest-version pointer | `latest_version` (epoch-microsecond string) | `latest_version_id` (`skver_...`); `GET /v1/skills/{skill_id}/versions/latest` resolves it |
| Version identifier | Epoch-microsecond string | `skver_...` ID (beta-era `skill_version_` prefixed IDs accepted as input) |
| `source` | String `"custom"` / `"anthropic"` | Object, e.g. `{"type": "custom"}` |
| List responses | `{ data, has_more, next_page }` | `{ data, next_page }`; `limit` 1-1,000 (default 20); versions listed newest first |
| Deleting a Skill | 400 while any version exists | Deletes the Skill and all versions |
| Deleting a Skill's only version | Allowed | 400; upload a replacement or delete the Skill |
| Upload layout | Files inside a top-level dir matching `name` | `SKILL.md` may sit at upload root |

SDK namespace: call `client.skills` instead of `client.beta.skills`. From Python SDK 1.2.0, TypeScript 0.122.0, Go 1.68.0, Java 2.59.0, PHP 0.45.0, Ruby 1.67.0, C# 12.44.0, `client.beta.skills` no longer sends the header either, and the container skill reference type was renamed `BetaSkill` to `BetaContainerSkill` (`BetaSkill` now names the Skill resource). Earlier SDK releases send the header from `client.beta.skills` even when you pass no beta names.

## Skill ID and version formats

> Source: https://platform.claude.com/docs/en/build-with-claude/skills-guide

| | Anthropic-managed | Custom |
|---|---|---|
| `type` | `anthropic` | `custom` |
| ID form | `pptx`, `xlsx`, `docx`, `pdf` | `skill_01AbCdEfGhIjKlMnOpQrStUv` |
| Version form | date-based, e.g. `20251013`, or `latest` | `skver_01AbCdEfGhIjKlMnOpQrStUv`, or `latest` |

Pin an explicit version in production: `latest` means a version uploaded by anyone in the workspace immediately changes what your production agents run. Version IDs are strings; quote them in JSON/YAML. A new custom version is a full snapshot (re-upload the complete file set) and its SKILL.md `name` must match the existing Skill's.

Changing the Skills list (content or order) breaks prompt-cache prefixes; with `latest`, a new version that changes the description can too.

## Container limits

> Source: https://platform.claude.com/docs/en/build-with-claude/skills-guide
> Source: https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview

- Up to **20 Skills per request** in `container.skills`, mixing `anthropic` and `custom` types.
- Upload limit **30 MB uncompressed** per custom Skill.
- Container has **no network access** and **no runtime package installation** — pre-installed packages only; a fresh container is created unless you pass an existing container ID.
- Custom Skills are shared workspace-wide (any API key with workspace access can read, use, or delete them; use one workspace per tenant for multitenancy) and do not sync to claude.ai or Claude Code.
- Not ZDR- or HIPAA-eligible. Skill creation/deletion is recorded in the Compliance API Activity Feed when enabled.

## Sources

- https://platform.claude.com/docs/en/release-notes/overview.md
- https://platform.claude.com/docs/en/build-with-claude/skills-guide
- https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview
- https://platform.claude.com/docs/en/agents-and-tools/agent-skills/quickstart
- https://docs.claude.com/en/docs/build-with-claude/skills-guide
- https://docs.claude.com/en/docs/agents-and-tools/agent-skills/quickstart
- https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview

Fetched: 2026-08-05
Re-verified 2026-12-14: https://platform.claude.com/docs/en/release-notes/overview.md, https://platform.claude.com/docs/en/build-with-claude/skills-guide.md, https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview.md, https://platform.claude.com/docs/en/agents-and-tools/agent-skills/quickstart.md

# pi session format — version 3

Read this when writing a parser, exporter, or audit tool over pi's `.jsonl` session files. This is the only versioned artifact documented in pi's docs; the docs are published under an unversioned `/docs/latest/` path; per-release changes are in the changelog (see `1.x-changes.md`). Facts as of 2026-12-25 (pi 1.11.0).

## Version marker

> Source: https://pi.dev/docs/latest/session-format

The version lives on the header line, which is always the first line of the file:

```json
{"type":"session","version":3,"id":"uuid","timestamp":"...","cwd":"/path"}
```

The same header shape appears as the first record of the `--mode json` event stream (see `../modes-and-cli.md`), so a stream consumer and a file parser can share the version check.

**Always branch on `version` before parsing.** Version 1 is a legacy linear sequence, version 2 added the `id`/`parentId` tree, version 3 renamed the `hookMessage` role to `custom`. pi migrates older files to 3 on load; an external parser should refuse versions it does not handle.

## File layout in version 3

> Source: https://pi.dev/docs/latest/session-format

Path convention: `~/.pi/agent/sessions/--<path>--/<timestamp>_<uuid>.jsonl`, one session per file. `PI_CODING_AGENT_SESSION_DIR` relocates the root.

Every entry after the header carries:

```
{
  type: string,
  id: string (8-char hex),
  parentId: string | null,
  timestamp: string (ISO format)
}
```

Entries form a **tree** through `id`/`parentId`; the current position is the active leaf. A parser must not assume file order equals conversation order — reconstruct the active branch by walking `parentId` from the leaf, or a fork's abandoned branch will be replayed as if it were part of the conversation.

## Entry types in version 3

> Source: https://pi.dev/docs/latest/session-format

| `type` | Payload |
|---|---|
| `SessionHeader` (`session`) | First line only; carries `version`, `id`, `timestamp`, `cwd` |
| `SessionMessageEntry` | Wraps `AgentMessage` objects; roles `user`, `assistant`, `toolResult`, `bashExecution`, `custom` |
| `ModelChangeEntry` (`model_change`) | `provider`, `modelId` |
| `ThinkingLevelChangeEntry` (`thinking_level_change`) | `thinkingLevel` |
| `CompactionEntry` (`compaction`) | `summary`, required `firstKeptEntryId`, `tokensBefore`, optional `usage` |
| `UsageEntry` (`usage`) | `kind`, `provider`, `model`, `usage` — not part of model context; treat unknown `kind` as normal usage |
| `ContextEditEntry` (`context_edit`) | `targetId`, `replacement` (null omits) — apply the latest per target when rebuilding context |
| `BranchSummaryEntry` | Written on branch switch; `fromId` references the branched-from entry |
| `CustomEntry` (`custom`) | `customType`, `data` — extension state, **never sent to the LLM** |
| `CustomMessageEntry` | `content`, `display` boolean, optional `details` — extension-injected and **sent to the LLM** |
| `LabelEntry` (`label`) | `targetId`, `label` — bookmarks |
| `SessionInfoEntry` (`session_info`) | `name` — display name |

## Parser notes

> Source: https://pi.dev/docs/latest/session-format
> Source: https://pi.dev/docs/latest/compaction

- To reconstruct "what the model actually saw" at a point in time, include `SessionMessageEntry` and `CustomMessageEntry`, and exclude `CustomEntry`.
- `CompactionEntry` marks a lossy boundary: content before it exists in the file but was replaced by a summary in the model's context. Repeated compactions summarize from the previous compaction's `firstKeptEntryId`, not from the compaction entry, so spans overlap in the file.
- `ModelChangeEntry` and `ThinkingLevelChangeEntry` let an audit tool attribute each turn to a specific provider/model and reasoning level.
- Ephemeral runs (`--no-session`) write no file at all, and `PI_SESSION_FILE` is unset.

**Unverified:** field-level types beyond those listed : see `docs/message-types.md` for `AgentMessage` shapes, and inspect a real session file rather than assuming.

## Sources

- https://pi.dev/docs/latest/session-format
- https://pi.dev/docs/latest/sessions
- https://pi.dev/docs/latest/compaction
- https://pi.dev/docs/latest/json
- https://pi.dev/docs/latest/environment-variables

A header may also carry `parentSession` (sessions created by `/fork`, `/clone`, or `newSession`).
- https://docs.pi.dev/latest/session-format

Fetched: 2026-08-05
Re-verified 2026-12-25: docs/session-format.md in github.com/earendil-works/pi
Re-verified 2026-12-14: https://docs.pi.dev/latest/session-format (header version 3 still current; ContextEditEntry present)

# Extended Thinking, Adaptive Thinking, and `effort`

Read when configuring reasoning depth or migrating a thinking-enabled integration to a newer model.

## Manual extended thinking

> Source: https://platform.claude.com/docs/en/build-with-claude/extended-thinking

`thinking: {"type": "enabled", "budget_tokens": N}` is the legacy mode. It is **deprecated on Opus 4.6 and Sonnet 4.6** (still functional) and **rejected with 400 on Opus 4.7 and later, including every 5.x model** (Opus 4.7 through 5.6, Sonnet 5 through 5.6, Haiku 5.5, Fable 5.x, Mythos 5.x) — those support adaptive thinking only. Manual mode is the **only** mode on Opus 4.5, Sonnet 4.5 and Haiku 4.5. Claude Mythos Preview supports both.

```json
{
  "model": "claude-sonnet-4-6",
  "max_tokens": 16000,
  "thinking": {"type": "enabled", "budget_tokens": 10000},
  "messages": [{"role": "user", "content": "Are there an infinite number of prime numbers such that n mod 4 == 3?"}]
}
```

Responses contain `thinking` content blocks (each with a `signature`) interleaved before and among `text` blocks.

### `budget_tokens` rules

- Minimum **1,024**; the API rejects lower.
- Must be **less than `max_tokens`** because thinking tokens count against it — except with interleaved thinking, where the budget spans all thinking blocks in one assistant turn and may exceed `max_tokens`.
- Cannot combine with `max_tokens: 0` (cache pre-warming), since budget < max_tokens is required.
- It is a **target, not a hard cap**. Claude may stop early; `max_tokens` remains the real ceiling.
- Tuning: start near the 1,024 floor for simple tasks; start at 16,000+ for complex ones. For budgets above 32k use the **Batch API** to avoid timeouts and open-connection limits.
- Monitor `usage.output_tokens_details.thinking_tokens` for billed reasoning tokens — when streaming, it appears only on the final `message_delta`.

### Interleaved thinking (thinking between tool calls in one turn)

- Opus 4.5, Sonnet 4.5, and earlier Claude 4 models (Opus 4.1, Opus 4, Sonnet 4): add beta header `interleaved-thinking-2025-05-14`.
- **Sonnet 4.6**: the header still works with manual mode but is deprecated — prefer adaptive thinking, which auto-interleaves.
- **Opus 4.6**: manual mode has **no** interleaved thinking at all; only its adaptive mode interleaves.
- **Haiku 4.5**: no interleaved thinking; the header is accepted and ignored.
- Only supported for tools used through the Messages API.

### Other manual-mode constraints

The final assistant turn of a thinking-enabled request **must begin with a thinking block** (adaptive thinking drops this requirement).

Changing `budget_tokens` between requests **invalidates cache breakpoints**, exactly like switching thinking modes, because the budget is rendered into the prompt. Hold it constant for the life of a cached conversation.

## Migrating manual → adaptive

> Source: https://platform.claude.com/docs/en/build-with-claude/extended-thinking

Required when using Opus 4.6 / Sonnet 4.6 (deprecated there) or moving to any Claude 4.7+ model incl. 5.x (400 there). Haiku 4.5 -> Haiku 5.5 is the same migration.

Before:

```json
{"model": "claude-sonnet-4-6", "max_tokens": 16000, "thinking": {"type": "enabled", "budget_tokens": 10000}}
```

After:

```json
{"model": "claude-sonnet-4-6", "max_tokens": 16000, "thinking": {"type": "adaptive"}, "output_config": {"effort": "high"}}
```

(`effort: "high"` is the default — shown only for illustration.)

This is a **behavior change, not a syntax change**. With adaptive thinking Claude decides per request whether and how much to think, and may skip thinking entirely on easy inputs at low effort. Adaptive thinking auto-interleaves, so `interleaved-thinking-2025-05-14` becomes unnecessary and is ignored.

Thinking-block preservation across turns also differs: Opus 4.5 and 4.6+ models **keep and bill** prior turns' thinking blocks as input, while Sonnet 4.5, Haiku 4.5, and earlier strip them. Budget for that difference when migrating a long conversation.

## The `effort` parameter

> Source: https://platform.claude.com/docs/en/build-with-claude/effort

`output_config.effort` is available with no beta header on Fable/Mythos 5.2, 5.1 and 5, Mythos Preview, Opus 5.6, Opus 5.5, Opus 5, Opus 4.8/4.7/4.6/4.5, Sonnet 5.6, Sonnet 5.5, Sonnet 5, Sonnet 4.6, and Haiku 5.5.

Default is **`high`** on every supported model **except Opus 5.6, Sonnet 5.6, Opus 5.5 and Haiku 5.5, which default to `medium`** — setting the model default explicitly is identical to omitting it (so `high` on those is a one-level raise). It affects **all output tokens** (text, tool calls and arguments, and thinking when active) and does not require thinking to be enabled.

| Level | Notes |
|---|---|
| `max` | Absolute maximum capability, no token constraint. Fable/Mythos 5.x, Opus 5.6/5.5/5/4.8/4.7/4.6, Mythos Preview, Sonnet 5.6/5.5/5/4.6, Haiku 5.5 |
| `xhigh` | Extended capability for long-horizon agentic/coding work (>30 min, million-token budgets). Fable/Mythos 5.x, Opus 5.6/5.5/5/4.8/4.7, Sonnet 5.6/5.5/5, Haiku 5.5 — not every `max`-capable model supports it (Opus 4.6, Sonnet 4.6, Mythos Preview do not) |
| `high` | Default on every model except Opus 5.6, Sonnet 5.6, Opus 5.5 and Haiku 5.5 |
| `medium` | Balanced, moderate token savings; default on Opus 5.6, Sonnet 5.6, Opus 5.5 and Haiku 5.5 |
| `low` | Most efficient; significant savings with some capability reduction — good for subagents and simple tasks |

Per-model guidance:

- **Opus 5.6**: start at `medium` (default); thinking always on; `disabled`, `enabled` and `between_tools` return 400. For agentic coding set `max_tokens` to 128,000; for other `xhigh`/`max` work start at 64,000; stream. Levels are not calibrated like Opus 5.5, so re-test.
- **Sonnet 5.6**: start at `medium` (default); thinking always on; `disabled` and `between_tools` return 400. To replace thinking-off code, omit `thinking` and start at `low`. Try `high`/`xhigh` before `max`.
- **Opus 5.5**: default `medium`; all five levels; thinking always on — `thinking: {"type": "disabled"}` and `enabled` return 400 at every level. Supports per-message effort.
- **Sonnet 5.5**: default `high` on the API; levels are calibrated differently from Sonnet 5, so re-run an effort sweep. For agentic coding start `medium`/`high`; chat `medium`/`low`. To skip up-front thinking send `thinking: {"type": "between_tools"}` (works at `high` or below, 400 at `xhigh`/`max`; `disabled` is 400; effort cannot change mid-conversation under `between_tools`).
- **Haiku 5.5**: default `medium`; thinking on by default and counts toward `max_tokens`. `thinking: {"type": "disabled"}` works at `high` or below (400 at `xhigh`/`max`). `low` can skip searches/checks in long agent prompts.
- **Fable 5.2 / Mythos 5.2**: default `high`, adaptive thinking always on; step to `xhigh` only where measured; `max` for ceiling testing. A prompt line asking for less thinking does not stop thinking at `medium`+ — lower effort instead.
- **Sonnet 5**: defaults `high`; step to `xhigh` for the hardest coding/agentic tasks, `medium` as a cost-saving default (roughly Sonnet 4.6-at-high quality), `low` for latency-sensitive chat.
- **Opus 4.7 / 4.8**: start `xhigh` for coding and agentic work; treat `high` as the floor for intelligence-sensitive work.
- **Opus 5**: start `high`, step to `xhigh`/`max` for demanding work. Effort does **not** reliably shorten visible response length on Opus 5 — prompt for length separately. Thinking **cannot be disabled** at `xhigh`/`max` on Opus 5; `thinking: {"type": "disabled"}` at those levels returns 400.

When running `xhigh`/`max` on Opus 4.7/4.8/5/5.5, set a large `max_tokens` (64k+ as a starting point) to leave room for thinking and tool calls across subagents (Opus 5.6: see above).

```json
{
  "model": "claude-opus-5-6",
  "max_tokens": 4096,
  "messages": [{"role": "user", "content": "Analyze the trade-offs between microservices and monolithic architectures"}],
  "output_config": {"effort": "medium"}
}
```

Effort changes tool behavior too: lower effort produces fewer or combined tool calls, less preamble, and terser confirmations; higher effort produces more calls, upfront plan explanation, and detailed summaries. Tune effort before rewriting a prompt to fix over- or under-calling.

**Thinking display**: on Claude 5.x models, Opus 4.8 and Opus 4.7 thinking text defaults to `display: "omitted"` (empty `thinking` field, signature still returned); opt in with `thinking: {"type": "adaptive", "display": "summarized"}`. `"updates"` (beta header `thinking-display-updates-2026-08-18`) returns only the short progress updates between tool calls; `"titles"` (beta header `thinking-display-titles-2026-12-01`, streaming only) returns short status titles. On Opus 5.6 and Sonnet 5.6, summaries arrive after the reasoning ends, so show other progress and do not set tight idle timeouts. Opus 4.6/Sonnet 4.6 and earlier default to `summarized`.

**Per-message effort** (beta, header `mid-conversation-output-config-2026-07-01`): a `role: "system"` message with `output_config.effort` changes effort mid-conversation without invalidating the cache, on models that support it (Fable/Mythos 5.2 and 5.1, Opus 5.6, Opus 5.5, Opus 5, Sonnet 5.6, Sonnet 5.5, Haiku 5.5; platform availability varies). Top-level effort changes still invalidate cache.

**Sampling parameters**: on all Claude 4.7+ models (every 5.x) non-default `temperature`/`top_p`/`top_k` return 400; under API version `2026-10-21` any value of those three returns 400 on every model. See `versions/claude-5-5.md` and `versions/claude-5-6.md`.

`effort` is request-level and set independently per request, but changing it mid-conversation **invalidates prompt caching** because it is rendered into the prompt. Hold it constant across a cached session.

On Opus 4.5 — an extended-thinking-only model that also supports effort — `effort` and `budget_tokens` are **independent controls**; set both.

## Sources

- https://platform.claude.com/docs/en/build-with-claude/extended-thinking
- https://platform.claude.com/docs/en/build-with-claude/effort
- https://platform.claude.com/docs/en/build-with-claude/thinking
- https://platform.claude.com/docs/en/build-with-claude/effort-per-message

Fetched: 2026-08-05
Re-verified 2026-12-25: https://platform.claude.com/docs/en/build-with-claude/effort.md, https://platform.claude.com/docs/en/build-with-claude/thinking.md, https://platform.claude.com/docs/en/api/migration-2026-10-21.md

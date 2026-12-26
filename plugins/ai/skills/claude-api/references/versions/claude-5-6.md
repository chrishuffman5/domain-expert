# Model Generation: Claude Opus 5.6 and Sonnet 5.6

Covers `claude-opus-5-6` and `claude-sonnet-5-6`, both released Dec 21, 2026. Read before moving from Opus 5.5 / Sonnet 5.5 or earlier — a model-ID swap alone can return 400. Fable, Haiku and the 5.5 models are in `claude-5-5.md`.

## Envelope

> Source: https://platform.claude.com/docs/en/models/overview

Both: 1M context, 128k max output, adaptive thinking always on, default effort `medium`, reliable knowledge cutoff Oct 2026. Opus 5.6 is $4/$20 and Sonnet 5.6 $2/$10 per MTok, cache reads 0.05x. The IDs are dateless pinned snapshots. Bedrock `bedrock-runtime` IDs are `global.anthropic.claude-opus-5-6` / `...-sonnet-5-6`.

Prices checked 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

## Request rules (400 when violated)

> Source: https://platform.claude.com/docs/en/models/opus-5-6/migration-guide
> Source: https://platform.claude.com/docs/en/models/sonnet-5-6/migration-guide

- **Thinking**: omit `thinking` or send `{"type":"adaptive"}`. `disabled`, `enabled` and `between_tools` are rejected. To replace `between_tools` code on Sonnet, use `low` effort and handle leading `thinking` blocks.
- **Tool choice**: `auto` or `none` only.
- **Sampling and prefill**: omit `temperature`, `top_p`, `top_k`; do not end `messages` with an assistant turn.
- **History**: editing `system`, `tools` or earlier messages, then sending thinking blocks back, returns a "bound to a different conversation" 400 by default. Keep conversations append-only. A changed MCP server tool list counts.
- **Computer use**: only `computer_toolset_20260801`, including on Amazon Bedrock. With the toolset, `fine-grained-tool-streaming-2025-05-14` is a 400; set `eager_input_streaming: true` per tool.
- **Schemas**: most nonstandard keywords (`nullable`, custom extensions) are rejected in structured outputs and strict tools.
- **MCP connector**: some server names accepted before are rejected (for example one containing a colon).
- **Advisor**: Opus 5.6 as executor rejects Sonnet, Haiku and pre-5 Opus advisors; Sonnet 5.6 rejects Sonnet 5.5 (see `../advisor-tool.md`).
- **Batches**: `output-300k-2026-03-24` does not raise the 128k limit.
- **Retention (Opus 5.6)**: 30-day retention is required unless the organization is eligible under ZDR.
- **Fast mode (Opus 5.6)**: not on the Claude API; offered on Claude Models on Google Cloud. Requests where it is unavailable error.

## Behavior to handle

- A new stop reason `schema_enforcement_failed` (Bedrock returns an error): check `stop_reason` before parsing JSON or running a strict tool call.
- Thinking summaries (`display: "summarized"`) arrive after the reasoning ends; `"titles"` (beta `thinking-display-titles-2026-12-01`) streams short status lines instead.
- Thinking blocks are tied to the producing account. Opus 5.6 blocks are dropped by other models; Sonnet 5.6 blocks carry over only to Opus 5.6. Opus 5.6 reads blocks from Sonnet 5.6, Fable 5.2, Mythos 5.2 and Opus 5.5; Sonnet 5.6 reads blocks from Opus 5.5 and Opus 5.
- Effort levels are not calibrated like the 5.5 models: re-run an effort sweep.
- The API adds a note about the model's speed to the system prompt; it counts toward context.

## Also new on the platform (Dec 2026)

> Source: https://platform.claude.com/docs/en/release-notes/overview

- Resumable Messages (beta `resumption-2026-10-08`): continue a response stopped at `max_tokens`, the server timeout or `pause_turn` with a resumption token. Not available in batches.
- MCP connector images from tools (beta `mcp-client-2026-11-21`).
- Read the feature page before using either; only the summaries above are covered here.

## Sources

- https://platform.claude.com/docs/en/models/overview
- https://platform.claude.com/docs/en/models/opus-5-6/whats-new-opus-5-6
- https://platform.claude.com/docs/en/models/sonnet-5-6/whats-new-sonnet-5-6
- https://platform.claude.com/docs/en/models/opus-5-6/migration-guide
- https://platform.claude.com/docs/en/models/sonnet-5-6/migration-guide
- https://platform.claude.com/docs/en/release-notes/overview

Fetched: 2026-12-25

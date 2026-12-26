# Model Generation: Claude 5.x Point Releases (Opus 5.5, Sonnet 5.5, Haiku 5.5, Fable 5.2) and API Version 2026-10-21

The newer Opus 5.6 and Sonnet 5.6 (Dec 21, 2026) are in `claude-5-6.md`.

Covers `claude-opus-5-5`, `claude-sonnet-5-5`, `claude-haiku-5-5`, `claude-fable-5-1`/`-5-2`, and `claude-mythos-5-1`/`-5-2` (verified orgs only). Read before targeting any of them — requests that were valid on Opus 5 / Sonnet 5 / Haiku 4.5 now hard-fail. Launch dates: Fable 5.1 / Mythos 5.1 Sep 1, 2026; Opus 5.5 Sep 22; Sonnet 5.5 Sep 28; Haiku 5.5 Oct 7; Fable 5.2 / Mythos 5.2 Nov 9.

## Request rules (400 when violated)

> Source: https://platform.claude.com/docs/en/models/opus-5-5/migration-guide
> Source: https://platform.claude.com/docs/en/models/fable-5-2/migration-guide
> Source: https://platform.claude.com/docs/en/build-with-claude/thinking

- **Sampling parameters**: omit `temperature`, `top_p`, `top_k` (non-default values 400 on every 4.7+ model; Haiku 5.5 additionally rejects manual `budget_tokens` and assistant prefill). Prefill (final assistant turn) is rejected on Claude 4.6+.
- **Thinking**: Opus 5.5, Fable/Mythos 5.x: no `thinking` field or `{"type":"adaptive"}` only — `enabled` and `disabled` both 400. Sonnet 5.5: `disabled` 400; use `{"type":"between_tools"}` at `high` effort or below to skip up-front thinking. Haiku 5.5: `disabled` works at `high` or below, 400 at `xhigh`/`max`. Control depth with `output_config.effort` (default `medium` on Opus 5.5 and Haiku 5.5, `high` on the rest).
- **Forced tool use**: `tool_choice` `any` / `tool` return 400 on Opus 5.5, Sonnet 5.5, Fable 5.1/5.2, Mythos 5.1/5.2. Use `auto` + strict tool use, or structured outputs.
- **Computer use**: `computer_20251124` is rejected on the Claude API (Bedrock still accepts it); Haiku 5.5 also replaces `computer_20250124`. Use `computer_toolset_20260801` (see `../computer-use.md`).
- **Advisor**: advisor must be at least as capable as the executor; Fable/Mythos 5.2 executors accept only Fable/Mythos 5.2; Sonnet 5.5 rejects Opus 4.8/4.7/Sonnet 5 advisors (see `../advisor-tool.md`).
- **Preserved thinking**: blocks are kept only by the producing model or listed successors. Blocks from Fable/Mythos 5.2, Sonnet 5.5, Haiku 5.5 (and the 5.6 models) work only in the producing account and are dropped silently elsewhere. A failed **prefix check** (you edited `system`, `tools` or earlier messages, then sent thinking blocks back) returns 400 on Fable 5.2 and Mythos 5.2/5.1, and can return 400 on Fable 5.1, Opus 5.5, Sonnet 5.5 and Haiku 5.5 (on Bedrock and Google-managed Cloud, for accounts first using Claude on or after Aug 31, 2026), unless `thinking.block_binding.prefix_mismatch_behavior` is `"drop_block"` (beta header `thinking-binding-controls-2026-08-01`; `input_transformations` lists dropped blocks). Keep the default in production and keep conversations append-only.
- **Retention**: Fable/Mythos 5.1 and 5.2 require 30-day retention and are not available under ZDR unless authorized. Outputs carry a text watermark (non-default sampling params can remove it on older models).
- **Haiku 5.5** changes: tokenizer yields more tokens; adaptive thinking on by default; thinking text omitted unless `thinking.display` is `"summarized"`; 1M context but **priced by prompt length** (see `../models-and-pricing.md`).

## Pricing summary

> Source: https://platform.claude.com/docs/en/about-claude/pricing

Fable 5.2 / Mythos 5.2 $8/$40; Opus 5.5 $4/$20; Sonnet 5.5 and Sonnet 5 $2/$10; Haiku 5.5 $0.10/$0.50 (up to 100k prompt) or $0.50/$2.50 (over); cache reads 0.05x on Opus/Sonnet 5.5 and 0.025x on Fable/Mythos 5.1/5.2. Fast mode: Fable/Mythos 5.2 $16/$80, Opus 5.5 $8/$40. Fast mode is not offered on Opus 4.8.

Prices checked 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

## API version 2026-10-21

> Source: https://platform.claude.com/docs/en/api/migration-2026-10-21

Set `anthropic-version: 2026-10-21` (or upgrade to the SDK majors that send it by default: Python 2.0.0, TypeScript 1.0.0, Go 2.0.0 with module path `/v2`, Java 3.0.0, C# 13.0.0, PHP 1.0.0, Ruby 2.0.0, `ant` CLI 2.0.0; Apache 2.0). Breaking changes in the Messages API (also `count_tokens` and each Batch request): `temperature`, `top_p` and `top_k` return 400 at **any** value on **every** model; `document` blocks directly in `assistant` messages return 400; non-empty `citations` on `text` blocks in `user` messages return 400 (assistant-side citations and `"citations": {"enabled": true}` stay valid). Admin/Analytics API fields were renamed (e.g. API key `workspace_id` becomes `scope`). On Amazon Bedrock the new version applies only to Claude 4.7+ models; keep older models on their current version. SDK v1/v2 majors also drop client-side compaction in the tool runner and Text Completions. `2023-06-01` keeps working for existing code.

## Other changes since 2026-08-05 (platform release notes)

> Source: https://platform.claude.com/docs/en/release-notes/overview

- Retired: Opus 4.1 (Aug 5), Sonnet 4.5 (Nov 30). Deprecated: Opus 4.5 (retires Jan 22, 2027).
- Max request size for Messages and token counting raised from 32 MB to 128 MB (Oct 28).
- Skills (`/v1/skills`) and the Files API are GA; their beta headers are no longer needed (Aug 19).
- New betas worth knowing: per-message effort (`mid-conversation-output-config-2026-07-01`), message threads (`message-threads-2026-08-12`, server keeps conversation state), compaction on demand (`compact-2026-09-04`), inline tools (`inline-tools-2026-09-15`), `thinking.display: "updates"` (`thinking-display-updates-2026-08-18`), linked billing (`user-profiles-billing-2026-10-01`). Async tools (Dec 9) and OpenTelemetry export for Messages requests (beta, Oct 14) are also available. Details were not re-fetched beyond the release notes: treat parameter shapes as UNVERIFIED and read the feature page before use.

## Sources

- https://platform.claude.com/docs/en/models/opus-5-5/migration-guide
- https://platform.claude.com/docs/en/models/fable-5-2/migration-guide
- https://platform.claude.com/docs/en/build-with-claude/thinking
- https://platform.claude.com/docs/en/build-with-claude/effort
- https://platform.claude.com/docs/en/about-claude/pricing
- https://platform.claude.com/docs/en/api/migration-2026-10-21
- https://platform.claude.com/docs/en/release-notes/overview

Fetched: 2026-12-14
Re-verified 2026-12-25: https://platform.claude.com/docs/en/build-with-claude/preserved-thinking (and its prefix-checks page), https://platform.claude.com/docs/en/release-notes/overview.md

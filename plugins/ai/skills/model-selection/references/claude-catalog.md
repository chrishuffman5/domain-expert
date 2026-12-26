# Anthropic Claude: model catalog, pricing, and mechanics (as of 2026-12-25)

Prices checked (this file, unless noted) 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

Read when the question names Claude, Anthropic, Fable, Mythos, Opus, Sonnet, or Haiku, or asks for a Claude model ID / price / limit. Re-verify against the source URLs before quoting. Sections and rows still carrying 2026-08-05 data say so. The newest releases are Claude Opus 5.6 and Claude Sonnet 5.6 (2026-12-21).

## Current lineup

> Source: https://platform.claude.com/docs/en/models/overview, https://platform.claude.com/docs/en/models/fable-5-2/overview, https://platform.claude.com/docs/en/models/opus-5-6/overview, https://platform.claude.com/docs/en/models/sonnet-5-6/overview, https://platform.claude.com/docs/en/models/haiku-5-5/overview (fetched 2026-12-25)

Anthropic's stated default: start with **Opus 5.6** for most workloads; use **Fable 5.2** for demanding reasoning and long-horizon agentic work, or when evals on Opus 5.6 at higher effort still fall short.

All current Claude models take text and image input and emit text. Available via the Claude API, Amazon Bedrock, Claude Platform on AWS, Google Cloud (Google managed and Anthropic managed), and Microsoft Foundry, with per-platform exceptions in `cloud-availability.md`.

| Feature | Claude Fable 5.2 | Claude Opus 5.6 | Claude Sonnet 5.6 | Claude Haiku 5.5 |
|---|---|---|---|---|
| Claude API ID | `claude-fable-5-2` | `claude-opus-5-6` | `claude-sonnet-5-6` | `claude-haiku-5-5` |
| Released | 2026-11-09 | 2026-12-21 | 2026-12-21 | 2026-10-07 |
| Bedrock ID | `global.anthropic.claude-fable-5-2` (bedrock-runtime only) | `global.anthropic.claude-opus-5-6` (bedrock-runtime only) | `global.anthropic.claude-sonnet-5-6` (bedrock-runtime only) | `anthropic.claude-haiku-5-5` (mantle) |
| Google Cloud ID | `claude-fable-5-2` | `claude-opus-5-6` | `claude-sonnet-5-6` | `claude-haiku-5-5` |
| Price in/out per MTok | $8 / $40 | $4 / $20 | $2 / $10 | $0.10 / $0.50 up to 100K prompt; $0.50 / $2.50 above |
| Thinking | Adaptive, always on | Adaptive, always on | Adaptive, always on (`between_tools` rejected) | Adaptive |
| Default `effort` | `high` (levels low/medium/high/xhigh/max) | `medium` | `medium` | `medium` |
| Comparative latency | Moderate | Moderate | Fast | Fastest |
| Context window | 1M | 1M | 1M | 1M |
| Max output | 128K | 128K | 128K | 128K |
| Batch 300K output beta | No | No | No | Yes |
| Knowledge cutoff (reliable and training) | Jun 2026 | Oct 2026 | Oct 2026 | Jun 2026 |
| Retirement not sooner than | 2027-11-09 | 2027-12-21 | 2027-12-21 | 2027-10-07 |

**Moving from 5.5.** Both 5.6 models reject editing earlier turns when thinking blocks are replayed (400 by default), reject most non-JSON-Schema keywords in structured outputs and strict tools, can return the stop reason `schema_enforcement_failed` (Bedrock returns an error), reject `computer_20251124` (use `computer_toolset_20260801`), and reject some MCP server names. Sonnet 5.6 also lowers the default effort from `high` to `medium`, cannot run with thinking off, and does not accept Sonnet 5.5 as an advisor. Opus 5.6 requires 30-day data retention unless the organization is eligible for ZDR (400 on the Claude API, 403 on Google managed until data sharing is on); Sonnet 5.6 carries no such requirement.

**Fable 5.2 / Mythos 5.2 access.** Fable 5.2 is GA on every platform except Bedrock mantle. `claude-mythos-5-2` (released 2026-11-09) is the same model, specs and price as Fable 5.2 ("Claude Fable 5.2 for verified organizations"); status "Active (verification required)", only for organizations verified through Anthropic's Cyber Verification Program (the announcement also names a Life Sciences Verification Program). Fable carries the stronger cyber/bio safeguards. Mythos is not listed for Claude Platform on AWS (re-confirmed 2026-12-14). Earlier tiers: `claude-mythos-5-1` (2026-09-01, $10/$50, limited), `claude-mythos-5` (Project Glasswing invitation, per the 2026-08-05 snapshot), `claude-mythos-preview` deprecated since 2026-06-09.

**Vendor-reported Fable 5.2 claims** (anthropic.com announcement, not independently verified): outputs up to 30% faster than Fable 5.1; classifiers block about 55% fewer queries than Fable 5.1; ahead of Opus 5.5 on the vendor's own coding, agentic and HLE benchmarks. Use only as a shortlist signal.

Additional facts:

- **Every Claude model ID is a pinned snapshot.** Dated IDs (`…-20250929`) are fixed releases; from the 4.6 generation onward IDs use a dateless format that is *also* pinned. Fable 5.2's alias row repeats the ID.
- **Tokenizer:** Fable 5.2 uses the tokenizer introduced with Opus 4.7 (~555k words per 1M tokens), producing roughly **30% more tokens** than pre-4.7 models for the same text.
- **Data retention:** Fable 5.2 requires 30-day data retention and is not available under ZDR unless expressly authorized.
- **300k output beta:** with header `output-300k-2026-03-24`, the Message Batches API supports up to 300k output on Opus 5.5, Opus 5, Sonnet 5.5, Sonnet 5, Haiku 5.5, Opus 4.8/4.7/4.6 and Sonnet 4.6, not on Fable 5.2, Opus 5.6 or Sonnet 5.6.
- **Models API:** `GET /v1/models` returns `max_input_tokens`, `max_tokens`, and a `capabilities` object per model; between 2026-10-01 and 10-15 it gained `capabilities.thinking.types.between_tools`, `capabilities.thinking.types.disabled`, `capabilities.server_tools`, and `line`; by 2026-12-14 it also reports `capabilities.async_tools.supported` (async tools launched on the Messages API 2026-12-09; `tool_result` `status:"running"`; a 400 if unsupported).

### Per-model request rejections (400s)

> Source: https://platform.claude.com/docs/en/models/opus-5-6/migration-guide, https://platform.claude.com/docs/en/models/sonnet-5-6/migration-guide (fetched 2026-12-25); https://platform.claude.com/docs/en/models/fable-5-2/whats-new-fable-5-2, https://platform.claude.com/docs/en/models/haiku-5-5/overview (fetched 2026-11-13)

- **Fable 5.2, Opus 5.6, Sonnet 5.6, Opus 5.5, Sonnet 5.5, Haiku 5.5** reject `temperature`/`top_p`/`top_k` and forced `tool_choice` (`any`/`tool`). Use `auto` plus strict tool use.
- **Opus 5.6, Sonnet 5.6** also reject prefill, thinking budgets and turning thinking off.
- **Fable 5.2, Opus 5.5** reject `thinking` `enabled`/`disabled`. Sonnet 5.5 rejects `disabled`.
- **Haiku 5.5** additionally rejects prefill, `budget_tokens`, and `computer_20250124`.
- **Fable 5.2 only:** `computer_20251124` returns 400 everywhere except Bedrock (use `computer_toolset_20260801`); replaying a thinking block after editing system/tools/earlier messages returns 400 ("The block is bound to a different conversation"; stopgap beta `thinking-binding-controls-2026-08-01`); only Fable 5.2 / Mythos 5.2 can read Fable 5.2 thinking blocks (Opus 5.6 can also read them). A Fable 5.2 executor accepts only a Fable 5.2 / Mythos 5.2 advisor. Server-side fallback targets: Opus 4.8 and Opus 5.

### Previous generation (still Active)

> Source: https://platform.claude.com/docs/en/about-claude/model-deprecations, https://platform.claude.com/docs/en/models/overview and https://platform.claude.com/docs/en/release-notes/overview (fetched 2026-12-25); spec notes marked 2026-08-05 were not re-captured

| Model | Claude API ID | Price in/out | Notes |
|---|---|---|---|
| Opus 5.5 | `claude-opus-5-5` | $4 / $20 (cache read $0.20) | Released 2026-09-22; adaptive always on, default `medium`; cutoff Jun 2026; bedrock-mantle and runtime; Active, not sooner than 2027-09-22 |
| Sonnet 5.5 | `claude-sonnet-5-5` | $2 / $10 (cache read $0.10) | Released 2026-09-28; default `high`; `thinking:{type:"between_tools"}` at `high` or below; cutoff Jun 2026; Active, not sooner than 2027-09-28 |
| Fable 5.1 | `claude-fable-5-1` | $10 / $50 (cache read $0.25) | Released 2026-09-01; superseded by Fable 5.2; Active, retirement not sooner than 2027-09-01 |
| Mythos 5.1 | `claude-mythos-5-1` | $10 / $50 | Limited access, released 2026-09-01; Active, not sooner than 2027-09-01 |
| Fable 5 / Mythos 5 | `claude-fable-5` / `claude-mythos-5` | $10 / $50 | GA since 2026-06-09; 1M / 128k; cutoff Jan 2026 (2026-08-05); Active, not sooner than 2027-06-09 |
| Opus 5 | `claude-opus-5` | $5 / $25 | 1M / 128k; cutoff May 2026 (2026-08-05); fast mode still research preview ($10/$50, beta header, waitlist); Active, not sooner than 2027-07-24 |
| Sonnet 5 | `claude-sonnet-5` | **$2 / $10 (permanent)** | 2026-08-10: the intro price became standard; the planned 2026-09-01 rise to $3/$15 was cancelled; Active, not sooner than 2027-06-30 |
| Haiku 4.5 | `claude-haiku-4-5-20251001` (alias `claude-haiku-4-5`) | $1 / $5 | 200k / 64k; cutoff Feb 2025; still Active (deprecations page 2026-12-25) although its "not sooner than 2026-10-15" date has passed; no deprecation announced |

### Legacy models (2026-08-05 specs; status updated 2026-12-25)

| Feature | Opus 4.8 | Opus 4.7 | Opus 4.6 | Sonnet 4.6 | Sonnet 4.5 | Opus 4.5 |
|---|---|---|---|---|---|---|
| Claude API ID | `claude-opus-4-8` | `claude-opus-4-7` | `claude-opus-4-6` | `claude-sonnet-4-6` | `claude-sonnet-4-5-20250929` (**retired 2026-11-30** on Claude API; still on Bedrock bedrock-runtime) | `claude-opus-4-5-20251101` (**deprecated 2026-11-23, retires 2027-01-22** on Claude API; replacements `claude-opus-5-6` or `claude-opus-5-5`) |
| AWS Bedrock ID | `anthropic.claude-opus-4-8` | `anthropic.claude-opus-4-7` | `anthropic.claude-opus-4-6-v1` | `anthropic.claude-sonnet-4-6` | `anthropic.claude-sonnet-4-5-20250929-v1:0` | `anthropic.claude-opus-4-5-20251101-v1:0` |
| Google Cloud ID | `claude-opus-4-8` | `claude-opus-4-7` | `claude-opus-4-6` | `claude-sonnet-4-6` | `claude-sonnet-4-5@20250929` | `claude-opus-4-5@20251101` |
| Price in/out per MTok | $5/$25 | $5/$25 | $5/$25 | $3/$15 | $3/$15 | $5/$25 |
| Extended thinking | No | No | Yes (deprecated) | Yes (deprecated) | Yes | Yes |
| Adaptive thinking | Yes | Yes | Yes | Yes | No | No |
| Context window | 1M | 1M | 1M | 1M | 200k | 200k |
| Max output | 128k | 128k | 128k | 128k | 64k | 64k |
| Reliable knowledge cutoff | Jan 2026 | Jan 2026 | May 2025 | Aug 2025 | Jan 2025 | May 2025 |

`claude-opus-4-1-20250805` is **retired** on the Claude API (2026-08-05); the models overview lists it as retired except on Google managed and Bedrock. Opus 4 and Sonnet 4 are retired except on Google managed; Sonnet 4.5 retired except on Bedrock bedrock-runtime. Sonnet 4.5 no longer appears in the Foundry, Claude Platform on AWS, Google Anthropic-managed or Google managed ID tables . Opus 4.8 fast mode was **removed 2026-11-30** (`speed:"fast"` on `claude-opus-4-8` now errors; use Opus 5.5).

## Pricing detail

> Source: https://platform.claude.com/docs/en/about-claude/pricing and the per-model overview pages (fetched 2026-12-25)

Per million tokens, USD:

| Model | Base input | 5m cache write | 1h cache write | Cache hit/refresh | Output |
|---|---|---|---|---|---|
| Claude Fable 5.2 / Mythos 5.2 | $8 | $10 | $16 | $0.20 (0.025x) | $40 |
| Claude Fable 5.1 / Mythos 5.1 | $10 | $12.50 | $20 | $0.25 (0.025x) | $50 |
| Claude Fable 5 / Mythos 5 | $10 | $12.50 | $20 | $1 (0.1x) | $50 |
| Claude Opus 5.6 / 5.5 | $4 | $5 | $8 | $0.20 (0.05x) | $20 |
| Claude Opus 5 / 4.8 / 4.7 / 4.6 / 4.5 | $5 | $6.25 | $10 | $0.50 | $25 |
| Claude Sonnet 5.6 / 5.5 | $2 | $2.50 | $4 | **$0.10** (0.05x) | $10 |
| Claude Sonnet 5 (base made permanent 2026-08-10) | $2 | $2.50 | $4 | $0.20 | $10 |
| Claude Sonnet 4.6 / 4.5 (4.5 retired except Bedrock bedrock-runtime) | $3 | $3.75 | $6 | $0.30 | $15 |
| Claude Haiku 5.5, prompt ≤100K | $0.10 | $0.125 | $0.20 | $0.01 | $0.50 |
| Claude Haiku 5.5, prompt >100K | $0.50 | $0.625 | $1 | $0.05 | $2.50 |
| Claude Haiku 4.5 | $1 | $1.25 | $2 | $0.10 | $5 |
| Claude Opus 4.1 / Opus 4 (retired on Claude API; Opus 4.1 still on Bedrock, both on Google managed) | $15 | $18.75 | $30 | $1.50 | $75 |

### Prompt caching multipliers (relative to base input)

| Cache operation | Multiplier | Duration |
|---|---|---|
| 5-minute cache write | 1.25x base input | Valid 5 minutes |
| 1-hour cache write | 2x base input | Valid 1 hour |
| Cache read (hit) | 0.1x default; **0.05x** Opus 5.6 / 5.5 and Sonnet 5.6 / 5.5; **0.025x** Fable / Mythos 5.2 and 5.1 | Same duration as the preceding write |

Caching pays off after **one** cache read on the 5-minute tier (1.25x write) or **two** reads on the 1-hour tier (2x write); the cheaper reads on 5.x models only shorten the payback. Multipliers stack with the Batch API discount and the data-residency multiplier.

### Batch API (50% off input and output)

| Model | Batch input | Batch output |
|---|---|---|
| Claude Fable 5.2 / Mythos 5.2 | $4 | $20 |
| Claude Fable 5.1 / Fable 5 / Mythos 5.1 / Mythos 5 | $5 | $25 |
| Claude Opus 5.6 / 5.5 | $2 | $10 |
| Claude Opus 5 / 4.8 / 4.7 / 4.6 / 4.5 | $2.50 | $12.50 |
| Claude Sonnet 5.6 / 5.5 / 5 | $1 | $5 |
| Claude Sonnet 4.6 / 4.5 | $1.50 | $7.50 |
| Claude Haiku 5.5 (≤100K / >100K prompt) | $0.05 / $0.25 | $0.25 / $1.25 |
| Claude Haiku 4.5 | $0.50 | $2.50 |

All rows above are stated directly in the pricing page's batch table (fetched 2026-12-25); Opus 4.1 / Opus 4 batch is $7.50 / $37.50. Batch plus caching multipliers stack.

### Long context, data residency, fast mode

> Source: https://platform.claude.com/docs/en/about-claude/pricing and https://platform.claude.com/docs/en/build-with-claude/fast-mode (fetched 2026-12-25)

- **Long context:** Claude 4.6+ models include the full 1M window at **one rate**: a 900k-token request costs the same per token as a 9k one. **Exception: Haiku 5.5 steps up 5x once the prompt exceeds 100K tokens** ($0.10/$0.50 → $0.50/$2.50, cache rates likewise). Prompt length counts all input tokens including cache reads and writes; each request is priced on its own.
- **Data residency:** on Claude 4.6+, `inference_geo: "us"` applies a **1.1x multiplier** to every token category; global routing is standard price. The 1.1x also applies to Haiku 5.5's higher price tier.
- **Fast mode** (`speed:"fast"`), up to 2.5x output tokens/sec:

| Model | Fast price in/out | Status | Where |
|---|---|---|---|
| Fable 5.2 / Mythos 5.2 | $16 / $80 | Available, no beta header | Google Cloud (both offerings; Google sets the price on Google managed), Claude API, Foundry Anthropic-hosted (`claude-fable-5-2-fast`, `claude-mythos-5-2-fast`) |
| Opus 5.6 | $8 / $40 (Google sets the Google-managed price) | Available | Google Cloud only (Anthropic managed and Google managed); not on the Claude API |
| Opus 5.5 | $8 / $40 | Available, no beta header | Claude API, Foundry Azure-hosted (`claude-opus-5-5-fast`), Google Cloud Anthropic managed |
| Opus 5 | $10 / $50 | Research preview, needs `fast-mode-2026-02-01` beta; access via account manager | Claude API |
| Opus 4.8 | was $10 / $50 | **Removed 2026-11-30**: `speed:"fast"` on `claude-opus-4-8` returns an error; migrate to Opus 5.5 and keep `speed:"fast"` | n/a |

Not available on Claude Platform on AWS. Not available with the Batch API or with a Priority Tier commitment. Stacks with caching and data-residency multipliers; falling back to standard speed misses the prompt cache. Opus 4.6 with the beta header silently runs at standard speed (400 on Google Anthropic managed). Managed Agents: set `speed` on the agent's model object.

### Tool-use token overhead (pricing page, fetched 2026-12-25)

System-prompt tokens added by tool definitions. No Fable 5.2 row exists; the 5.6 and 5.5 Opus and Sonnet models have no `any`/`tool` figure (those models reject forced tool choice).

| Model | `auto` / `none` | `any` / `tool` |
|---|---|---|
| Opus 5.6 / Sonnet 5.6 | 285 | not stated |
| Opus 5.5 / Sonnet 5.5 | 286 | not stated |
| Haiku 5.5 | 286 | 406 |
| Opus 5 | 286 | 406 |
| Opus 4.8 | 290 | 410 |
| Opus 4.7 | 675 | 804 |
| Opus 4.6 | 497 | 589 |
| Sonnet 5 | 354 | 474 |
| Sonnet 4.6 | 497 | 589 |
| Opus 4.5 | 496 | 588 |
| Haiku 4.5 | 496 | 588 |

Computer/browser toolset overhead: `computer_toolset_20260801` adds ~4,500 input tokens, `browser_toolset_20260801` ~6,600 (about 4,590 / 6,670 on Sonnet 5). Server tool pricing: **web search** $10 per 1,000 searches plus tokens; **web fetch** free beyond token costs; **code execution** free with `web_search_20260209`+ or `web_fetch_20260209`+, otherwise billed by execution time (5-minute minimum, 1,550 free org-hours/month, then $0.05/hour/container).

## Billing and API changes that affect model choice

> Source: https://platform.claude.com/docs/en/release-notes/overview (fetched 2026-12-25; entries 2026-12-09 to 2026-12-22 read) and https://platform.claude.com/docs/en/api/migration-2026-10-21 (fetched 2026-11-13; breaking-changes section read in full, not re-fetched)

- **API version `2026-10-21`** (default in the latest SDK majors: Python `anthropic` 2.0.0, TypeScript `@anthropic-ai/sdk` 1.0.0, Go v2.0.0, Java 3.0.0, C# 13.0.0, PHP 1.0.0, Ruby 2.0.0, `ant` CLI 2.0.0): `temperature`, `top_p`, `top_k` return **400 on every model, even at default values**, with no replacement. A model that still honored them (e.g. Sonnet 4.6) loses the ability to lower temperature; keep such requests on `2023-06-01`. Also: `document` blocks directly in assistant messages → 400 (inside tool results is fine); `citations` on user-message text blocks → 400. The SDKs send the key as `Authorization: Bearer` (not `X-Api-Key`, except Foundry clients) and drop Text Completions.
- **Bedrock:** models 4.6 and lower do not support `2026-10-21` on Bedrock; pin the older SDK major for them.
- **Refusal billing (2026-09-24):** refusals before any output are billed again when `stop_details.category` is `bio`, `frontier_llm` or `reasoning_extraction`.
- **Watermark (2026-11-03, extended 2026-11-16):** text watermark on Mythos 5, Opus 4.7 and Sonnet 4.6 output; from 2026-11-16 also Opus 4.6, Opus 4.5, Sonnet 4.5 and Haiku 4.5 "on supported platforms".
- **Async tools (2026-12-09):** Messages API accepts `tool_result` with `status:"running"`; check `capabilities.async_tools.supported`. Also in beta for Managed Agents (`async_tools: {"type":"enabled"}`).
- **Platform (2026-11-17 to 12-08):** Enterprise Frontier Safeguards beta on Claude Platform, Claude Platform on AWS and Google Cloud (Anthropic managed) 2026-11-23; Claude Managed Agents beta on Amazon Bedrock (AWS operates and bills) 2026-12-01; Terraform provider beta `anthropics/anthropic` 2026-12-03.
- **Computer/browser toolsets (2026-08-19/20):** `computer_toolset_20260801` and `browser_toolset_20260801` on the Claude API and Google Cloud for Fable 5, Mythos 5, Opus 5, Sonnet 5 and Opus 4.8.
- **December 2026 additions:** Resumable Messages (beta, `resumption-2026-10-08`, 2026-12-22); MCP tool images (beta, `mcp-client-2026-11-21`, 2026-12-18); thinking titles (beta, `thinking-display-titles-2026-12-01`, `thinking.display: "titles"`); Rust SDK public beta (2026-12-16).
- **Fable 5.2 betas:** compaction on demand (`compact-2026-09-04`), mid-conversation tool changes (`inline-tools-2026-09-15`).

### Worked cost example

- Claude Managed Agents, Opus 5.6, one-hour session, 50,000 input + 15,000 output tokens, no caching: input $0.20 + output $0.30 + session runtime (1 hr x $0.08) = **$0.58**. With 40,000 of the input tokens served as cache reads (0.05x): **$0.428** (pricing page).

### Anthropic's own cost-optimization guidance

1. Start with Opus 5.6 for most workloads, then try a lower effort level, Sonnet 5.6 or Haiku 5.5 and compare cost per completed task.
2. Use prompt caching for repeated context.
3. Batch non-time-sensitive operations.
4. Monitor usage patterns to find optimization opportunities.

## Sources

- https://platform.claude.com/docs/en/models/overview
- https://platform.claude.com/docs/en/models/fable-5-2/overview
- https://platform.claude.com/docs/en/models/fable-5-2/whats-new-fable-5-2
- https://platform.claude.com/docs/en/models/mythos-5-2/overview
- https://platform.claude.com/docs/en/models/opus-5-6/overview (and whats-new, migration-guide)
- https://platform.claude.com/docs/en/models/sonnet-5-6/overview (and whats-new, migration-guide)
- https://platform.claude.com/docs/en/models/opus-5-5/overview
- https://platform.claude.com/docs/en/models/sonnet-5-5/overview
- https://platform.claude.com/docs/en/models/haiku-5-5/overview
- https://platform.claude.com/docs/en/about-claude/pricing
- https://platform.claude.com/docs/en/about-claude/model-deprecations
- https://platform.claude.com/docs/en/build-with-claude/fast-mode
- https://platform.claude.com/docs/en/release-notes/overview
- https://platform.claude.com/docs/en/api/migration-2026-10-21
- https://www.anthropic.com/claude-fable-and-mythos-5-2
- https://platform.claude.com/docs/en/about-claude/models/overview (2026-08-05 rows)

Fetched: 2026-12-25 for models/overview, opus-5-6 and sonnet-5-6 pages, pricing, model-deprecations, fast-mode, release-notes/overview. Fetched 2026-12-14: fable-5-2, opus-5-5, sonnet-5-5 and haiku-5-5 overviews. Fetched 2026-11-13: whats-new-fable-5-2, mythos-5-2/overview, api/migration-2026-10-21, the Anthropic announcement. Rows marked 2026-08-05 were carried forward.

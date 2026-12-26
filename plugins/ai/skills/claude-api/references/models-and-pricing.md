# Models, Context Windows, and Pricing

Figures below were re-verified against Anthropic's docs on 2026-12-25 (originally fetched 2026-08-05). Prices and lineups move — re-verify against the source URLs before using these in a budget or contract.

## Current model lineup

> Source: https://platform.claude.com/docs/en/models/overview

| Model | Claude API ID (= alias) | Amazon Bedrock ID | Google Cloud (Google managed) / Foundry / Platform on AWS ID | Context | Max output | Thinking | Default effort | Reliable knowledge cutoff | Earliest retirement |
|---|---|---|---|---|---|---|---|---|---|
| Claude Fable 5.2 | `claude-fable-5-2` | `global.anthropic.claude-fable-5-2` | `claude-fable-5-2` | 1M | 128k | Adaptive (always on) | `high` | Jun 2026 | not before Nov 9, 2027 |
| Claude Opus 5.6 | `claude-opus-5-6` | `global.anthropic.claude-opus-5-6` | `claude-opus-5-6` | 1M | 128k | Adaptive (always on) | `medium` | Oct 2026 | not before Dec 21, 2027 |
| Claude Sonnet 5.6 | `claude-sonnet-5-6` | `global.anthropic.claude-sonnet-5-6` | `claude-sonnet-5-6` | 1M | 128k | Adaptive (always on) | `medium` | Oct 2026 | not before Dec 21, 2027 |
| Claude Haiku 5.5 | `claude-haiku-5-5` | `anthropic.claude-haiku-5-5` | `claude-haiku-5-5` | 1M | 128k | Adaptive | `medium` | Jun 2026 | not before Oct 7, 2027 |
| Claude Mythos 5.2 (limited availability, verified orgs only) | `claude-mythos-5-2` | — | — | 1M | 128k | Adaptive (always on) | `high` | — | — |

Earlier models (all pinned snapshots; read the overview page for their Bedrock and Google Cloud IDs):

| Model | Claude API ID | Context | Max output | Status |
|---|---|---|---|---|
| Claude Opus 5.5 | `claude-opus-5-5` | 1M | 128k | available (default effort `medium`; not before Sep 22, 2027) |
| Claude Sonnet 5.5 | `claude-sonnet-5-5` | 1M | 128k | available (default effort `high`; not before Sep 28, 2027) |
| Claude Fable 5.1 / Mythos 5.1 | `claude-fable-5-1` / `claude-mythos-5-1` | 1M | 128k | available |
| Claude Fable 5 / Mythos 5 | `claude-fable-5` / `claude-mythos-5` | 1M | 128k | available |
| Claude Opus 5 | `claude-opus-5` | 1M | 128k | available |
| Claude Opus 4.8 / 4.7 / 4.6 | `claude-opus-4-8` / `-4-7` / `-4-6` | 1M | 128k | available (4.6: manual extended thinking deprecated) |
| Claude Opus 4.5 | `claude-opus-4-5-20251101` (alias `claude-opus-4-5`) | 200k | 64k | **deprecated, retires Jan 22, 2027** (announced Nov 23, 2026) |
| Claude Sonnet 5 | `claude-sonnet-5` | 1M | 128k | available |
| Claude Sonnet 4.6 | `claude-sonnet-4-6` | 1M | 128k | available |
| Claude Sonnet 4.5 | `claude-sonnet-4-5-20250929` | 200k | 64k | **retired Nov 30, 2026** (still on Bedrock `bedrock-runtime`) |
| Claude Haiku 4.5 | `claude-haiku-4-5-20251001` (alias `claude-haiku-4-5`) | 200k | 64k | available; last model on manual extended thinking (`budget_tokens`) |
| Claude Opus 4.1 / Opus 4 / Sonnet 4 | — | — | — | retired (Opus 4.1 retired Aug 5, 2026) except on some partner clouds |

Rules that follow from the tables:

- Every model ID is a **pinned snapshot**. Dated IDs are obviously fixed; from Claude 4.6 onward the *dateless* IDs are pinned too. There is no evergreen "latest" pointer.
- Claude 4.7+ (all 5.x models) use a newer tokenizer producing **~30% more tokens** for the same text than Sonnet 4.6 and earlier. Recount; never carry old estimates across that boundary.
- Default `effort` is `high` on every model that supports effort **except Opus 5.6, Sonnet 5.6, Opus 5.5 and Haiku 5.5, which default to `medium`**. A request that omits `effort` therefore runs one level lower on those models than on Opus 5 or Sonnet 5.5.
- Max output above is the **synchronous** ceiling. On the Message Batches API, Opus 5.5/5/4.8/4.7/4.6, Sonnet 5.5/5/4.6, and Haiku 5.5 reach **300k output tokens** with beta header `output-300k-2026-03-24`. Opus 5.6 and Sonnet 5.6 do not: the header has no effect on them.
- **Opus 5.6** requires 30-day data retention unless the organization is eligible to use it under ZDR; a request that does not meet this returns 400 on the Claude API. On Microsoft Foundry it needs a Hosted-on-Anthropic deployment.
- `GET /v1/models` returns `max_input_tokens`, `max_tokens`, `line`, and a `capabilities` object (incl. `thinking.types.disabled`, `thinking.types.between_tools`, `server_tools`, `async_tools`) — prefer it to hardcoding.
- Bedrock offers global and regional endpoints for Sonnet 4.5+; Google Cloud offers global, multi-region, and regional. Regional/multi-region endpoints carry a 10% premium over global.
- "Claude Platform on AWS" uses **Claude API model IDs**, not Bedrock-style IDs, and follows Anthropic's deprecation schedule.

## Base pricing (per MTok, USD)

> Source: https://platform.claude.com/docs/en/about-claude/pricing

| Model | Base input | 5m cache write | 1h cache write | Cache hit/refresh | Output |
|---|---|---|---|---|---|
| Claude Fable 5.2 / Mythos 5.2 | $8 | $10 | $16 | $0.20 (0.025x) | $40 |
| Claude Fable 5.1 / Mythos 5.1 | $10 | $12.50 | $20 | $0.25 (0.025x) | $50 |
| Claude Fable 5 / Mythos 5 | $10 | $12.50 | $20 | $1 | $50 |
| Claude Opus 5.6 / 5.5 | $4 | $5 | $8 | $0.20 (0.05x) | $20 |
| Claude Opus 5 / 4.8 / 4.7 / 4.6 / 4.5 | $5 | $6.25 | $10 | $0.50 | $25 |
| Claude Sonnet 5.6 / 5.5 | $2 | $2.50 | $4 | $0.10 (0.05x) | $10 |
| Claude Sonnet 5 | $2 | $2.50 | $4 | $0.20 | $10 |
| Claude Sonnet 4.6 | $3 | $3.75 | $6 | $0.30 | $15 |
| Claude Haiku 5.5 (prompt up to 100k tokens) | $0.10 | $0.125 | $0.20 | $0.01 | $0.50 |
| Claude Haiku 5.5 (prompt over 100k tokens) | $0.50 | $0.625 | $1 | $0.05 | $2.50 |
| Claude Haiku 4.5 | $1 | $1.25 | $2 | $0.10 | $5 |

Retired models (Opus 4.1/4 at $15/$75, Sonnet 4.5/4 at $3/$15) remain listed on the pricing page for partner clouds only.

**Sonnet 5 is $2/$10 permanently.** The introductory rate announced for through Aug 31, 2026 became the standard price on Aug 10, 2026; the scheduled increase to $3/$15 on Sep 1, 2026 never happened. Do not model Sonnet 5 at $3/$15.

Prices checked 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

**Long context is not surcharged** on Claude 4.6+ except **Haiku 5.5**, which is priced by prompt length: a request whose prompt (all input tokens including cache reads/writes) exceeds 100,000 tokens pays the higher row, even if part of it is a cache hit. The 1.1x data-residency multiplier also applies to the higher rows.

### Batch pricing (50% off base)

| Model | Batch input | Batch output |
|---|---|---|
| Claude Fable 5.2 / Mythos 5.2 | $4 | $20 |
| Claude Fable 5.1 / 5, Mythos 5.1 / 5 | $5 | $25 |
| Claude Opus 5.6 / 5.5 | $2 | $10 |
| Claude Opus 5 / 4.8 / 4.7 / 4.6 / 4.5 | $2.50 | $12.50 |
| Claude Sonnet 5.6 / 5.5 / 5 | $1 | $5 |
| Claude Sonnet 4.6 | $1.50 | $7.50 |
| Claude Haiku 5.5 (up to 100k / over 100k prompt) | $0.05 / $0.25 | $0.25 / $1.25 |
| Claude Haiku 4.5 | $0.50 | $2.50 |

Prices checked 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

### Fast mode

> Source: https://platform.claude.com/docs/en/about-claude/pricing

| Model | Input | Output |
|---|---|---|
| Claude Fable 5.2 / Mythos 5.2 | $16/MTok | $80/MTok |
| Claude Opus 5.5 | $8/MTok | $40/MTok |
| Claude Opus 5.6 (Claude Models on Google Cloud only) | $8/MTok | $40/MTok |
| Claude Opus 5 (research preview) | $10/MTok | $50/MTok |

Up to 2.5x faster output (`speed: "fast"`). Opus 5.5 fast mode left research preview Oct 15, 2026 (the `fast-mode-2026-02-01` header is no longer required for it but still accepted; Opus 5 still needs it); Fable 5.2 fast mode needs no beta header. An unsupported model with `speed: "fast"` returns an error (Opus 4.8 included). On the Claude API the models are Fable/Mythos 5.2, Opus 5.5 and Opus 5 (preview), not Opus 5.6. Check the availability table per platform: https://platform.claude.com/docs/en/build-with-claude/fast-mode. Google Cloud (Google managed) sets its own fast mode prices. Applies across the full context window. **Not available with the Batch API.** Stacks with caching and data-residency multipliers.

### Multipliers

| Multiplier | Value | Applies to |
|---|---|---|
| Batch API | 0.5x | input + output |
| 5-minute cache write | 1.25x base input | write only |
| 1-hour cache write | 2x base input | write only |
| Cache read (hit) | 0.1x base input on most models; **0.05x on Opus 5.6/5.5 and Sonnet 5.6/5.5, 0.025x on Fable/Mythos 5.2 and 5.1** | read only |
| `inference_geo: "us"` | 1.1x | every token category, Claude 4.6+ only (400 on earlier models) |

The 1.1x US data-residency multiplier also applies to Microsoft Foundry's US Data Zone Standard deployment. Multipliers stack.

## Tool token overhead

> Source: https://platform.claude.com/docs/en/about-claude/pricing

Added to input tokens whenever at least one tool is supplied:

| Model | `tool_choice: auto/none` | `tool_choice: any/tool` |
|---|---|---|
| Claude Opus 5.6 / Sonnet 5.6 | 285 | n/a (forced `any`/`tool` rejected) |
| Claude Opus 5.5 | 286 | n/a (forced `any`/`tool` rejected) |
| Claude Sonnet 5.5 | 286 | n/a (forced `any`/`tool` rejected) |
| Claude Haiku 5.5 | 286 | 406 |
| Claude Opus 5 | 286 | 406 |
| Claude Opus 4.8 | 290 | 410 |
| Claude Opus 4.7 | 675 | 804 |
| Claude Opus 4.6 / Sonnet 4.6 / Haiku 4.5 / Opus 4.5 | ~496–497 | ~588–589 |
| Claude Sonnet 5 | 354 | 474 |
| Claude Opus 4.1 / 4 / Sonnet 4 (retired) | 313 | 315 |
| Claude Haiku 3.5 (retired) | 264 | 355 |

Per-tool costs on top of that overhead:

- **Bash tool**: +325 input tokens/definition on Claude 4.7 and later; +244 on Claude 4.6 and earlier.
- **Text editor tool** (`text_editor_20250728`): +974 input tokens on Claude 4.7 and later, +745 on 4.6 and earlier.
- **Computer use**: `computer_toolset_20260801` with default members adds ~4,500 input tokens (~4,590 on Sonnet 5, ~4,520 on other supported models; disabling `zoom` saves ~410). Earlier `computer_20251124`/`computer_20250124`: ~735 tokens per definition plus 466–499 system-prompt tokens. Plus screenshot image and tool-result tokens.
- **Browser use** (`browser_toolset_20260801`): ~6,600 input tokens with default members (~6,670 on Sonnet 5).
- **Web search**: **$10 per 1,000 searches** plus standard token costs. One search = one use regardless of result count; errored searches are not billed.
- **Web fetch**: no surcharge beyond tokens. Sizing: ~10 kB page ≈ 2,500 tokens; ~100 kB doc ≈ 25,000; ~500 kB PDF ≈ 125,000. Cap with `max_content_tokens`.
- **Code execution**: free alongside `web_search_20260209`+ or `web_fetch_20260209`+. Standalone, billed by execution time with a 5-minute minimum, **1,550 free hours/org/month**, then **$0.05/hour/container**. Attaching files bills execution time even if the tool is never called, because files preload onto the container.

Prices checked 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

## Claude Platform on AWS billing

> Source: https://platform.claude.com/docs/en/about-claude/pricing

Bills through AWS/Azure Marketplace in **Claude Consumption Units**: token usage is rated in USD at standard per-model/feature rates, discounts are applied, then converted at **$0.01/CCU** and reported hourly. Postpaid only, no prepaid credits. `inference_geo: "us"` applies its 1.1x before CCU conversion.

Prices checked 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

## Worked cost example

> Source: https://platform.claude.com/docs/en/about-claude/pricing

Claude Managed Agents, Opus 5.5, one hour, 50k input / 15k output:

- Input: 50,000 × $4/1M = $0.20
- Output: 15,000 × $20/1M = $0.30
- Session runtime: 1.0 hr × $0.08/hr = $0.08
- **Total $0.58** with no caching.

With 40k of the 50k input served from cache (0.05x on Opus 5.5): uncached input $0.04 + cache read $0.008 + output $0.30 + runtime $0.08 = **$0.428** — a 26% cut from caching alone.

Prices checked 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

## Spend caps

> Source: https://platform.claude.com/docs/en/about-claude/pricing

Monthly spend caps by tier: Start $500, Build $1,000, Scale $200,000, Custom negotiated (no cap). Rate-limit tables are in `rate-limits-and-token-counting.md`.

Prices checked 2026-12-26: https://platform.claude.com/docs/en/api/rate-limits

## Sources

- https://platform.claude.com/docs/en/about-claude/models/overview
- https://platform.claude.com/docs/en/about-claude/pricing
- https://platform.claude.com/docs/en/release-notes/overview

Fetched: 2026-08-05
Re-verified 2026-12-25: https://platform.claude.com/docs/en/about-claude/pricing.md, https://platform.claude.com/docs/en/models/overview.md, https://platform.claude.com/docs/en/release-notes/overview.md, https://platform.claude.com/docs/en/about-claude/model-deprecations.md, https://platform.claude.com/docs/en/build-with-claude/fast-mode.md

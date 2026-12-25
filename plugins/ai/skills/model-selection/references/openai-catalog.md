# OpenAI: model catalog, pricing, and selection framework (as of 2026-12-25)

Read when the question names OpenAI, GPT, Codex, o-series, Sora, gpt-oss, the Decisions API, or asks for an OpenAI model ID / price / limit. Re-verify against the source URLs before quoting. Rows and sections still carrying older dates say so.

Sourcing note: `platform.openai.com/docs/models` and `platform.openai.com/docs/pricing` issue a permanent 301 to `developers.openai.com/api/docs/…`. The URLs cited here are the redirect targets, OpenAI's current official API documentation host.

## Current flagship family: GPT-6.3 / GPT-6.2 / GPT-6.1 / GPT-6

The newest releases are `gpt-6.3-astra` (2026-12-11, newest flagship), `gpt-live-1.2` (2026-12-18, voice) and `gpt-6.2-cyber` (2026-12-21, restricted).

> Source: https://developers.openai.com/api/docs/models, …/models/gpt-6.3-astra, …/gpt-6.2-astra, …/gpt-6.2-sol, …/guides/model-selection, https://developers.openai.com/api/docs/changelog (fetched 2026-12-14; index and changelog 2026-12-25); 6.1 / 6 rows from the 2026-11-13 model pages

All current flagship models share a 1,050,000-token context, 922,000 max input and 128,000 max output. The models index lists four flagships: `gpt-6.3-astra`, `gpt-6.2-sol`, `gpt-6.1-terra`, `gpt-6-luna`. Older Astra/Sol IDs still have pricing and model pages and are not in the deprecations tables.

| Model | Model ID | Positioning (vendor wording) | Released | Cutoff | Input / cached / output $/MTok |
|---|---|---|---|---|---|
| GPT-6.3 Astra | `gpt-6.3-astra` | "Our flagship model for your hardest projects" (complex coding, visual design, research) | 2026-12-11 (changelog) | May 18, 2026 | $8 / $0.40 / $40 (cache write $10 at 30 min, $20 at 12 h) |
| GPT-6.2 Sol | `gpt-6.2-sol` | "Our go-to model for everyday work, from coding to powering agents at scale"; the model-selection guide's default starting point at medium effort | 2026-11-17 (changelog) | Jun 1, 2026 (Azure lists July 2026: conflict) | $2 / $0.10 / $10 (cache write $2.50 / $5) |
| GPT-6.2 Astra | `gpt-6.2-astra` | "A reasoning model for coding, computer use, and document editing" | 2026-11-17 (changelog; Azure agrees) | May 18, 2026 | $8 / $0.40 / $40 (cache write $10 / $20) |
| GPT-6 Astra | `gpt-6-astra` | "Our most capable model for the most demanding work" | **Conflict:** 2026-09-29 (OpenAI changelog) vs 2026-09-03 (Azure version) | Apr 30, 2026 | $10 / $1 / $50 (cache write $12.50 / $25) |
| GPT-6.1 Sol | `gpt-6.1-sol` | "Near-Astra performance for complex work at a lower cost" | 2026-09-29 | Apr 30, 2026 | $2 / $0.10 / $10 (cache write $2.50 / $5) |
| GPT-6 Sol | `gpt-6-sol` | "Built for complex coding and agentic workflows" | 2026-09-22 | Apr 20, 2026 | $2 / $0.20 / $10 |
| GPT-6.1 Terra | `gpt-6.1-terra` | "Fast, efficient model for visual reasoning, precise computer use, and clear, natural writing" | 2026-10-26 | Jun 1, 2026 | $1 / $0.05 / $5 (cache write $1.25 / $2.50) |
| GPT-6 Luna | `gpt-6-luna` | "Our most efficient model for focused, high-volume tasks" | 2026-09-22 | May 18, 2026 | $0.10 / $0.01 / $0.50 (cache write $0.125 / $0.25) |

Effort levels are `none`, `low`, `medium`, `high`, `xhigh`, `max`. Each model ID is its only snapshot. 6.3 Astra's model page lists `low` through `max` (default not stated); 6.2 Astra/Sol pages say the API rejects `none` and do not list the other levels. 6.1 Sol and 6 Astra: low → max, no `none`. 6.1 Terra, 6 Sol, 6 Luna: none → max, default medium. The 6.3 / 6.2 model pages state no release date; dates above come from the changelog.

Model-specific constraints:

- **`gpt-6.3-astra`:** text + image + **audio** in (audio only via Responses API), text out; Chat Completions, Responses, Batch. **No Ultrafast, no Flex.** Fast mode 2x. Responses API adds the `video_read` tool and **persistent reasoning (beta): up to 24 hours per turn**; omit reasoning effort when using it. No fine-tuning, no predicted outputs, no Realtime/Assistants/image/speech/transcription endpoints. Standard rate limits: Build 5,000 RPM / 1M TPM, Launch 10,000 / 4M, Grow 15,000 / 40M. Data residency not stated on the page.
- **`gpt-6.2-astra` / `gpt-6.2-sol`:** text + image in, text out; Chat Completions, Responses, Batch; tool calling needs the Responses API (changelog 2026-11-17); the changelog flags changes to reasoning preservation and the `instructions` field. The pricing page says both are Batch-only and do not support Flex (the model pages still list Chat Completions and Responses: read as "no Flex"). `gpt-6.2-astra` has a multi-agent beta in Responses. Ultrafast is promo-priced 3x until 2027-02-28, then 6x (see pricing modifiers). Rate limits as for 6.3 Astra.
- **`gpt-6-astra`:** no `none` effort, no custom `temperature`/`top_p`, no logprobs; tool calling needs the Responses API. Ultrafast since 2026-09-29 (US data residency only).
- **`gpt-6.1-sol`:** Chat Completions, Responses, Batch; tool calling needs the Responses API. Ultrafast since 2026-10-08 (Responses API).
- **`gpt-6.1-terra`:** Chat Completions, Responses, Batch. Not Realtime, fine-tuning or embeddings. Responses tools include web/file search, image generation, code interpreter, hosted shell, apply patch, skills, computer use, MCP and tool search.
- **`gpt-6-luna`:** Chat Completions function calling only when effort = `none`. EU residency for Standard/Fast/Flex/Batch. Sole model on the Decisions API.
- **`gpt-6-sol` / `gpt-6-luna`:** a 2026-09-25 image-encoding bug fix affected both; re-run image-input evals built before that date.
- **Background windows (Responses beta, 2026-11-17):** 2-hour and 8-hour completion windows for `gpt-6.3-astra`, `gpt-6.2-astra`, `gpt-6.2-sol`, `gpt-6.1-terra`, `gpt-6-luna` at **30% / 40% below Standard** (pricing page, 2026-12-14).
- **Flex wind-down:** since 2026-11-17 new models do not support Flex; "Flex remains available on supported models while the beta winds down" (no shutdown date).
- **Healthcare configurations** (Responses API, eligible customers): `gpt-6.3-astra-healthcare`, `gpt-6.2-astra-healthcare`, `gpt-6.2-sol-healthcare`, `gpt-6.1-terra-healthcare`, `gpt-6-luna-healthcare`, `gpt-6-astra-healthcare`, `gpt-6.1-sol-healthcare`; same per-token rates as the base model; web search uses a medical-sources index. A `gpt-6.2-astra-law` and `gpt-6-astra-law` price row also exists; their pages were not fetched.

### Decisions API (`gpt-6-luna` only)

> Source: https://developers.openai.com/api/docs/guides/decisions and https://developers.openai.com/api/docs/changelog (fetched 2026-12-14)

- **GA** (beta 2026-10-06, GA 2026-10-22). `POST /v1/decisions`; "Currently, only `gpt-6-luna` is supported."
- Question types: **predicate** (probability 0–1), **choice** (distribution + confidence), **score** (probability-weighted level index, 2–10 levels). **Up to 400 questions per request** (200 during beta), each with a unique `name`.
- Inputs: text or a message array incl. images (base64 data URL or http URL) and JSON input; `file_id` not supported. Since the beta: prompt caching, conversation history, usage reporting, GPT-Live integration, Private Link.
- Pricing: uncached input $0.10/MTok, cache hits discounted, cache writes charged, **output tokens not charged**. Regional and long-context multipliers apply. Reusable prefix must be at least 1,024 tokens.
- Use it for high-volume classification, routing and scoring where a calibrated probability is the output. Whether Jev or another decision model fits better is out of scope here (route to `ai-models-specialist`).

### Long-context meter

> Source: https://developers.openai.com/api/docs/pricing.md and the model pages (fetched 2026-12-25)

OpenAI charges a **higher rate for the whole request once input exceeds 272K tokens**, unlike Claude 4.6+ (flat across 1M, except Haiku 5.5's 100K step). Rule on the model pages: input and cache rates 2x, output 1.5x.

| Model | Standard in/out | >272K in / cached / out |
|---|---|---|
| `gpt-6.3-astra`, `gpt-6.2-astra` | $8 / $40 | $16 / $0.80 / $60 |
| `gpt-6-astra` | $10 / $50 | $20 / $2 / $75 |
| `gpt-6.2-sol`, `gpt-6.1-sol` | $2 / $10 | $4 / $0.20 / $15 |
| `gpt-6-sol` | $2 / $10 | $4 / $0.40 / $15 |
| `gpt-6.1-terra` | $1 / $5 | $2 / $0.10 / $7.50 |
| `gpt-6-luna` | $0.10 / $0.50 | $0.20 / $0.02 / $0.75 |
| `gpt-5.6-sol` | $5 / $30 | $10 / $1 / $45 |
| `gpt-5.6-terra` | $2 / $12 | $4 / $0.40 / $18 |
| `gpt-5.6-luna` | $0.20 / $1.20 | $0.40 / $0.04 / $1.80 |
| `gpt-5.5` / `gpt-5.4` | $5 / $30 ; $2.50 / $15 | $10 / $45 ; $5 / $22.50 |

## Full current pricing table

> Source: https://developers.openai.com/api/docs/pricing.md (fetched 2026-12-25)

Per 1M tokens, Standard, prompts ≤272K, USD:

| Model | Input | Cached input | Output | Notes |
|---|---|---|---|---|
| `gpt-6.3-astra` | $8.00 | $0.40 | $40.00 | Released 2026-12-11; Batch $4/$20; Fast $16/$80 |
| `gpt-6.2-astra` | $8.00 | $0.40 | $40.00 | Batch $4/$20; Fast $16/$80; Ultrafast $24/$120 (promo) |
| `gpt-6-astra` | $10.00 | $1.00 | $50.00 | Batch $5/$25; Fast $20/$100; Ultrafast $60/$300 |
| `gpt-6.2-sol` | $2.00 | $0.10 | $10.00 | Batch $1/$5; Fast $4/$20; Ultrafast $6/$30 (promo) |
| `gpt-6.1-sol` | $2.00 | $0.10 | $10.00 | Batch $1/$5; Fast $4/$20; Ultrafast $12/$60 |
| `gpt-6-sol` | $2.00 | $0.20 | $10.00 | Batch $1/$5; Fast $4/$20; not deprecated |
| `gpt-6.1-terra` | $1.00 | $0.05 | $5.00 | Batch $0.50/$2.50; Fast $2/$10 |
| `gpt-6-luna` | $0.10 | $0.01 | $0.50 | Batch $0.05/$0.25; Fast $0.20/$1 |
| `gpt-5.6-sol` (alias `gpt-5.6`) | **$5.00** | $0.50 | **$30.00** | **Promo ended: $4/$20 gone; page shows list $5/$30, no promo note.** Cache write $6.25 / $12.50; Batch $2.50/$15; Fast $10/$60 |
| `gpt-5.6-terra` | $2.00 | $0.20 | $12.00 | Batch $1/$6; Fast $4/$24 |
| `gpt-5.6-luna` | $0.20 | $0.02 | $1.20 | Batch $0.10/$0.60; Fast $0.40/$2.40 |
| `gpt-5.5` | $5.00 | $0.50 | $30.00 | 272K context limit (2026-08-05); Batch $2.50/$15; Fast $12.50/$75 |
| `gpt-5.5-pro` | $30.00 | — | $180.00 | Batch $15/$90 |
| `gpt-5.4` | $2.50 | $0.25 | $15.00 | 272K context limit (2026-08-05); Batch $1.25/$7.50 |
| `gpt-5.4-pro` | $30.00 | — | $180.00 | Batch $15/$90 |
| `gpt-5.4-mini` | $0.75 | $0.075 | $4.50 | Fast $1.50/$9 |
| `gpt-5.4-nano` | $0.20 | $0.02 | $1.25 | **Deprecated, shutdown 2027-04-01 → `gpt-6-luna`** |
| `gpt-5.2` / `gpt-5.2-pro` | $1.75 / $21.00 | $0.175 / — | $14.00 / $168.00 | Listed, no shutdown row; EU residency + fast/priority tier deprecated (shutdown 2027-01-11) |
| `gpt-5.1` | $1.25 | $0.125 | $10.00 | **Deprecated, shutdown 2027-04-01 → `gpt-6.2-sol`** |
| `gpt-4.1` / `gpt-4.1-mini` | $2.00 / $0.40 | $0.50 / $0.10 | $8.00 / $1.60 | Shutdown 2027-01-14 → `gpt-6-luna` |
| `gpt-4o` / `gpt-4o-mini` | $2.50 / $0.15 | $1.25 / $0.075 | $10.00 / $0.60 | Dated snapshots shut down 2027-01-14 → `gpt-6-luna` |

`gpt-5`, `gpt-5-mini`, `gpt-5-nano`, `gpt-5-pro`, `o3`, `o3-pro` are no longer priced: the deprecations page still lists their **2026-12-11 shutdown** under "Upcoming" (status Deprecated) with no post-shutdown confirmation; treat as retired. `gpt-oss-120b` / `gpt-oss-20b` have no OpenAI price (open weights).

**Pricing modifiers:** Batch **50%**; Flex near Batch (not on 6.3 Astra, 6.2 Astra, 6.2 Sol); Fast (renamed from Priority 2026-07-30) **2x**; **Ultrafast 6x Standard** (`gpt-6-astra`, `gpt-6.1-sol`) or **3x promo through 2027-02-28, 6x from 2027-03-01** (`gpt-6.2-astra`, `gpt-6.2-sol`; page: "Promotional Ultrafast pricing ... ends February 28, 2027 (Pacific time)"); **+10%** regional/FedRAMP uplift for models released on or after 2026-03-05 (6.3 Astra: 10% total when both apply); Private Inference (alpha) +40%. **12-hour prompt cache writes cost 2.5x input**, 30-minute 1.25x. Usage tiers: Build, Launch, Grow. Promo pricing for GPT-6 Astra / 6.2 Astra for Law, GPT-6 Rosalind and the Healthcare configurations runs at least through 2026-12-31; GPT-6.3 Astra for Law promo pricing runs through 2027-03-31.

## Specialist and restricted-access models

> Source: https://developers.openai.com/api/docs/pricing.md, https://developers.openai.com/api/docs/models, https://developers.openai.com/api/docs/changelog, https://developers.openai.com/api/docs/deprecations (fetched 2026-12-25); https://developers.openai.com/api/docs/models/gpt-6.2-cyber (2026-12-25); gpt-6-cyber page 2026-11-13

| Model ID | Access | Released | Price $/MTok in / cached / out | Notes |
|---|---|---|---|---|
| `gpt-6.2-cyber` | Daybreak Red access + approval for GPT-6.2 Cyber | 2026-12-21 | ≤272K $40 / $2 / $200 (cache write $50 at 30 min, $100 at 12 h); >272K $80 / $4 / $300 | 1.05M / 922K / 128K; Responses API only; set `access_programs.cyber` to `daybreak_red`; users of `gpt-6-cyber` should check access before switching |
| `gpt-6-cyber` | Daybreak Red access + approval | 2026-11-05 | ≤272K $20 / $2 / $100 (cache write $25); >272K $40 / $4 / $150 | 1.05M / 922K / 128K; Chat Completions + Responses |
| `gpt-5.6-cyber` | Restricted | 2026-08-07 | **$12.50 / $1.25 / $75** (cache write $15.625 / $31.25) | Page now lists it; red tier needs separate approval |
| `gpt-5.5-cyber-preview` | — | — | $12.50 / $1.25 / $75 | **Deprecated, shutdown 2027-02-01** (notice 2026-11-05) |
| `gpt-5.4-cyber` | — | — | — | **Retired 2026-10-01** |
| `gpt-6-rosalind` | Life Sciences trusted access | 2026-10-30 | $10 / $1 / $50 (>272K $20 / $2 / $75) | Pricing page only; the 2026-11-13 $15/$75 figure is superseded (promo through ≥2026-12-31) |
| `gpt-rosalind-research` | Life Sciences trusted access | GA 2026-09-08 | $5 / $0.50 / $25 | Coexists with `gpt-6-rosalind` |
| `gpt-rosalind-discovery` | Life Sciences trusted access | not found | $5 / $0.50 / $25 | Pricing page only |

The models index shows a single "GPT-Rosalind" entry with no ID. Treat all three Rosalind IDs as **pricing-page-verified only**. Other priced specialist IDs (pricing page only): `chat-latest` $5 / $0.50 / $30 (ChatGPT snapshot, updated 2026-11-24; OpenAI "recommends the GPT-6.2 family for production API use"), `gpt-5.3-codex` $1.75 / $0.175 / $14, `gpt-5-search-api` $1.25 / $0.125 / $10.

## Other families

> Source: https://developers.openai.com/api/docs/models/gpt-live-1.2, https://developers.openai.com/api/docs/changelog, https://developers.openai.com/api/docs/deprecations (fetched 2026-12-25); https://developers.openai.com/api/docs/pricing.md and the gpt-live-1.1 page (2026-12-14); image/transcribe model pages 2026-11-13

- **Realtime / voice:** `gpt-realtime-2.1` and `gpt-realtime-2`: audio $32 / $0.40 cached / $64, text $4 / $0.40 / $24, image $5 / $0.50. `gpt-realtime-2.1-mini`: audio $10 / $0.30 / $20, text $0.60 / $0.06 / $2.40, image $0.80. `gpt-realtime-translate` now **$0.034/min**. **`gpt-realtime-2` is deprecated** (notice 2026-12-01, shutdown 2027-06-01 → `gpt-realtime-2.1`).
- **`gpt-live-1.2`** (changelog 2026-12-18): adds live video input over WebRTC, ten more voices, and session settings for responses delegation and speech eagerness; `v1/live/sessions`; $0.05/min audio, **$0.07/min while sharing video**, $0.02/min standby; backend model and tools billed separately.
- **`gpt-live-1.1`** (changelog 2026-11-19): "full-duplex voice model for multilingual conversations"; better multilingual pronunciation, accent consistency, transcription; $0.05/min active, **$0.02/min standby** (WebRTC, inference paused), billed per second; backend model and tools billed separately; cutoff and session limits not stated. **`gpt-live-1`** (GA 2026-09-10) same prices, concurrent sessions Build 50 / Launch 300 / Grow 500 (2026-11-13), **deprecated: shutdown 2027-06-01 → `gpt-live-1.1`**. Outbound SIP calling for all orgs since 2026-11-02.
- **Transcription:** `gpt-transcribe` $0.0045/min; `gpt-live-transcribe` and `gpt-realtime-whisper` $0.017/min; `gpt-4o-transcribe` / `-diarize` ≈$0.006, `gpt-4o-mini-transcribe` ≈$0.003, `whisper-1` $0.006 (all deprecated, shutdown 2027-02-26 → `gpt-live-transcribe` or `gpt-transcribe`).
- **Audio chat:** `gpt-audio-1.5` / `gpt-audio` audio $32 / $64, text $2.50 / $10; `gpt-audio-mini` audio $10 / $20. Older `gpt-audio` IDs shut down 2027-01-20 → `gpt-audio-1.5`.
- **TTS:** `tts-1` $15 / 1M chars, `tts-1-hd` $30, `gpt-4o-mini-tts` $12 audio out; all deprecated, shutdown 2027-01-06 → `gpt-realtime-2.1-mini`.
- **Image generation:** `gpt-image-2.6-sunburst` ("detailed visual work") and `gpt-image-2.6-flare` (fast iteration), released 2026-11-04; `gpt-image-2.5-sunburst` / `-flare` (2026-09-08) and `gpt-image-2` share one rate: text in $5 / $1.25 cached, image in $8 / $2 cached, **image out $30**; Batch half. Cached input applies only to images generated through the Responses API. 2.6: adjustable complexity, SVG and animated-GIF output; `v1/images/generations` and `v1/images/edits` only. `gpt-image-2` is **deprecated, shutdown 2027-02-10** → 2.6 sunburst/flare. `gpt-image-1.5`, `gpt-image-1-mini`, `chatgpt-image-latest` shut down 2026-12-01 (past); `gpt-image-1` shut down 2026-10-23.
- **Video:** the deprecations page lists the **Videos API, `sora-2` and `sora-2-pro` shut down 2026-09-24 with no one-to-one replacement**; the pricing page has no video-generation pricing. The 2026-08-05 Sora prices are dropped. `video_read` (video understanding in Responses, `gpt-6.3-astra`) bills frames/audio at model input rates.
- **Embeddings / moderation:** `text-embedding-3-small` $0.02/MTok; `text-embedding-3-large` $0.13; `text-embedding-ada-002` $0.10. `omni-moderation-latest` free; `omni-moderation-csam-latest` (approved orgs, 2026-11-16) free.
- **Built-in tools (pricing page):** web search $10 / 1k calls plus content tokens; file search $2.50 / 1k calls; containers from $0.03 per 20-min session (1 GB).
- **Fine-tuning:** the self-serve fine-tuning API **shut down 2026-12-15**: no new jobs and no job history; existing fine-tuned models serve inference until their base models shut down.

## Open-weight: gpt-oss (no new release)

> Source: https://developers.openai.com/api/docs/models/gpt-oss-120b (fetched 2026-11-13; models index 2026-12-14 not re-checked for gpt-oss)

- No gpt-oss model newer than `gpt-oss-120b` / `gpt-oss-20b` was found; both are listed under "Open-weight models" and are not deprecated.
- `gpt-oss-120b`: Apache 2.0; 117B total / 5.1B active parameters; 131,072 context and output; cutoff Jun 1, 2024; text only; effort low/medium/high; Responses and Batch only on the OpenAI API; Hugging Face `openai/gpt-oss-120b`; Bedrock `openai.gpt-oss-120b`; Azure preview. `gpt-oss-20b`'s page was not fetched.

## Codex-named models

> Source: https://developers.openai.com/api/docs/deprecations and https://developers.openai.com/api/docs/pricing.md (fetched 2026-12-14)

- `gpt-5-codex`, `gpt-5.1-codex`, `gpt-5.1-codex-max`, `gpt-5.2-codex`, `gpt-5.1-codex-mini` **shut down 2026-07-23** (past; replacements `gpt-5.6-sol` / `gpt-5.6-terra`). The old 2026-08-05 `gpt-5-codex` spec block is dropped. `codex-mini-latest` shut down 2026-02-12.
- `gpt-5.3-codex` is **deprecated, shutdown 2027-04-01 → `gpt-6.2-sol`** (was `gpt-6-sol`); still priced at $1.75 / $0.175 / $14.
- **UNVERIFIED:** no `gpt-5.6-codex`, `gpt-6-codex` or similar ID appears in any fetched doc; treat such claims as unverified.

## Official model-selection framework

> Source: https://developers.openai.com/api/docs/guides/model-selection (framework text fetched 2026-08-05; page re-fetched 2026-12-14)

The 2026-12-14 page no longer contains the two-phase framework or the 85.8% example (it is now a short recommendation page using display names, no IDs, no dates). The 2026-08-05 content below is retained as context and is no longer on the live page.

Two-phase optimization:

1. **Optimize for accuracy first**: iterate on prompting and architecture until the accuracy target is met.
2. **Optimize for cost and latency second**: then maintain that accuracy with the cheapest, fastest model possible.

**Set the accuracy target from financial impact**, not an arbitrary round number. Worked example (fake-news classifier): each correctly classified article saves ~$50 in review costs; each misclassification costs ~$300 in remediation. That asymmetry computes to a break-even minimum accuracy of **85.8%**.

**Cost/latency tactics once the target is hit:** reduce API requests per task; minimize input volume and constrain output length; move to a smaller model that still clears the bar.

**Worked comparison** (1,000 articles, fake-news classification, 2026-08-05):

| Approach | Accuracy | Cost | Latency |
|---|---|---|---|
| GPT-4o zero-shot | 84.5% (below target) | $1.72 | <1s |
| GPT-4o few-shot (5 examples) | 91.5% (meets target) | $11.92 | <1s |
| GPT-4o-mini fine-tuned | 91.5% (meets target) | $0.21 | <1s |

**Live guide guidance (2026-12-14):** start with **GPT-6.2 Sol** at medium effort for most API workflows; **GPT-6.3 Astra** for complex work (cross-service bug tracing, UI from mockups, research hypotheses via code); **GPT-6.1 Terra** for charts/screenshots and computer use; **GPT-6 Luna** for small repeatable tasks. For tasks needing many test rounds use persistent reasoning (Responses API, up to 24 hours) rather than a fixed effort. Keep the lightest effort that meets the quality bar. Effort levels named: Low, Medium, High, Extra high, Max.

## Sources

- https://developers.openai.com/api/docs/models
- https://developers.openai.com/api/docs/models/all (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-6.3-astra
- https://developers.openai.com/api/docs/models/gpt-6.2-astra
- https://developers.openai.com/api/docs/models/gpt-6.2-sol
- https://developers.openai.com/api/docs/models/gpt-6-astra (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-6.1-sol (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-6-sol (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-6.1-terra (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-6-luna (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-5.6-sol
- https://developers.openai.com/api/docs/models/gpt-6-cyber (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-6.2-cyber
- https://developers.openai.com/api/docs/models/gpt-live-1.2
- https://developers.openai.com/api/docs/models/gpt-image-2.6-sunburst (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-image-2.6-flare (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-live-1 (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-live-1.1
- https://developers.openai.com/api/docs/models/gpt-transcribe (2026-11-13)
- https://developers.openai.com/api/docs/models/gpt-oss-120b (2026-11-13)
- https://developers.openai.com/api/docs/guides/decisions
- https://developers.openai.com/api/docs/guides/model-selection
- https://developers.openai.com/api/docs/pricing.md
- https://developers.openai.com/api/docs/changelog
- https://developers.openai.com/api/docs/deprecations
- https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/models-sold-directly-by-azure (gpt-6-astra date conflict; 6.2 versions)
- https://developers.openai.com/api/docs/guides/amazon-bedrock.md

Fetched: 2026-12-25 for models, changelog, pricing.md, deprecations, models/gpt-6.2-cyber, models/gpt-live-1.2 and guides/amazon-bedrock. 2026-11-13 where marked; 2026-12-14 for the rest.

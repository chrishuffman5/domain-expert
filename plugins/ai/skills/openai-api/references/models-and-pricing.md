# Models and pricing

Read before any cost estimate, model pin, or capacity plan. **Re-verify against the live pricing page** — this was re-fetched 2026-12-14 (original snapshot 2026-08-05) and OpenAI's model naming and lifecycle changed substantially in between.

Prices are USD per 1M tokens unless noted. A `-` means the figure was not shown on the page, **not** that the feature is unavailable.

## Current frontier models (GPT-6 family)

> Source: https://developers.openai.com/api/docs/models
> Source: https://developers.openai.com/api/docs/pricing

| Model ID | Context | Max output | Knowledge cutoff | Reasoning effort levels |
|---|---|---|---|---|
| `gpt-6.3-astra` (released 2026-12-11) | 1.05M | 128K | 2026-05-18 | low, medium, high, xhigh, max |
| `gpt-6.2-sol` (2026-11-17) | 1.05M | 128K | 2026-06-01 | low, medium, high, xhigh, max |
| `gpt-6.1-terra` (2026-10-26) | 1.05M | 128K | 2026-06-01 | none, low, medium, high, xhigh, max |
| `gpt-6-luna` (2026-09-22) | 1.05M | 128K | 2026-05-18 | none, low, medium, high, xhigh, max |

The models page lists full specs only for these four. All latest models take text and image input, produce text, and are served through the Responses API. Specialized IDs listed there (specs not shown): `gpt-6-cyber`, `gpt-5.6-cyber`, `gpt-image-2.6-sunburst`, `gpt-image-2.6-flare`, `gpt-image-2.5-sunburst`, `gpt-image-2.5-flare`, `gpt-live-1.1`, `gpt-realtime-2.1`, `gpt-realtime-2.1-mini`, `gpt-realtime-translate`, `gpt-transcribe`, `gpt-live-transcribe`, `gpt-realtime-whisper`. GPT-Rosalind is trusted-access only. The fetch tool inferred the specialized IDs from page URLs; confirm against the model pages before pinning.

### Standard prices (short context, up to 272K input tokens)

| Model ID | Input | Cached input | Output | Long-context input | Long-context output |
|---|---|---|---|---|---|
| `gpt-6.3-astra` | $8.00 | $0.40 | $40.00 | $16.00 | $60.00 |
| `gpt-6.2-astra` | $8.00 | $0.40 | $40.00 | $16.00 | $60.00 |
| `gpt-6-astra` | $10.00 | $1.00 | $50.00 | $20.00 | $75.00 |
| `gpt-6.2-sol` | $2.00 | $0.10 | $10.00 | $4.00 | $15.00 |
| `gpt-6.1-sol` | $2.00 | $0.10 | $10.00 | $4.00 | $15.00 |
| `gpt-6-sol` | $2.00 | $0.20 | $10.00 | $4.00 | $15.00 |
| `gpt-6.1-terra` | $1.00 | $0.05 | $5.00 | $2.00 | $7.50 |
| `gpt-6-luna` | $0.10 | $0.01 | $0.50 | $0.20 | $0.75 |

Tier selection is still the largest cost lever: `gpt-6.3-astra` input is 80x `gpt-6-luna`. Route by task difficulty first, then cache, then batch.

GPT-6 Astra notes (changelog 2026-09-03): no `none` reasoning effort, no custom `temperature`/`top_p`, no logprobs, and tool calling requires the Responses API (the migration and function-calling guides say the same for GPT-6.1 Sol).

### Processing modes

> Source: https://developers.openai.com/api/docs/pricing

- **Batch:** 50% of Standard for most models (e.g. `gpt-6.3-astra` $4.00 / $0.20 / $20.00; `gpt-6.2-sol` $1.00 / $0.05 / $5.00; `gpt-6.1-terra` $0.50 / $0.025 / $2.50; `gpt-6-luna` $0.05 / $0.005 / $0.25).
- **Fast** (2x Standard, formerly "Priority processing"): e.g. `gpt-6.3-astra` $16.00 / $0.80 / $80.00; `gpt-6.2-sol` $4.00 / $0.20 / $20.00.
- **Ultrafast:** e.g. `gpt-6.2-sol` $6.00 / $0.30 / $30.00; `gpt-6.2-astra` $24.00 / $1.20 / $120.00 (promotional; ends 2027-02-28 Pacific, then 6x Standard for GPT-6.2 Astra/Sol).
- **Flex:** listed for some models (e.g. `gpt-6-sol` $1.00 / $5.00), but the changelog (2026-11-17) says Flex is not available on new models and is winding down in beta.
- **Background `2h` / `8h` windows** (public beta on GPT-6.3 Astra, GPT-6.2 Astra, GPT-6.2 Sol, GPT-6.1 Terra, GPT-6 Luna): 30% / 40% below Standard. See `responses-api.md`.
- **Prompt cache writes:** 1.25x input for a 30-minute TTL, 2.5x for 12 hours; reads 0.1x input, or 0.05x on GPT-6.3 Astra, GPT-6.2 Astra, GPT-6.2 Sol, GPT-6.1 Sol, GPT-6.1 Terra. See `prompt-caching.md`.
- **Surcharges:** regional processing +10% for models released on or after 2026-03-05; FedRAMP +10%; Private Inference (alpha) +40%.

## Prior generations still priced

> Source: https://developers.openai.com/api/docs/pricing

| Model ID | Input | Cached input | Output |
|---|---|---|---|
| `gpt-5.6-sol` | $5.00 | $0.50 | $30.00 |
| `gpt-5.6-terra` | $2.00 | $0.20 | $12.00 |
| `gpt-5.6-luna` | $0.20 | $0.02 | $1.20 |
| `gpt-5.5` | $5.00 | $0.50 | $30.00 |
| `gpt-5.5-pro` | $30.00 | - | $180.00 |
| `gpt-5.4` | $2.50 | $0.25 | $15.00 |
| `gpt-5.4-pro` | $30.00 | - | $180.00 |
| `gpt-5.4-mini` | $0.75 | $0.075 | $4.50 |
| `gpt-5.4-nano` | $0.20 | $0.02 | $1.25 |
| `gpt-5.3-codex` | $1.75 | $0.175 | $14.00 |
| `gpt-5.2` | $1.75 | $0.175 | $14.00 |
| `gpt-5.2-pro` | $21.00 | - | $168.00 |
| `gpt-5.1` | $1.25 | $0.125 | $10.00 |
| `gpt-4.1` | $2.00 | $0.50 | $8.00 |
| `gpt-4.1-mini` | $0.40 | $0.10 | $1.60 |
| `gpt-4o` | $2.50 | $1.25 | $10.00 |
| `gpt-4o-mini` | $0.15 | $0.075 | $0.60 |

The changelog says `gpt-5.6-sol` was cut to $4 input / $20 output on 2026-08-21 as a promotion through at least 2026-11-21; the pricing page now shows $5 / $30, so treat the cut as ended. `-pro` variants cost 6-12x their base and show no cached-input rate. GPT-4o's cached-input discount is only 2x versus 10x on GPT-5.x.

## Shutdowns that affect model pins

> Source: https://developers.openai.com/api/docs/deprecations

Already shut down (as of 2026-12-14): `gpt-5`, `gpt-5-mini`, `gpt-5-nano`, `gpt-5-pro`, `o3`, `o3-pro` (2026-12-11; replace with `gpt-6.2-sol`, `gpt-6.1-terra`, or `gpt-6-luna`); `gpt-4`, `o1`, `o3-mini`, `o4-mini` and other legacy models (2026-10-23; mostly `gpt-5.6-sol`/`gpt-5.6-terra` suggested); `gpt-5.2-chat-latest`, `gpt-5.3-chat-latest` (2026-08-10); `computer-use-preview`, several `gpt-5.1`/`gpt-5` variants, deep research models (2026-07-23); `dall-e-2`/`dall-e-3` (2026-05-12); Videos API / Sora (2026-09-24, no one-to-one replacement).

Upcoming: self-serve fine-tuning API and dashboard (2026-12-15); `gpt-5.2`, `gpt-5.4`, `gpt-5.4-mini` with EU data residency and `service_tier` `fast`/`priority` (2027-01-11); `tts-1`, `tts-1-hd`, `gpt-4o-mini-tts` (2027-01-06, replace with `gpt-realtime-2.1-mini`); `gpt-4o`, `gpt-4o-mini`, `gpt-4.1`, `gpt-4.1-mini` variants (2027-01-14, replace with `gpt-6-luna`); various realtime/audio models (2027-01-20); `gpt-image-2` variants (2027-02-10, replace with `gpt-image-2.6-sunburst` or `-flare`); `whisper-1` and `gpt-4o` transcription models (2027-02-26, replace with `gpt-live-transcribe` or `gpt-transcribe`); `/v1/audio/translations` (2027-02-26); `gpt-5.3-codex`, `gpt-5.4-nano`, `gpt-5.1` variants (2027-04-01); `gpt-realtime-2`, `gpt-live-1` (2027-06-01). The deprecations page marks its lists "selected" — check it for any other ID.

Also shut down: Assistants API (2026-08-26), Evals API/dashboard/Datasets/graders (2026-11-30), `/v1/prompts` and reusable prompt objects (2026-11-30), Agent Builder (2026-11-30).

## Embeddings and moderation

> Source: https://developers.openai.com/api/docs/pricing

`text-embedding-3-small` $0.02, `text-embedding-3-large` $0.13, `text-embedding-ada-002` $0.10 per 1M tokens (ada-002 is 5x the small model; no pricing reason to stay). `omni-moderation-latest` is free.

## Realtime, GPT-Live, audio

> Source: https://developers.openai.com/api/docs/pricing

| Model ID | Modality | Input | Cached | Output |
|---|---|---|---|---|
| `gpt-realtime-2.1` / `gpt-realtime-2` | Audio | $32.00 | $0.40 | $64.00 |
| `gpt-realtime-2.1` / `gpt-realtime-2` | Text | $4.00 | $0.40 | $24.00 |
| `gpt-realtime-mini` | Audio | $10.00 | $0.30 | $20.00 |
| `gpt-realtime-mini` | Text | $0.60 | $0.06 | $2.40 |

GPT-Live (`gpt-live-1.1`, `gpt-live-1`) bills $0.05/minute active and $0.02/minute standby. The pricing extraction did not show a separate `gpt-realtime-2.1-mini` row (unverified; confirm before quoting). Transcription per minute: `gpt-transcribe` $0.0045, `gpt-live-transcribe` and `gpt-realtime-whisper` $0.017, `gpt-realtime-translate` $0.034; `whisper-1` and `gpt-4o*-transcribe` shut down 2027-02-26. Budget realtime by audio minute, not text-token intuition.

## Image generation

> Source: https://developers.openai.com/api/docs/pricing

`gpt-image-2` / `2.5` / `2.6` (all variants) image tokens: $8.00 input, $2.00 cached, $30.00 output; text tokens $5.00 input, $1.25 cached. Batch image rates are half. Billing is by output tokens driven by resolution and quality. Current models: `gpt-image-2.6-sunburst`, `gpt-image-2.6-flare`, `gpt-image-2.5-sunburst`, `gpt-image-2.5-flare`. Prices for `gpt-image-1.5` / `gpt-image-1-mini` from the 2026-08 snapshot were not re-verified.

## Built-in tool pricing

> Source: https://developers.openai.com/api/docs/pricing

Web search $10.00 per 1k calls plus search content tokens at model rates (`web_search_preview` on other models $25.00 per 1k). Containers (Hosted Shell and Code Interpreter) $0.03 (1 GB) to $1.92 (64 GB) per 20-minute session, billed by the minute with a 5-minute minimum. File search storage $0.10/GB/day (1 GB free), tool calls $2.50 per 1k.

## Fine-tuning

> Source: https://developers.openai.com/api/docs/pricing
> Source: https://developers.openai.com/api/docs/deprecations

The pricing page marks fine-tuning closed to new users, and the deprecations page schedules the self-serve fine-tuning API and dashboard to shut down 2026-12-15 (access restricted before then). Do not recommend starting new fine-tuning jobs on the OpenAI platform; depth on methods belongs to the `fine-tuning` skill.

## Gaps — do not fill from memory

- Context windows, max output, and cutoffs are confirmed only for the four flagship models above.
- Blank cached-input cells mean "not shown", not "unavailable".
- Prices for `gpt-3.5-turbo`, `gpt-4-turbo`, `davinci-002`/`babbage-002`, `gpt-image-1.5`/`gpt-image-1-mini`, and Sora did not appear in the 2026-12-14 extraction and were dropped; re-check the pricing page before quoting.
- Per-model rate limits: see `rate-limits.md`.

## Sources

- https://developers.openai.com/api/docs/models
- https://developers.openai.com/api/docs/pricing
- https://developers.openai.com/api/docs/deprecations
- https://developers.openai.com/api/docs/changelog
- https://developers.openai.com/api/docs/guides/fine-tuning

Fetched: 2026-08-05
Re-verified 2026-12-14: https://developers.openai.com/api/docs/models, https://developers.openai.com/api/docs/pricing, https://developers.openai.com/api/docs/deprecations, https://developers.openai.com/api/docs/changelog

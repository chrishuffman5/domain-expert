# Models and pricing

Read before any cost estimate, model pin, or capacity plan. **Re-verify against the live pricing page** — this reflects the docs as of 2026-12-25 (original snapshot 2026-08-05).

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

The models page lists full specs only for these four. All latest models are served through the Responses API. Specialized IDs listed there (specs not shown): `gpt-6.2-cyber`, `gpt-6-cyber`, `gpt-5.6-cyber`, `gpt-rosalind-research`, `gpt-image-2.6-sunburst`, `gpt-image-2.6-flare`, `gpt-image-2.5-sunburst`, `gpt-image-2.5-flare`, `gpt-live-1.2`, `gpt-realtime-2.1`, `gpt-realtime-2.1-mini`, `gpt-realtime-translate`, `gpt-transcribe`, `gpt-live-transcribe`, `gpt-realtime-whisper`.

Specialized standard prices (short context, input / output): `gpt-6.2-cyber` $40 / $200; `gpt-6-cyber` $20 / $100; `gpt-6-rosalind` $10 / $50; `gpt-6.3-astra-law` and `gpt-6.3-astra-healthcare` $8 / $40; `chat-latest` $5 / $30. Law pricing for GPT-6.3 Astra is promotional through 2027-03-31; other Law and Healthcare configurations and GPT-6 Rosalind are promotional at least through 2026-12-31. Cyber and healthcare models require approval or are restricted configurations.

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

The changelog says `gpt-5.6-sol` was cut to $4 input / $20 output on 2026-08-21 as a promotion through at least 2026-11-21; the pricing page showed $5 / $30 on 2026-12-14, so treat the cut as ended. The rows above were last confirmed 2026-12-14; the 2026-12-25 read of the pricing page returned only GPT-6.x and specialized rows. `-pro` variants cost 6-12x their base and show no cached-input rate. GPT-4o's cached-input discount is only 2x versus 10x on GPT-5.x.

## Shutdowns that affect model pins

> Source: https://developers.openai.com/api/docs/deprecations

Already shut down (as of 2026-12-25):

| Date | Removed | Suggested replacement |
|---|---|---|
| 2026-12-15 | self-serve fine-tuning API and dashboard (existing tuned models still serve until their base model shuts down) | - |
| 2026-12-11 | `gpt-5`, `gpt-5-mini`, `gpt-5-nano`, `gpt-5-pro`, `o3`, `o3-pro` | `gpt-6.2-sol` for most; `gpt-6.1-terra` (5-mini), `gpt-6-luna` (5-nano) |
| 2026-12-01 | `gpt-image-1-mini`, `gpt-image-1.5`, `chatgpt-image-latest` | `gpt-image-2.6-*` |
| 2026-11-30 | Evals API/dashboard/Datasets/graders, `/v1/prompts` and reusable prompt objects, Agent Builder | prompts in code; Agents SDK |
| 2026-10-23 | `gpt-3.5-turbo`, `gpt-4`, `gpt-4-turbo`, `gpt-4.1-nano`, `gpt-4o-2024-05-13`, `o1`, `o1-pro`, `o3-mini`, `o4-mini`, `gpt-image-1` | `gpt-5.6` family or `gpt-image-2.5` models |
| 2026-10-01 | `gpt-5.4-cyber` | newest cyber model available to you |
| 2026-09-28 | `gpt-3.5-turbo-instruct`, `babbage-002`, `davinci-002` | `gpt-5.6-terra` |
| 2026-09-24 | Videos API / Sora | none |
| 2026-08-26 | Assistants API | Responses + Conversations |
| 2026-08-10 | `gpt-5.2-chat-latest`, `gpt-5.3-chat-latest` | `gpt-5.6-sol` |
| 2026-07-23 | `computer-use-preview`, deep research models, several `gpt-5`/`gpt-5.1` variants | - |

Upcoming:

| Date | Removed | Suggested replacement |
|---|---|---|
| 2027-01-06 | `tts-1`, `tts-1-hd`, `gpt-4o-mini-tts` | `gpt-realtime-2.1-mini` |
| 2027-01-11 | `fast`/`priority` tier for `gpt-5.2`, `gpt-5.4`, `gpt-5.4-mini` with EU data residency | Standard processing or GPT-6.2 |
| 2027-01-14 | `gpt-4o`, `gpt-4o-mini`, `gpt-4.1`, `gpt-4.1-mini` | `gpt-6-luna` |
| 2027-01-20 | `gpt-realtime`, `gpt-realtime-mini`, `gpt-audio*` and related | `gpt-realtime-2.1(-mini)`, `gpt-audio-1.5` |
| 2027-02-01 | `gpt-5.5-cyber-preview` | newest cyber model available to you |
| 2027-02-10 | `gpt-image-2` | `gpt-image-2.6-*` |
| 2027-02-26 | `whisper-1`, `gpt-4o*-transcribe`, `/v1/audio/translations` | `gpt-live-transcribe`/`gpt-transcribe`; `/v1/realtime/translations` |
| 2027-04-01 | `gpt-5.3-codex`, `gpt-5.1` variants, `gpt-5.4-nano` | `gpt-6.2-sol`; `gpt-6-luna` (nano) |
| 2027-06-01 | `gpt-realtime-2`, `gpt-live-1` | `gpt-realtime-2.1`, `gpt-live-1.1` |

The deprecations page lists selected entries; check it for any other ID.

## Embeddings and moderation

> Source: https://developers.openai.com/api/docs/pricing

`text-embedding-3-small` $0.02, `text-embedding-3-large` $0.13, `text-embedding-ada-002` $0.10 per 1M tokens (ada-002 is 5x the small model; no pricing reason to stay). `omni-moderation-latest` is free.

## Realtime, GPT-Live, audio

> Source: https://developers.openai.com/api/docs/pricing

| Model ID | Modality | Input | Cached | Output |
|---|---|---|---|---|
| `gpt-realtime-2.1` / `gpt-realtime-2` | Audio | $32.00 | $0.40 | $64.00 |
| `gpt-realtime-2.1` / `gpt-realtime-2` | Text | $4.00 | $0.40 | $24.00 |
| `gpt-realtime-mini` (shuts down 2027-01-20) | Audio | $10.00 | $0.30 | $20.00 |
| `gpt-realtime-mini` | Text | $0.60 | $0.06 | $2.40 |

GPT-Live (`gpt-live-1.2`) bills $0.05/minute audio, $0.07/minute with video and $0.02/minute standby; delegated backend model and tool usage bills separately. The pricing extraction did not show a separate `gpt-realtime-2.1-mini` row (unverified; confirm before quoting). Transcription per minute: `gpt-transcribe` $0.0045, `gpt-live-transcribe` and `gpt-realtime-whisper` $0.017, `gpt-realtime-translate` $0.034; `whisper-1` and `gpt-4o*-transcribe` shut down 2027-02-26. Budget realtime by audio minute, not text-token intuition.

## Image generation

> Source: https://developers.openai.com/api/docs/pricing

`gpt-image-2` / `2.5` / `2.6` (all variants) image tokens: $8.00 input, $2.00 cached, $30.00 output; text tokens $5.00 input, $1.25 cached. Batch image rates are half. Billing is by output tokens driven by resolution and quality. Current models: `gpt-image-2.6-sunburst`, `gpt-image-2.6-flare`, `gpt-image-2.5-sunburst`, `gpt-image-2.5-flare`.

## Built-in tool pricing

> Source: https://developers.openai.com/api/docs/pricing

Web search $10.00 per 1k calls plus search content tokens at model rates (`web_search_preview` on other models $25.00 per 1k). Containers (Hosted Shell and Code Interpreter) $0.03 (1 GB) to $1.92 (64 GB) per 20-minute session, billed by the minute with a 5-minute minimum. File search storage $0.10/GB/day (1 GB free), tool calls $2.50 per 1k.

## Fine-tuning

> Source: https://developers.openai.com/api/docs/pricing
> Source: https://developers.openai.com/api/docs/deprecations

The self-serve fine-tuning API and dashboard shut down 2026-12-15. Do not recommend starting new fine-tuning jobs on the OpenAI platform; depth on methods belongs to the `fine-tuning` skill.

## Gaps — do not fill from memory

- Context windows, max output, and cutoffs are confirmed only for the four flagship models above.
- Blank cached-input cells mean "not shown", not "unavailable".
- Embedding, moderation and realtime-mini prices were last confirmed 2026-12-14.
- Per-model rate limits: see `rate-limits.md`.

## Sources

- https://developers.openai.com/api/docs/models
- https://developers.openai.com/api/docs/pricing
- https://developers.openai.com/api/docs/deprecations
- https://developers.openai.com/api/docs/changelog
- https://developers.openai.com/api/docs/guides/fine-tuning

Fetched: 2026-08-05
Re-verified 2026-12-14: https://developers.openai.com/api/docs/models, https://developers.openai.com/api/docs/pricing, https://developers.openai.com/api/docs/deprecations, https://developers.openai.com/api/docs/changelog
Re-verified 2026-12-25: https://developers.openai.com/api/docs/models, /pricing, /deprecations, /changelog (entries from 2026-11-01)

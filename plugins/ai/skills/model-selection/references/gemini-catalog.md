# Google Gemini — model catalog, limits, and pricing (as of 2026-12-25)

Read when the question names Gemini, Google AI Studio, Vertex AI / Gemini Enterprise Agent Platform, Nano Banana, Veo, Omni, Genie, Lyria, or Antigravity, or asks for a Gemini model ID / price / limit. Re-verify against the source URLs before quoting. Note: `ai.google.dev/gemini-api/docs/*` now 301-redirects to `aistudio.google.com/docs/*`; fetch the latter.

## Gemini Helium and Gemini 4 (current generation)

> Sources: https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/models/gemini-4-carbon (also `-neon`, `-hydrogen`), https://aistudio.google.com/docs/changelog, https://docs.cloud.google.com/vertex-ai/generative-ai/docs/learn/model-versions

| Model ID | Role (Google's description) | GA date | Thinking levels | Status |
|---|---|---|---|---|
| `gemini-4-carbon` | "Strongest reasoning model": complex software engineering, multimodal knowledge work, science, cyber defense | 2026-11-10 | low/medium/high | Current |
| `gemini-4-neon` | Frontier intelligence, fast end-to-end task completion | 2026-11-18 | low/medium/high/xhigh | Current |
| `gemini-helium` | High-volume work, parallel subagents, computer use, coding; Google describes it as the successor to Hydrogen; free and paid tiers; $1.50/$7.50 | December 2026 (Google Cloud GA 2026-12-18, verified enterprise customers, select regions) | minimal/low/medium/high/xhigh (default `high`) | Current |
| `gemini-4-hydrogen` | Fast, efficient everyday coding and agentic work; on the free tier | 2026-11-12 | low/medium/high/xhigh | Current; no deprecation announced |
| `gemini-4-argon` | Complex coding/agentic/math/science (GA 2026-10-13) | 2026-10-13 | not stated | **Deprecated; routes to `gemini-4-carbon` since 2026-12-15** |
| `gemini-4-live` | Live API (WebSocket) only; fast dialogue + optional thinking; 2,000+ voices; 128K ctx / 64K out | 2026-12-02 | optional levels | Current |
| `gemini-4-live-translate` | Live API speech-to-speech translation, 70+ languages; 16K ctx / 32K out | 2026-12-02 | n/a | Current |

**Helium specifics:** stable ID `gemini-helium`; 1,048,576 shared window; 65,536 max output by default, up to 1,048,576 with long decode; text, image, video, audio and document input, text output; implicit caching only; no audio/image generation or Live API; knowledge cutoff not stated. Migrating from 3.8 Flash or earlier: remove `temperature`/`top_p`/`top_k` and explicit caching calls, expect default thinking `high`, video `processing` to default to `auto`, and PDFs to send page images only unless `page_text` is requested. Sources: https://aistudio.google.com/docs/models/gemini-helium, https://aistudio.google.com/docs/whats-new-gemini-helium, https://docs.cloud.google.com/gemini-enterprise-agent-platform/release-notes (fetched 2026-12-25).

Google Cloud also lists `gemini-helium-cyber-permissive` (GA 2026-12-23, Fairwind Program allowlist, `global` and `us` endpoints), `gemini-4-carbon-cyber-permissive`, `gemini-4-neon-cyber-permissive`, `gemini-4-argon-cyber-permissive` (same prices as the base model; no promo) and `gemini-3.8-flash-cyber`.

**There is now a GA frontier tier, but it is not named "Pro".** No Gemini 4 or 3.x GA model carries the "Pro" name; `gemini-3.1-pro-preview` is still Preview (no shutdown date announced). The GA frontier IDs are `gemini-4-carbon` / `gemini-4-neon`. Google's pages do not label them as "Pro" equivalents.

Common Gemini 4 specs (carbon/neon/hydrogen pages): context window **1,048,576 tokens, unified input+output**; max output **65,536 by default, up to 1,048,576 with long decode** (Vertex: completions over 32K tokens bill retrievable tokens even if the request fails on timeout, from 2026-11-13). Inputs text, image, video, audio, documents (PDF, Office, OpenDocument); **output text only**. Supported: code execution, computer use (GA 2026-10-30), function calling, structured outputs, thinking, URL context, Search and Maps grounding, file search, tool retrieval (Preview), agentic video understanding, Batch/Flex/Priority. **Implicit caching only; explicit caching not supported.** No audio/image generation, no Live API (use `gemini-4-live`). **Knowledge cutoff: not stated** on any fetched page (UNVERIFIED). Latest update on the pages: November 2026.

## Gemini 3.x

> Sources: https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/deprecations

**Text, stable:**

- `gemini-3.8-flash` (GA 2026-09-02) — "previous-generation Flash" for engineering, autonomous agents, enterprise workflows. Thinking low/medium/high (`minimal` errors). 1,048,576 in / 65,536 out.
- `gemini-3.6-flash` — previous-generation Flash; Vertex retires it **2027-01-28**; 1,048,576 in / 65,536 out (earlier snapshot said 1,000,000 / 64,000; the model page now says otherwise).
- `gemini-3.5-flash-lite` — fastest, cheapest 3.5 model; 1,048,576 in / 65,536 out; no shutdown announced.
- `gemini-3.1-flash-lite` — **shuts down 2027-05-07**, replacement `gemini-3.5-flash-lite`.

**Text, preview:** `gemini-3.1-pro-preview` (1,048,576 / 65,536; also `gemini-3.1-pro-preview-customtools`; latest update February 2026; no shutdown announced), `gemini-3-flash-preview` (no shutdown; replacement `gemini-3.6-flash`).

**Removed or deprecated since 2026-08-05:** `gemini-3.7-flash` (GA 2026-08-13, deprecated 2026-10-08, routes to `gemini-3.8-flash`; Vertex retirement 2027-01-28) and `gemini-3.5-flash` (deprecated 2026-10-08, routes to `gemini-3.6-flash` on the Gemini API; **Vertex still lists it GA** with retirement May 19, 2027 or later).

**Knowledge cutoffs for 3.x: UNVERIFIED** — not stated on the 3.8-flash, 3.6-flash, 3.5-flash-lite, 3.1-pro-preview or Gemini 4 model pages (re-checked 2026-12-14).

All 3.x text models: no audio/image generation, no Live API; support caching, code execution, file search, function calling, structured outputs, Search/Maps grounding, URL context, Batch/Flex/Priority (3.5 flash-lite page lists no consumption options).

## Gemini 2.5 (retiring)

> Sources: https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/deprecations, https://aistudio.google.com/docs/changelog

- `gemini-2.5-pro` and `gemini-2.5-flash` — **deprecated**: not selectable in AI Studio since 2026-11-02; from **2026-12-01** requests auto-route (`2.5-pro` → `gemini-3.8-flash` at 3.8 Flash rates; `2.5-flash` → `gemini-3.5-flash-lite` at Flash-Lite rates). Dates conflict: **Vertex lists retirement 2026-10-20** for 2.5 Pro/Flash/Flash-Lite; Gemini API lists 2026-12-01. Cutoff January 2025 (earlier snapshot; not re-fetched).
- `gemini-2.5-flash-lite` — **not deprecated**; served until further notice, access limited to past users (2026-09-18). Vertex lists retirement 2026-10-20.
- `gemini-2.5-flash-image` — deprecated, shuts down **2027-03-15** (replacement `gemini-3.1-flash-lite-image`).
- `gemini-2.5-flash-native-audio-preview-12-2025` — shuts down 2027-03-31 (→ `gemini-4-live`). `gemini-2.5-flash-preview-tts` / `gemini-2.5-pro-preview-tts`: shutdown date **2026-12-18** (passed).
- Already shut down: `gemini-2.0-flash`, `gemini-2.0-flash-lite` (2026-06-01), `gemini-2.5-computer-use-preview-10-2025` (2026-07-28), `gemini-3-pro-preview` (2026-03-09), `gemini-3.1-flash-lite-preview` (2026-05-25).

## Other modalities

> Sources: https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/deprecations, https://aistudio.google.com/docs/changelog

| Group | Current IDs | Notes |
|---|---|---|
| Image | `gemini-nano-banana-3` (GA 2026-12-08, paid only, alpha transparency, layer decomposition, segmentation, 1K-8K); `gemini-nano-banana-2.1` (GA 2026-10-06); `gemini-3.1-flash-image` ("Nano Banana 2", **deprecated 2026-10-06, no shutdown date, → `gemini-nano-banana-3`**); `gemini-3.1-flash-lite-image` (Nano Banana 2 Lite); `gemini-3-pro-image` (Nano Banana Pro, 4K) | Imagen 4 shut down 2026-08-17 |
| Video | `gemini-omni-1.2-flash` (GA 2026-11-05; up to 15 s, native audio); `genie-4` (GA 2026-11-19; real-time interactive world streaming, 24 fps) | `gemini-omni-1.1-flash` deprecated, routed to 1.2 from 2026-12-10. **Veo is deprecated on the Gemini API**: `veo-3.1-*-preview` shut down 2026-10-22, Veo 3.0/2.0 2026-06-30, all → `gemini-omni-1.2-flash`. Vertex still prices Veo 3.1/3/2. |
| TTS | `gemini-3.8-flash-tts` (130 languages), `gemini-3.8-flash-lite-tts` (101 languages) — GA 2026-09-22 | `gemini-3.1-flash-tts-preview` shutdown date 2026-12-18 (passed) |
| Live/audio | `gemini-4-live`, `gemini-4-live-translate`; `gemini-3.8-live`, `gemini-3.8-live-extended-thinking` (GA 2026-09-15; no shutdown, → `gemini-4-live`); `gemini-3.1-flash-live-preview`, `gemini-3.5-live-translate-preview` (legacy previews) | |
| Speech-to-text | `gemini-transcribe-1` (2026-12-10, files up to 8 h, diarization), `gemini-transcribe-live-1`; previous gen `gemini-3.5-transcribe` (+ `-live`) | |
| Embeddings | `gemini-embedding-2` (Vertex release 2026-04-22; GA name; `-preview` deprecated 2026-11-06), `gemini-embedding-001` (retires 2028-05-14) | |
| Music | `lyria-3.5` (GA 2026-09-03), `lyria-3-clip-preview`, `lyria-3-pro-preview`; `lyria-realtime-exp` shutdown date **2026-12-15** (passed), no replacement | |
| Other | `gemini-decision-1` (Decisions API, zero output tokens), `gemini-decision-2` (Decisions API preview on Google Cloud, 2026-12-15), `gemini-robotics-er-2-preview`, `deep-research-preview-04-2026`, `deep-research-max-preview-04-2026`, `antigravity-preview-09-2026` | |

## Version and lifecycle naming

> Source: https://aistudio.google.com/docs/models; precedent from https://aistudio.google.com/docs/deprecations

- **Stable** — pinned snapshot; "previous-generation" Flash models stay available for production use.
- **Preview** — can be deprecated at short notice (earlier snapshot: **at least 2 weeks**; not re-stated this fetch). Precedents: `gemini-3-pro-preview` shut down 2026-03-09; `gemini-2.5-*-preview-tts` and `gemini-3.1-flash-tts-preview` 2026-12-18.
- **Deprecated with auto-routing** (new in this window): a deprecated ID stops being selectable in AI Studio, then requests are rerouted to a named replacement **at the replacement's rates**. Pin check: your model may silently become another one.
- **`-latest` aliases:** the models, latest-model and Vertex model-versions pages **list no `-latest` aliases**; the latest-model page lists fixed IDs only (`gemini-4-carbon`/`-neon` flagship, `gemini-4-hydrogen` default, `gemini-3.5-flash-lite` high-volume, `gemini-nano-banana-3` image, `gemini-omni-1.2-flash` video, `gemini-3.8-flash-tts` TTS). A separate 2026-12-14 read of the models page for the `google-adk` skill did find `gemini-flash-latest` described as a hot-swapped alias with 2-week email notice, so treat the alias as existing but its target as **UNVERIFIED**. Never pin production to it.
- Vertex model-versions page lists retirement as "date or later" (e.g. `gemini-3.8-flash`: Sep 2, 2027 or later; `gemini-4-carbon`: not announced).

## Google's own tier heuristic

> Source: https://github.com/google-gemini/cookbook/blob/main/README.md (2026-12-25); older wording from https://ai.google.dev/gemini-api/docs/latest-model (2026-08-05, not re-fetched)

Google's official cookbook now says to start with `gemini-helium` (its default across quickstarts), step up to `gemini-4-neon` for frontier work and `gemini-4-carbon` for maximum reasoning depth; `gemini-3.5-flash-lite` remains the low-cost high-volume pick. The Pro/Flash/Flash-Lite "80-90% of production workloads at ~1/10 Pro cost" wording was **not re-verified** (Gemini 4 uses codenames, not Pro/Flash).

## Gemini API pricing (AI Studio), per 1M tokens, USD

> Source: https://aistudio.google.com/docs/pricing (text-model rows fetched 2026-12-25; other modality rows fetched 2026-12-14)

Tiers: Free (Helium, Hydrogen and Flash models yes; Carbon and Neon not), Paid, Enterprise. Batch and Flex are 0.5x; Priority is 1.8x. Gemini 4 pages show **no >200k step-up** (flat).

| Model | Standard in/out | Cache read | Batch=Flex in/out | Priority in/out |
|---|---|---|---|---|
| `gemini-4-carbon` | $4.00 / $20.00 | $0.20 | $2.00 / $10.00 | $7.20 / $36.00 |
| `gemini-4-neon` | $3.00 / $15.00 | $0.15 | $1.50 / $7.50 | $5.40 / $27.00 |
| `gemini-helium` | $1.50 / $7.50 | $0.075 | $0.75 / $3.75 | $2.70 / $13.50 |
| `gemini-4-hydrogen` | $1.50 / $7.50 | $0.075 | $0.75 / $3.75 | $2.70 / $13.50 |
| `gemini-3.8-flash`, `gemini-3.6-flash` | **$0.75 / $3.75 through 2026-12-31, $1.50 / $7.50 from 2027-01-01** | $0.075 → $0.15 | $0.375 / $1.875 → $0.75 / $3.75 | $1.35 / $6.75 → $2.70 / $13.50 |
| `gemini-3.5-flash-lite` | $0.30 / $2.50 | $0.03 | Batch $0.15 / $1.25 | $0.54 / $4.50 |
| `gemini-3.1-flash-lite` | $0.25 (audio $0.50) / $1.50 | $0.025 | $0.125 / $0.75 | $0.45 / $2.70 |
| `gemini-3.1-pro-preview` (≤200k / >200k) | $2.00 / $4.00 in; $12.00 / $18.00 out | $0.20 / $0.40 | $1.00 / $2.00 in; $6.00 / $9.00 out | $3.60 / $7.20 in; $21.60 / $32.40 out |
| `gemini-3-flash-preview` | $0.50 (audio $1.00) / $3.00 | $0.05 | $0.25 / $1.50 | $0.90 / $5.40 |
| `gemini-2.5-flash-lite` | $0.10 (audio $0.30) / $0.40 | $0.01 | $0.05 / $0.20 | $0.18 / $0.72 |

Cache storage per 1M tokens/hour: $0.50 through 2026-12-31 then $1.00 on 3.8/3.6 Flash; $1.00 on 3.5 Flash-Lite, 3.1 Flash-Lite and 3-flash-preview; $4.50 on 3.1 Pro Preview. Cache writes: Gemini 4 cache writes will cost **1.25x base input from 2027-01-12** with a minimum 5-minute TTL (changelog 2026-12-11); durable implicit caching (SSD) persists evicted prefixes up to 12 h at no storage fee (2026-12-04). Gemini 4 Carbon/Argon introductory $2/$10 **ended 2026-11-30**. `gemini-3.5-flash` and `gemini-3.7-flash` are not on the AI Studio price page (deprecated). Gemini 2.5 Pro/Flash rows not captured this pass (deprecated).

**Grounding:** Search 5,000 free requests/month shared across Gemini 3+ (cap 1,500/day), then **$14 per 1,000**; Maps 5,000 free/month then $14 per 1,000. Gemini 2.5: Search $35 per 1,000 grounded prompts after 1,500 RPD free; Maps $25 per 1,000. Code execution at token rates; URL context as input tokens; file search: embeddings at embedding rates, retrieved tokens as input; tool retrieval no extra charge; Deep Research and managed agents at standard list rates.

### Image, video, audio, embeddings, other

- Image output: `gemini-nano-banana-3` $30.00/1M image tokens ($0.0336 1K, $0.0504 2K, $0.113 4K, $0.3402 8K; in $1.50, text out $7.50; batch half); `gemini-nano-banana-2.1` $30.00 ($0.0336/$0.0504/$0.113); `gemini-3.1-flash-image` $60.00 ($0.045 0.5K, $0.067 1K, $0.101 2K, $0.151 4K; in $0.50, text out $3.00); `gemini-3.1-flash-lite-image` $30.00 (~$0.0336 1K; in $0.25); `gemini-3-pro-image` $120.00 ($0.134 1K/2K, $0.24 4K; in $2.00, text out $12.00); `gemini-2.5-flash-image` $0.039/image ($0.0195 batch).
- Video: `gemini-omni-1.2-flash` in $1.50, video out $12.00 (~$0.07/s at 720p), text out $9.00; `genie-4` in $1.50, video out $17.50 (~$0.10/s), text out $9.00, no batch/cache. Veo on Vertex (unit printed as "/ 1 count", not stated as per-second): Veo 3.1 with audio $0.40 at 720p/1080p, $0.60 at 4k; Fast $0.10-$0.30; Lite $0.05-$0.08.
- Live: `gemini-4-live` / `gemini-3.8-live` in $0.75 text, $3.00 audio ($0.005/min), $1.00 image/video; out $4.50 text, $12.00 audio ($0.018/min). `gemini-4-live-translate` in $3.50 audio, out $21.00 audio.
- TTS (through 2026-12-31 → from 2027-01-01): `gemini-3.8-flash-tts` in $0.50 → $1.00, audio out $9.00 → $18.00; `gemini-3.8-flash-lite-tts` in $0.50 → $1.00, out $6.00 → $12.00. `gemini-3.1-flash-tts-preview` in $1.00, out $20.00.
- Transcription: `gemini-transcribe-1` $1.25 audio in / $7.50 text out; `gemini-transcribe-live-1` $2.50 / $15.00; `gemini-3.5-transcribe` $2.00 / $12.00.
- Embeddings: `gemini-embedding-2` text $0.20, image $0.45, audio $6.50, video $12.00 (batch half); `gemini-embedding-001` $0.15 text ($0.075 batch). `gemini-decision-1` $0.10 input, zero output tokens.
- Lyria per request: `lyria-3.5` $0.08/song, `lyria-3-clip-preview` $0.04, `lyria-3-pro-preview` $0.08. `gemini-robotics-er-2-preview` $1.00/$5.00 through 2026-12-31, then $2.00/$10.00.

Prices checked 2026-12-26: https://aistudio.google.com/docs/pricing

## Vertex AI (Gemini Enterprise Agent Platform) pricing

> Source: https://cloud.google.com/vertex-ai/generative-ai/pricing (now serves the Model Garden pricing page; fetched 2026-12-14)

Tiers on the page: **Standard, Priority, Batch/Deferred** (Gemini 4) and **Standard, Priority, Flex/Batch** (Gemini 3). Same ID as the Gemini API. Standard per 1M tokens, **global endpoint**; **non-global is +10%** (applies to GA Gemini 3+ from 2026-07-01). Priority = 1.8x; Flex/Batch = 0.5x; Gemini 4 Deferred tier is global-only for Carbon/Argon (not Hydrogen, not non-global; Neon not listed for Deferred).

| Model | Input | Output | Cache read | Notes |
|---|---|---|---|---|
| `gemini-4-carbon` / `-argon` (from 2026-12-01) | $4.00 | $20.00 | $0.20 | Priority $7.20/$36.00; Batch $2.00/$10.00; promo $2.00/$10.00 through 2026-11-30 |
| `gemini-4-neon` | $3.00 | $15.00 | $0.15 | Priority $5.40/$27.00; Batch $1.50/$7.50 |
| `gemini-4-hydrogen` | $1.50 | $7.50 | $0.075 | Priority $2.70/$13.50; Batch $0.75/$3.75 (no Deferred) |
| `gemini-3.8` / `3.7` / `3.6 Flash` | $0.75 → $1.50 (2027-01-01) | $3.75 → $7.50 | $0.075 → $0.15 | Flat >200k; Flex/Batch $0.375/$1.875 → $0.75/$3.75 |
| `gemini-3.8-flash-cyber` | $1.50 | $7.50 | $0.15 | Flat >200k |
| `gemini-3.5-flash` | $1.50 | $9.00 | $0.15 | Batch $0.75/$4.50; Priority $2.70/$16.20 |
| `gemini-3.5-flash-lite` | $0.30 | $2.50 | $0.03 | Batch $0.15/$1.25; Priority $0.54/$4.50 |
| `gemini-3.1-flash-lite` | $0.25 (audio $0.50) | $1.50 | $0.025 | Batch $0.125/$0.75 |
| `gemini-3.1-pro-preview` | $2.00 (>200k $4.00) | $12.00 (>200k $18.00) | $0.20 / $0.40 | Global only; Batch $1.00-$2.00 / $6.00-$9.00; Priority $3.60-$7.20 / $21.60-$32.40 |
| `gemini-3-flash-preview` | $0.50 (audio $1.00) | (not captured) | $0.05 | Priority $0.90/$5.40; Batch $0.25/$1.50 |
| `gemini-2.5-pro` | $1.25 (>200k $2.50) | $10.00 (>200k $15.00) | $0.125 / $0.25 | Priority $2.25/$18.00; Batch $0.625/$5.00 |
| `gemini-2.5-flash` / `-flash-lite` | $0.30 / $0.10 | $2.50 / $0.40 | $0.03 / $0.01 | Flat >200k |

Gemini 4 cache write (Vertex): 1.25x input (Neon $3.75, Hydrogen $1.875), **effective 2027-01-12**. Vertex footnote: if input context exceeds 200K, all tokens (input and output) are charged at long-context rates (applies to tiered models such as 3.1 Pro Preview and 2.5 Pro). Vertex image/Live: `gemini-3.8-live` in $0.75 text/$1.00 image-video/$3.00 audio, out $4.50 text/$12.00 audio/$1.00 avatar video; Nano Banana 3 and 2.1 in $1.50, image out $30.00 (neither supports Flex); 3.1 Flash Image non-global $66.00 out; Gemini Embedding $0.00015 per 1,000 tokens online ($0.00012 batch).

**Grounding (Vertex):** Search and Maps each 5,000 free queries/month aggregated across Gemini 3 and 4 models, then **$14 per 1,000**; grounding with your data **$2.50 per 1,000 prompts**; Gemini 2.5-era: Search $35 per 1,000 prompts after free quota (2.5 Pro 10,000/day, others 1,500/day), Web Grounding for Enterprise $45 per 1,000, Maps $25 per 1,000. Tuned endpoint: 1.5x base in non-global regions, same as base in global. Vertex charges only requests returning a 200 response.

**Promo footnote:** several Vertex prices (3.x Flash, 3.5 Flash-Lite, 4 Carbon through 2026-11-30) are "promotional pricing through 50% credits back on net spend", not list cuts.

**Gap:** no Claude-on-Vertex table appears on this page (it covers Google first-party models only); see `cloud-availability.md`.

## Sources

- https://aistudio.google.com/docs/models (ai.google.dev/gemini-api/docs/models redirects here)
- https://aistudio.google.com/docs/models/gemini-4-carbon, `/gemini-4-neon`, `/gemini-4-hydrogen`, `/gemini-3.8-flash`, `/gemini-3.6-flash`, `/gemini-3.5-flash-lite`, `/gemini-3.1-pro-preview`
- https://aistudio.google.com/docs/latest-model
- https://aistudio.google.com/docs/models/gemini-helium
- https://aistudio.google.com/docs/whats-new-gemini-helium
- https://docs.cloud.google.com/gemini-enterprise-agent-platform/release-notes
- https://github.com/google-gemini/cookbook
- https://aistudio.google.com/docs/pricing
- https://aistudio.google.com/docs/changelog
- https://aistudio.google.com/docs/deprecations
- https://cloud.google.com/vertex-ai/generative-ai/pricing
- https://docs.cloud.google.com/vertex-ai/generative-ai/docs/learn/model-versions

Fetched: 2026-12-25 for aistudio models/gemini-helium, whats-new-gemini-helium, pricing, the Google Cloud release notes and the cookbook README. 2026-12-14 for the other sources. Not re-fetched: gemini-2.5-pro/flash model pages (2026-08-05 data), per-model pages for the Live/TTS/Omni IDs.

# Perplexity Decider v1.3 (27B) (`pplx-decider-v1.3`)

Status: active. Perplexity's changelog lists `pplx-decider-v1.3` as added in November 2026 (exact day not stated). Alias: `pplx-decider-latest` currently selects this version; thresholds tuned on an earlier version must be revalidated when a floating alias moves. The prior version (`pplx-decider-v1.2`) remains available by name. Docs list 27B parameters; the Hugging Face page lists 26B (BF16 safetensors) and a Qwen/Qwen3.8-27B base model. The source mismatch is unexplained; record both.

## What it returns

Typed probability answers over a supplied state (text, JSON or images). Question types on this version: `noul` (probability of yes, 0 to 1), `choice` (probability per option, 1 to 255 options, plus the most likely), `score` (probability per ordered level, 1 to 10 levels, plus expected score) and `locate` (verbatim text spans with character offsets and scores; new in v1.3, not supported on v1.2, v1.1 or v1-27b). Up to 100 questions per request with web grounding, up to 128 when a `locate` question is included. `locate` needs non-empty text, cannot take images, and cannot be used with a URL state under web grounding. Output is structured data, not explanatory prose.

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/resources/changelog (inspected 2026-12-14)

## Price, limits and web grounding

Docs list the 27B model at $0.02 per 1M input tokens, output tokens free, no per-request fee. Context window: 256K tokens (docs: both latest models); input tokens must stay under 256K for the state, its images and each question, otherwise requests are split into groups and the state is billed again per group. Request body 32 MiB; up to 8 images per request. Rate limits: 10 requests per second per organization and 15M tokens per minute. Optional `mode: "web_grounding"` runs a Perplexity Fast Search per question at $0.001 per search (billed even when empty, not when failed; up to 5 results kept per search, 10 unique URLs per request, 3-second shared budget), and a single page URL as `state` is fetched at $0.0005 per successful fetch (up to 40,000 characters). A changelog correction says `max_staleness` is accepted but currently ignored.

Prices checked 2026-12-26: https://docs.perplexity.ai/docs/getting-started/pricing

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/getting-started/pricing ; https://docs.perplexity.ai/docs/resources/changelog (inspected 2026-12-14)

Runs in the Batch API (from 2026-12-16). Checked 2026-12-25.

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/resources/changelog

## Availability and license

Served through the Perplexity Decisions API (`POST https://api.perplexity.ai/v1/decisions`). SOURCE CONFLICT on license: the Perplexity API docs describe a hosted API and publish no license, while the Hugging Face card for `perplexity-ai/pplx-decider-v1.3` states Apache-2.0 (Apache-2.0; 5,480 downloads last month, 90 likes; training sequences to 30,720 tokens, default max_length 32,768; about 49 GiB GPU memory for BF16). The card also says the repository is private/gated and requires a Hugging Face token with access, so do not assume freely downloadable weights without checking access. The catalog license field records both. Do not conflate the API terms with the weights license.

> Source: https://huggingface.co/perplexity-ai/pplx-decider-v1.3 ; https://docs.perplexity.ai/docs/decisions/decisions (inspected 2026-12-14)

## Adoption evidence

Hugging Face card (2026-12-14): 5,480 downloads last month, 90 likes. These are platform download/like counts, not production usage. OpenRouter lists `pplx-decider-v1.3` among Perplexity models but its page gave no token volume, release date or context for this version (fetched 2026-12-14), so no scoped traffic figure is recorded for it.

> Source: https://huggingface.co/perplexity-ai/pplx-decider-v1.3 ; https://openrouter.ai/perplexity (inspected 2026-12-14)

## Selection guidance

Use this version for new decision workloads that need the highest-capacity Perplexity decider, the `locate` span-extraction question type, or the pinned v1.3 behavior. Pin the versioned ID rather than the `-latest` alias when reproducibility matters, and re-tune thresholds when moving versions: the v1.3 card says it requires its own prompt format, so v1.2-style prompt builders should not be reused for self-hosted inference. Probabilities can vary slightly with batch composition (BF16), and in `isolated` mode top answers can shift about 1.5 to 2.2% depending on the other questions in the request. Keep authorization and policy in application code; calibrate on a held-out labeled set before using probabilities as business risk.

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://huggingface.co/perplexity-ai/pplx-decider-v1.3 (inspected 2026-12-14)

## Sources

- https://docs.perplexity.ai/docs/decisions/decisions
- https://docs.perplexity.ai/docs/getting-started/pricing
- https://docs.perplexity.ai/docs/resources/changelog
- https://huggingface.co/perplexity-ai/pplx-decider-v1.3
- https://openrouter.ai/perplexity

Fetched: 2026-12-14
Re-verified 2026-12-25: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/getting-started/pricing ; https://docs.perplexity.ai/docs/resources/changelog

# Perplexity Decider Flash v1.3 (4B) (`pplx-decider-flash-v1.3`)

Status: active. Perplexity's changelog lists `pplx-decider-flash-v1.3` as added in November 2026 (exact day not stated). Alias: `pplx-decider-flash-latest` currently selects this version; thresholds tuned on an earlier version must be revalidated when a floating alias moves. The prior version (`pplx-decider-flash-v1.2`) remains available by name. Docs list 4B parameters; Hugging Face lists 5B (BF16) distilled from the 27B model, fine-tuned from Qwen/Qwen3.5-4B. Flash v1.1 does not exist; the Flash line starts at v1.2.

## What it returns

Typed probability answers over a supplied state (text, JSON or images). Question types on this version: `noul` (probability of yes, 0 to 1), `choice` (probability per option, 1 to 255 options, plus the most likely), `score` (probability per ordered level, 1 to 10 levels, plus expected score) and `locate` (verbatim text spans with character offsets and scores; new in v1.3, not supported on v1.2, v1.1 or v1-27b). Up to 100 questions per request with web grounding, up to 128 when a `locate` question is included. `locate` needs non-empty text, cannot take images, and cannot be used with a URL state under web grounding. Output is structured data, not explanatory prose.

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/resources/changelog (inspected 2026-12-14)

## Price, limits and web grounding

Docs list the 4B Flash model at $0.01 per 1M input tokens, output tokens free, no per-request fee. Context window: 256K tokens (docs: both latest models); input tokens must stay under 256K for the state, its images and each question, otherwise requests are split into groups and the state is billed again per group. Request body 32 MiB; more than 8 images per request accepted (number not stated). Rate limits: 10 requests per second per organization and 4M tokens per minute. Optional `mode: "web_grounding"` runs a Perplexity Fast Search per question at $0.001 per search (billed even when empty, not when failed; up to 5 results kept per search, 10 unique URLs per request, 3-second shared budget), and a single page URL as `state` is fetched at $0.0005 per successful fetch (up to 40,000 characters). A changelog correction says `max_staleness` is accepted but currently ignored.

Prices checked 2026-12-26: https://docs.perplexity.ai/docs/getting-started/pricing

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/getting-started/pricing ; https://docs.perplexity.ai/docs/resources/changelog (inspected 2026-12-14)

Not supported in the Batch API. The predecessor `pplx-decider-flash-v1.2` is deprecated and sunsets 2026-12-28. Checked 2026-12-25.

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/resources/changelog

## Availability and license

Served through the Perplexity Decisions API (`POST https://api.perplexity.ai/v1/decisions`). SOURCE CONFLICT on license: the Perplexity API docs describe a hosted API and publish no license, while the Hugging Face card for `perplexity-ai/pplx-decider-flash-v1.3` states Apache-2.0 (Apache-2.0; about 8.5 GiB GPU memory for BF16; 8,871 downloads last month, 86 likes). The card also says the repository is private/gated and requires a Hugging Face token with access, so do not assume freely downloadable weights without checking access. The catalog license field records both. Do not conflate the API terms with the weights license.

> Source: https://huggingface.co/perplexity-ai/pplx-decider-flash-v1.3 ; https://docs.perplexity.ai/docs/decisions/decisions (inspected 2026-12-14)

## Adoption evidence

Hugging Face card (2026-12-14): 8,871 downloads last month, 86 likes. These are platform download/like counts, not production usage. OpenRouter lists `pplx-decider-flash-v1.3` among Perplexity models but its page gave no token volume, release date or context for this version (fetched 2026-12-14), so no scoped traffic figure is recorded for it.

> Source: https://huggingface.co/perplexity-ai/pplx-decider-flash-v1.3 ; https://openrouter.ai/perplexity (inspected 2026-12-14)

## Selection guidance

Use the Flash variant for latency- and cost-sensitive routing and local or on-device use (the changelog says Decider for Mac runs the flash model locally), where a distilled 4B model is accurate enough on your labeled set. Pin the versioned ID rather than the `-latest` alias when reproducibility matters, and re-tune thresholds when moving versions: the v1.3 card says it requires its own prompt format, so v1.2-style prompt builders should not be reused for self-hosted inference. Probabilities can vary slightly with batch composition (BF16), and in `isolated` mode top answers can shift about 1.5 to 2.2% depending on the other questions in the request. Keep authorization and policy in application code; calibrate on a held-out labeled set before using probabilities as business risk.

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://huggingface.co/perplexity-ai/pplx-decider-flash-v1.3 (inspected 2026-12-14)

## Sources

- https://docs.perplexity.ai/docs/decisions/decisions
- https://docs.perplexity.ai/docs/getting-started/pricing
- https://docs.perplexity.ai/docs/resources/changelog
- https://huggingface.co/perplexity-ai/pplx-decider-flash-v1.3
- https://openrouter.ai/perplexity

Fetched: 2026-12-14
Re-verified 2026-12-25: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/getting-started/pricing ; https://docs.perplexity.ai/docs/resources/changelog

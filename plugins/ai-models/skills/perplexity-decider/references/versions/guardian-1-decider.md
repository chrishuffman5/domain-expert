# Guardian 1 Decider (`guardian-1-decider`)

Status: active. Added to the Decisions API on 2026-12-15 (changelog). Alias `guardian-decider-latest` follows the newest version; pin `guardian-1-decider` for production thresholds.

## What it is for

A decision model for cybersecurity: prompt injection, agent session review, audit logs, endpoint activity and phishing. Question types are `noul`, `choice` (up to 255 options) and `score` (up to 10 levels). `locate` is not supported. State can be a string, object or array, including images.

> Source: https://docs.perplexity.ai/docs/decisions/guardian ; https://docs.perplexity.ai/docs/resources/changelog

## Price and limits

$0.02 per 1M input tokens; output tokens free; no per-request fee. Context window 262,144 tokens for the state plus one question. Up to 8 images per request. Accepts `mode: "web_grounding"` (not in batches). Batch API: up to 50,000 requests per file, 768,000 bytes per line, completion targeted within 24 hours.

Prices checked 2026-12-26: https://docs.perplexity.ai/docs/getting-started/pricing

> Source: https://docs.perplexity.ai/docs/decisions/guardian ; https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/getting-started/pricing

## Availability and license

Perplexity Decisions API and Batch API; the announcement also names OpenRouter (`perplexity/guardian-1-decider`). No open weights or weight license are stated.

> Source: https://www.perplexity.ai/hub/blog/perplexity-guardian-1-decider-for-cybersecurity

## Vendor-reported evaluation

Perplexity reports SecDetect AUPRC 0.9229 against 0.8736 for Decider v1.3. SecDetect is Perplexity's internal benchmark, and the same post shows Guardian trailing v1.3 on some pillars. Choose by testing on your own labeled security data, and do not use one score threshold across models.

> Source: https://www.perplexity.ai/hub/blog/perplexity-guardian-1-decider-for-cybersecurity

## Adoption evidence

No usage or download figure was captured.

## Sources

- https://docs.perplexity.ai/docs/decisions/guardian
- https://docs.perplexity.ai/docs/decisions/decisions
- https://docs.perplexity.ai/docs/getting-started/pricing
- https://docs.perplexity.ai/docs/resources/changelog
- https://www.perplexity.ai/hub/blog/perplexity-guardian-1-decider-for-cybersecurity

Fetched: 2026-12-25

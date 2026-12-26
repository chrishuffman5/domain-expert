---
name: deepseek
description: "DeepSeek model selection across current hosted V4 endpoints (deepseek-flash V4.1-Flash-1214, deepseek-v4-pro V4-Pro-0813) and downloadable R1 weights. Use for task-fit, lifecycle, aliases, peak/off-peak pricing, licensing and identity comparisons. Do NOT use for AI API or SDK mechanics, harnesses, evaluation infrastructure, inference routing, or choosing other model families."
license: MIT
---

# DeepSeek model selection

## Scope and decision boundary

This skill owns DeepSeek model identity, model-level capability, lifecycle, pricing shape, license facts and task selection. It provides selection guidance rather than implementation instructions.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Model routing table

| Model | Choose it for | Key constraint | Reference |
|---|---|---|---|
| `deepseek-flash` - V4.1-Flash-1214 | Low-cost hosted reasoning, image input, tools, long context | Peak/off-peak and cache pricing; input-only vision | [version](references/versions/deepseek-flash.md) |
| `deepseek-v4-pro` - V4-Pro-0813 | Hosted text reasoning and coding when Flash is insufficient | Higher price; no image input | [version](references/versions/deepseek-v4-pro.md) |
| `DeepSeek-R1` | Open-weight reasoning research or self-hosting | 671B total parameters; not in the current API model list | [version](references/versions/deepseek-r1.md) |

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Newest release check (2026-12-25)

The DeepSeek changelog's newest entry is 2026-12-14: DeepSeek-V4.1-Flash-1214, served as `deepseek-flash` at unchanged price, with better long-horizon agent work, parallel tool calls and improved computer use (vendor-reported). The deepseek-ai Hugging Face org's newest model repo is V4.1-Flash-1214 (page copy of 2026-12-21); no V4.2, V5 or R2 was found.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Choosing among the three

First decide whether you need hosted service or downloadable weights. The official current API list contains Flash and Pro. R1 is a separately distributed checkpoint. Do not use the historical R1 launch API mention as proof of a current hosted endpoint. The Hugging Face repos for V4.1-Flash-1214 and V4-Pro-0813 state MIT for repository and weights; the API docs do not discuss weights.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Reasoning and code

Flash and Pro both support thinking and non-thinking modes, tool calls, the Responses API and three thinking efforts (low, high, max; default high). Prefer Pro when text-only difficult reasoning or coding justifies higher price. Prefer Flash for image input or lower rate. FIM completion is documented only in non-thinking mode for both.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Multimodal fit

Only Flash accepts image input among the current hosted DeepSeek IDs. Its vision is input-only and output is text. Do not route a screenshot task to Pro or R1 based on family name alone.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Context and output

Hosted Flash and Pro each list 1,048,576 context and 393,216 (384K) maximum output. These are endpoint ceilings, not a guarantee that every prompt fits or that quality is uniform. Concurrency limits differ: 2,500 for Flash, 500 for Pro.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Pricing interpretation

Prices are USD per million tokens, split into cache-hit input, cache-miss input and output. Flash off-peak/peak: $0.003/$0.006, $0.15/$0.30, $0.60/$1.20. Pro: $0.022/$0.044, $0.66/$1.32, $1.98/$3.96. Peak is 01:00-04:00 and 06:00-10:00 UTC Mon-Fri excluding Chinese public holidays; off-peak is half price. Since 2026-11-18 search/fetch tool calls from model calls are no longer billed separately and count as input tokens. Alibaba Model Studio resells under its own CNY busy/idle schedule (08:00-22:00 Beijing busy).

Prices checked 2026-12-25 (USD): https://api-docs.deepseek.com/quick_start/pricing/; 2026-12-14 (CNY, last read): https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Identity and aliases

Use `deepseek-flash` for V4.1-Flash; it resolves to V4.1-Flash-1214; -1017 is no longer what the hosted ID serves. Legacy `deepseek-v4-flash` and `deepseek-v4-flash-vision-exp` are retired names routed to it and billed at Flash price. Do not count them as distinct identities. Pro is API ID `deepseek-v4-pro`, version V4-Pro-0813. `deepseek-chat` and `deepseek-reasoner` were scheduled for discontinuation on 2026-07-24.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## R1 weights and license

The R1 card identifies MIT terms for the base model (commercial use and derivatives allowed); distilled variants carry Qwen2.5 (Apache 2.0) or Llama base-model licenses. 671B total / 37B activated parameters, 128K context. Check terms for a particular derivative separately.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Deployment tradeoffs

Full R1 weights require substantial infrastructure and are older than the V4 hosted models. The card says the reasoning pattern may be skipped on some queries and that Transformers does not directly support the full model. Choose a managed service if local capacity outweighs weight control.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Adoption evidence

Flash has a dated OpenRouter public-routing token signal (excludes direct and private traffic; not users, spend or quality). Hugging Face signals are engagement/distribution proxies: R1 about 13.7k likes and 2.08M downloads last month, V4-Pro-0813 887 likes, V4.1-Flash-1214 4.93k likes and 195,267 downloads last month (read 2026-12-24).

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Selection workflow

Check image input need, hosted versus local requirement, task difficulty and traffic mix. Compare live cache/time rates; confirm model ID and lifecycle; then test representative coding, reasoning and visual tasks.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Operational caveats

Very high output caps increase cost and latency. Validate structured output with the exact endpoint. A million-token prompt can still lose relevant detail.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Freshness

Facts are dated 2026-12-25 for Flash and Pro (R1 and the model-list page: 2026-12-14). Reopen official model, pricing and changelog pages before quoting current IDs, price schedules, output limits or alias behavior.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Official Vendor Sources
Cite and fetch only these domains for DeepSeek; anything else needs owner vetting.
- Vendor: DeepSeek
- Domains: `api-docs.deepseek.com`, `deepseek.com`, `cdn.deepseek.com`, `huggingface.co/deepseek-ai`, `github.com/deepseek-ai`
- Key pages: https://api-docs.deepseek.com/quick_start/pricing/, https://cdn.deepseek.com/policies/en-US/deepseek-privacy-policy.html, https://huggingface.co/deepseek-ai/DeepSeek-R1

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, DeepSeek has published no PQC or TLS statement for its hosted V4 API [UNVERIFIED]; its privacy policy says data is stored in the PRC. Self-hosted R1 weights from Hugging Face inherit your serving and download stack.

- Always test the hosted API before sending long-lived-sensitive data: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client); if `Negotiated TLS1.3 group` is classical, treat prompts as harvest-now-decrypt-later exposed.
- Always put vLLM/SGLang/TGI serving R1 behind a PQ-capable TLS terminator (OpenSSL 3.5+ proxy, Go 1.24+ proxy, or a cloud load balancer whose documented TLS policy offers hybrid ML-KEM; see the cloud-platforms skills) and keep the inference port off public networks; the model server's own TLS stack decides nothing once a proxy terminates.
- Always verify R1 shards against the pinned Hugging Face commit and SHA-256 digests; DeepSeek publishes no weight signatures [UNVERIFIED], and any future signing would be classical today.

Sources: https://cdn.deepseek.com/policies/en-US/deepseek-privacy-policy.html (fetched 2026-12-05). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

- https://api-docs.deepseek.com/quick_start/pricing/
- https://api-docs.deepseek.com/api/list-models/
- https://api-docs.deepseek.com/updates/
- https://huggingface.co/deepseek-ai
- https://huggingface.co/api/models?author=deepseek-ai&sort=createdAt&direction=-1&limit=15
- https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017
- https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1214
- https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813
- https://huggingface.co/deepseek-ai/DeepSeek-R1
- https://help.aliyun.com/en/model-studio/model-pricing
- https://openrouter.ai/rankings?benchmark=intelligence
- https://api-docs.deepseek.com/news/news250120/
- https://huggingface.co/deepseek-ai/DeepSeek-R1/blob/main/README.md
- https://huggingface.co/deepseek-ai/DeepSeek-R1/blob/main/LICENSE

Fetched: 2026-10-16
Re-verified 2026-12-14: https://api-docs.deepseek.com/quick_start/pricing/, https://api-docs.deepseek.com/api/list-models/, https://api-docs.deepseek.com/updates/, https://huggingface.co/deepseek-ai, https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017, https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813, https://huggingface.co/deepseek-ai/DeepSeek-R1, https://help.aliyun.com/en/model-studio/model-pricing
Re-verified 2026-12-25: https://api-docs.deepseek.com/updates/ (stored copy of 2026-12-24), https://api-docs.deepseek.com/quick_start/pricing/ (stored copy of 2026-12-24), https://huggingface.co/deepseek-ai (stored copy of 2026-12-21), https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1214 (stored copy of 2026-12-24)

## Decision checks before selecting a tier

- For image understanding, choose Flash; Pro and R1 are not image-input choices.
- For text-only code and reasoning, compare Pro against Flash at representative difficulty before accepting Pro's higher tariff.
- For offline infrastructure, assess hardware and MIT terms (R1, or the V4 weights on Hugging Face).
- Map a V4-Flash alias to `deepseek-flash` and retest.
- Estimate cache-hit and cache-miss input separately.
- Calculate peak/off-peak using UTC time and the stated holiday calendar.
- Budget output separately; long answers can dominate cost.
- Keep FIM requests in non-thinking mode.
- Check concurrency against the traffic pattern.
- Keep the exact version string with the API ID in deployment records.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Claims to keep bounded

- Router token volume describes traffic through that router only.
- An open-weight license does not guarantee an inference engine performs well.
- Activated parameters are not a memory requirement.
- A large context ceiling does not imply equal recall.
- An old accepted model string can silently route to a new release; confirm the resolved identity.
- The Hugging Face date shown on the org page (Nov 10) differs from repo creation (2026-10-17); record both, trust the changelog for the upgrade date.
- If a source does not disclose a fact, state it is unknown.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

## Review checklist for a recommendation

- Name the exact current model ID and the date it was checked.
- State if the model accepts images and whether output is text-only.
- Distinguish hosted service from local checkpoint deployment.
- Quote cache, time and token conditions next to each rate.
- Name any historical alias and its current mapping.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

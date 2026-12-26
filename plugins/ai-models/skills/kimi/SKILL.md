---
name: kimi
description: "Kimi model selection across Moonshot’s K3.1 Pro flagship (kimi-k3.1-pro, highspeed variant), K3.2 Flash (not yet generally available), the superseded K3, and the retiring K2.7 Code endpoint. Use for Kimi K3.2, K3.1, K3, K2.7 identity, lifecycle and retirement dates, terms, modality, context, price and task fit. Do NOT use for AI API/SDK mechanics, harnesses, evaluation infrastructure, inference routing, or other families."
license: MIT
---

# Kimi model selection

## Scope and decision boundary

This family skill explains Kimi model-level fit, lifecycle, weight terms and selection. It does not teach API calls or operations.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Model routing table

| Model | Choose it for | Key constraint | Reference |
|---|---|---|---|
| `kimi-k3.1-pro` | Default Kimi flagship: multimodal reasoning, 1M context, agentic coding; `kimi-k3.1-pro-highspeed` for 2-3x speed at 2x price | 2.8T weights; custom K3.1-Pro license; thinking always on | [version](references/versions/kimi-k3-1-pro.md) |
| `kimi-k3.2-flash` | Low-cost tier ($0.30 / $1.20) with 1M context and image/video input | Not yet on the API platform; access via sales | [version](references/versions/kimi-k3-2-flash.md) |
| `kimi-k3` | Existing K3 deployments; previous-generation flagship, still served | Superseded; higher list price than K3.1 Pro | [version](references/versions/kimi-k3.md) |
| `kimi-k2.7-code` | Legacy coding endpoint only for accounts registered before 2026-11-01 | Retirement planned end of December 2026 | [version](references/versions/kimi-k2-7-code.md) |

Prices checked 2026-12-25: https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Default pick and supersession

Always default to `kimi-k3.1-pro` for new work. It is a post-trained successor to K3 with the same 1M context and 2.8T/104B architecture, listed at $2.00 input / $10.00 output / $0.20 cached per MTok versus K3 at $3.00 / $15.00 / $0.30 (column order inferred from the pricing table; verify live). Use `kimi-k3.1-pro-highspeed` ($4.00 / $20.00 / $0.20) only when latency justifies double price. Official pages state no K3.1 Pro release date (its Hugging Face repository was created 2026-11-02). Never assume K3.1 Pro behavior equals K3 without a trace test.

Prices checked 2026-12-14 (last read; the page showed empty tables on 2026-12-26): https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart

## Low-cost tier

Moonshot documents `kimi-k3.2-flash` at $0.30 input / $1.20 output / $0.006 cached per MTok, with 1M context and always-on reasoning. It is not yet available on the Kimi API Platform and needs a sales contact, so do not plan a deployment on it without confirmed access.

Prices checked 2026-12-25: https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Flagship fit

K3 and K3.1 Pro are the broadest models in this selected family: text, image and video understanding, reasoning, knowledge work and long-horizon coding. It has 1M context and both hosted and downloadable forms.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Coding specialist fit

Do not start new work on K2.7 Code. Moonshot marks `kimi-k2.7-code` and its highspeed variant deprecated (restricted): unavailable to users registered after 2026-10-31, with retirement planned by end of December 2026. K2-series context is 262,144 tokens; K2.7 Code is priced at $0.95 input / $4.00 output / $0.19 cached per MTok. Migrate coding agents to `kimi-k3.1-pro` per Moonshot's migration guide and retest. The retirement concerns the hosted API; K2.7 Code weights are on Hugging Face (license tag `other`, text not read).

Prices checked 2026-12-14 (last read; the page showed empty tables on 2026-12-26): https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Lifecycle hygiene

Moonshot’s listing marks K2.5, `moonshot-v1`, K2 preview/thinking names, `kimi-latest` and `kimi-thinking-preview` deprecated, and K2.6 and K2.7 Code as restricted with retirement expected late December 2026. Avoid all of them for new use. The docs moved from platform.moonshot.ai to platform.kimi.ai (301); recheck the live model list because lifecycle has shifted repeatedly.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Modality and context

K3 and K3.1 Pro support image and video input with 1,048,576-token context. The coding specialist is listed for code and programming-agent tasks; do not assume it has K3’s modality or context.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Pricing conditions

K3-series pricing is flat (no context-length tiering) and distinguishes cached input, uncached input and output per million tokens; cache writes are billed by TTL (5m default, 1h) and the batch API bills `kimi-k3.1-pro` and `kimi-k3` at 60% of standard. Check the live page for current prices.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Weight license

K3 and K3.1 Pro use Moonshot-specific licenses. For K3.1-Pro: a separate agreement is needed for Model-as-a-Service businesses above $20M combined revenue in 12 months, and products above 100M MAU or $20M monthly revenue must display the model name; internal use and use via Moonshot products or certified partners are exempt. It is not MIT or unconditionally open source. Review current text before redistribution or commercial hosting.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Local feasibility

K3 and K3.1 Pro each have 2.8T total and 104B active parameters. Activation count does not mean the full checkpoint fits ordinary hardware. Check model and serving requirements before choosing local deployment; hosted access may be more feasible.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Adoption evidence

Hugging Face likes/discussions for K3 are engagement proxies, not downloads or production use. K2.7 has official catalog availability but no comparable measured usage signal in the captured evidence.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Selection workflow

Ask whether the task needs broad multimodal reasoning or mostly code. Determine hosted versus local requirements; review K3 weight terms and hardware; confirm current ID and lifecycle; then evaluate with realistic prompt, image/video, code and tool traces.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Migration cautions

Do not substitute a retired Kimi alias for a current ID. Verify the exact service and any high-speed tier’s behavior after a change. Measure quality and cost against the task rather than assuming model names imply continuity.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Freshness

Snapshot date is 2026-12-25 for the model list, lifecycle and K3.2 Flash; K3-series and K2.7 prices are from 2026-12-14 (the pricing tables did not render on 2026-12-25). Recheck Moonshot model and pricing pages before quoting context, rates, availability or retirement status.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Official Vendor Sources
Cite and fetch only these domains for Kimi; anything else needs owner vetting.
- Vendor: Moonshot AI
- Domains: `platform.moonshot.ai`, `www.moonshot.ai`, `huggingface.co/moonshotai`, `github.com/MoonshotAI`
- Key pages: https://platform.moonshot.ai/docs/models, https://platform.moonshot.ai/docs/pricing/chat, https://huggingface.co/moonshotai/Kimi-K3
- Note: `platform.moonshot.ai/docs` 302-redirects to `platform.kimi.ai` (2026-12-05); that host is pending owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, Moonshot has published no PQC statement for the Kimi platform API [UNVERIFIED]; PQC is decided by that endpoint's TLS and your client runtime.

- Always test before production: `openssl s_client -connect api.moonshot.ai:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client; host from Moonshot's documented base URL `https://api.moonshot.ai/v1`, swap in your region's host).
- Always use OpenAI-compatible SDKs on a PQ-capable runtime (Python with OpenSSL 3.5+, Node 22.20.0+/24.9.0+, Go 1.24+); otherwise the client stays classical even if the server is ready.
- If you self-host published Kimi weights, PQC moves to your proxy in front of the inference server, and integrity rests on pinned SHA-256 digests (signatures are classical today).

Sources: https://nodejs.org/en/blog/release/v22.20.0 and https://nodejs.org/en/blog/release/v24.9.0 (verified 2026-12-05); https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

- https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart
- https://platform.moonshot.ai/docs/models
- https://platform.moonshot.ai/docs/pricing/chat
- https://huggingface.co/moonshotai/Kimi-K3/blob/main/LICENSE
- https://huggingface.co/moonshotai/Kimi-K3
- https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart
- https://huggingface.co/moonshotai/Kimi-K3.1-Pro
- https://huggingface.co/moonshotai/Kimi-K3.1-Pro/blob/main/LICENSE
- https://huggingface.co/moonshotai
- https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

Fetched: 2026-10-16
Re-verified 2026-12-14: https://platform.moonshot.ai/docs/models, https://platform.moonshot.ai/docs/pricing/chat, https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart, https://huggingface.co/moonshotai/Kimi-K3.1-Pro, https://huggingface.co/moonshotai/Kimi-K3.1-Pro/blob/main/LICENSE
Re-verified 2026-12-25: https://platform.moonshot.ai/docs/models, https://platform.moonshot.ai/docs/pricing/chat (read at platform.kimi.ai; price tables were empty), https://huggingface.co/moonshotai (stored copy of 2026-12-25), https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart (read at platform.kimi.ai)
## Decision checks before selecting a tier

- Use K3.1 Pro when broad multimodal reasoning, long context or agentic coding are central; keep K3 only for existing deployments.
- Treat K2.7 Code as retiring; migrate before end of December 2026.
- Do not transfer K3’s context or price to K2.7 Code.
- Check the live Moonshot model list for retired aliases before writing a deployment plan.
- Confirm whether K2.7 Code high-speed is enabled for the user’s plan.
- Review the K3 custom license before model redistribution or third-party serving.
- Assess K3 hardware based on total checkpoint size, not only active parameters.
- Prefer hosted K3 when local hardware and model terms are unresolved.
- Test image and video inputs separately; do not infer identical support in K2.7.
- Check cache conditions for K3 before estimating token cost.
- Use the current pricing page for exact code-specialist rates.
- Keep model availability distinct from observed user adoption.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://huggingface.co/moonshotai/Kimi-K3/blob/main/LICENSE

## Claims to keep bounded

- K3 repository likes and discussions show engagement, not downloads or active users.
- K2.7 model-list presence shows support, not how widely the endpoint is used.
- K3’s weight terms are custom and scale-dependent; do not shorten this to “open source.”
- An activated parameter count does not tell you how much memory the full checkpoint needs.
- A 1M context ceiling does not guarantee reliable retrieval across all positions.
- High-speed serving may alter latency and billing without changing model identity.
- Current API support is subject to the provider’s published lifecycle.
- Benchmark results should not replace coding-agent task tests.
- Do not claim K2.7 context if the cited model-specific page does not state it.
- Explain the source date beside prices and lifecycle statements.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://huggingface.co/moonshotai/Kimi-K3/blob/main/LICENSE

## Review checklist for a recommendation

- Name `kimi-k3.1-pro`, `kimi-k3.2-flash`, `kimi-k3` or `kimi-k2.7-code` exactly.
- Note retired aliases if the user currently relies on one.
- Separate hosted availability from downloadable weights.
- Summarize custom K3 restrictions before commercial deployment.
- Check the chosen context and pricing page separately for each endpoint.
- Confirm target modality and code task coverage.
- Assess local hardware against full model requirements.
- Describe measured adoption only with its platform scope.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-quickstart

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://huggingface.co/moonshotai/Kimi-K3/blob/main/LICENSE


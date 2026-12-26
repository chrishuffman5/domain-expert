---
name: minimax
description: "MiniMax model selection across MiniMax-M4 (flagship), MiniMax-M3.1-Flash (low-cost) and legacy MiniMax-M3 for hosted or downloadable multimodal and agentic workloads. Use for M4, M3.1-Flash, M3 identity, price, lifecycle, weights status, terms and tradeoffs. Do NOT use for AI API/SDK mechanics, harnesses, evaluation infrastructure, inference routing, or other model families."
license: MIT
---

# Minimax model selection

## Scope and decision boundary

This skill covers MiniMax M-series model-level capabilities, lifecycle, terms and deployment fit. It excludes API mechanics, evaluation infrastructure and cross-provider routing.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Model routing table

| Model | Choose it for | Key constraint | Reference |
|---|---|---|---|
| `MiniMax-M4` | Default flagship: hardest agent, coding and reasoning work; `MiniMax-M4-Highspeed` for 2-3x speed | Weights announced but not yet published; thinking cannot be disabled | [version](references/versions/minimax-m4.md) |
| `MiniMax-M3.1-Flash` | Cheap high-volume multimodal coding/agent work | License tag minimax-community; param-count discrepancy on card | [version](references/versions/minimax-m3-1-flash.md) |
| `MiniMax-M3` | Existing M3 deployments only | Legacy; superseded by M4 | [version](references/versions/minimax-m3.md) |

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Current identity and tiers

MiniMax-M4 (released 2026-12-03, 2.74T total / 66B active, 1M context) is the current flagship. The model overview lists M4, M4-Highspeed, M3.1-Flash (released 2026-10-19) as current and M3 (released 2026-06-01) as Legacy. Pay-as-you-go per 1M tokens: M4 $0.80 in / $3.10 out / $0.05 cache read; M4-Highspeed $1.60 / $6.20 / $0.10; M3.1-Flash $0.15 / $0.60 / $0.015; M3 (legacy, 50% off) $0.30 / $1.20 / $0.06 up to 512k input. Always default to M4 for quality and M3.1-Flash for cost. M4 thinking is always on (effort low to max, default max); sending thinking disabled or effort none returns 400. Highspeed is a serving variant, not a separate identity. Keep this identity separate from MiniMax speech, music, image or video products.

Prices checked 2026-12-26: https://platform.minimax.io/docs/guides/pricing-paygo

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Capability fit

M4 and M3.1-Flash take image and video input and use effort-controlled thinking that cannot be disabled on M4. Legacy M3 is documented for text, image and video understanding, agentic reasoning, coding and cowork, with reasoning enabled, adaptive or disabled. Validate tools and multimodal behavior on the exact service route.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Context caveat

The catalog records 1M context. Long-context capacity does not guarantee reliable use of every detail. Test retrieval and conflicting evidence with realistic long documents and code inputs.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Architecture and deployment

M4 is documented at 2.74T total / 66B active parameters; M3 and M3.1-Flash at about 428B total and 23B activated. Active parameter count is not total memory requirement. Full-weight local serving is demanding; evaluate hardware, supported engine, throughput and operations.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## License status

M3 and M3.1-Flash Hugging Face cards carry the `minimax-community` license tag (text not read; review before commercial use). M4 weights are not published as of 2026-12-25 (the GitHub README calls M4 open-weight but says weights will be released soon; no M4 repo is on the MiniMaxAI Hugging Face page), so M4 license is unknown. Weight distribution does not grant unrestricted use. Do not infer model rights from repository code terms. Obtain and read the actual weight license before commercial deployment or redistribution.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Hosted costs

Hosted price varies with token thresholds and priority conditions. Confirm current model and price page before budgeting. Compare self-host costs only after including compute, utilization, redundancy and operations.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Adoption evidence

Hugging Face likes/downloads (M3: 1.33k likes, 395,252 last-month downloads; M3.1-Flash: 593 likes, 135,784) and repository stars are interest signals, not weight downloads, users or production use. No comparable global usage count was confirmed.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Selection workflow

Start with M4, or M3.1-Flash when cost leads; keep M3 only for existing deployments or where disabling reasoning matters. Settle hosted versus local only after reviewing terms, region, privacy, hardware and throughput requirements.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Evaluation dimensions

Test images and video, long documents, code edits, tool calling and structured output. Include edge cases and failures. Provider comparisons are company claims until independently validated on the user’s own tasks.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Lifecycle caution

MiniMax H3 (video) and Music/Image models are separate products and not in this catalog. Do not assume another preview or product is equivalent. Check exact status, plan eligibility and retirement terms before replacing it.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Freshness

Captured facts date to 2026-12-14 (M4, M3.1-Flash, pricing and lifecycle) with older M3 detail from 2026-10-16; on 2026-12-25 the release notes and M4 weight status were rechecked. Recheck model overview, text generation, local deployment and model card before quoting price, limits, engines or rights.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Official Vendor Sources
Cite and fetch only these domains for MiniMax; anything else needs owner vetting.
- Vendor: MiniMax
- Domains: `www.minimax.io`, `platform.minimax.io`, `huggingface.co/MiniMaxAI`, `github.com/MiniMax-AI`
- Key pages: https://platform.minimax.io/docs/guides/models-intro, https://platform.minimax.io/protocol/privacy-policy, https://platform.minimax.io/docs/guides/local-deploy, https://huggingface.co/MiniMaxAI/MiniMax-M3

## Post-Quantum Cryptography (PQC)

As of 2026-12, MiniMax has published no PQC statement for its hosted API [UNVERIFIED]; downloaded MiniMax-M3 weights inherit your serving stack.

- Always check the hosted endpoint: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
- Always put self-hosted M3 behind a PQ-capable TLS terminator (OpenSSL 3.5+ proxy, Go 1.24+ proxy, or a cloud load balancer whose documented TLS policy offers hybrid ML-KEM; see the cloud-platforms skills) and keep the inference port off public networks; the model server's own TLS stack decides nothing once a proxy terminates.
- Always verify M3 weight files against pinned revision digests from the official repository; publisher signing, if any, is classical [UNVERIFIED].

Sources: https://platform.minimax.io/protocol/privacy-policy (fetched 2026-12-05; no text rendered). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

- https://github.com/MiniMax-AI/MiniMax-M3
- https://platform.minimax.io/docs/guides/models-intro
- https://platform.minimax.io/docs/guides/text-generation
- https://platform.minimax.io/docs/guides/local-deploy
- https://huggingface.co/MiniMaxAI/MiniMax-M3
- https://platform.minimax.io/docs/guides/pricing-paygo
- https://platform.minimax.io/docs/release-notes/models
- https://huggingface.co/MiniMaxAI/MiniMax-M3.1-Flash
- https://github.com/MiniMax-AI/MiniMax-M4
- https://huggingface.co/MiniMaxAI

Fetched: 2026-10-16
Re-verified 2026-12-14: https://platform.minimax.io/docs/guides/models-intro, https://platform.minimax.io/docs/guides/text-generation, https://platform.minimax.io/docs/guides/pricing-paygo, https://platform.minimax.io/docs/release-notes/models, https://huggingface.co/MiniMaxAI, https://huggingface.co/MiniMaxAI/MiniMax-M3.1-Flash, https://huggingface.co/MiniMaxAI/MiniMax-M3, https://github.com/MiniMax-AI/MiniMax-M4
Re-verified 2026-12-25: https://github.com/MiniMax-AI/MiniMax-M4, https://platform.minimax.io/docs/release-notes/models, https://huggingface.co/MiniMaxAI (stored copy of 2026-12-21)
## Decision checks before selecting an M-series model

- Default to M4 unless cost favors M3.1-Flash; do not start new work on legacy M3.
- Do not plan self-hosting M4 until weights and a LICENSE are actually published.
- Confirm the task benefits from image or video understanding rather than text-only response.
- Check whether the workload needs adaptive reasoning or a simpler response mode.
- Compare hosted API and local deployment using total operating cost.
- Inspect the actual weight license before recommending commercial self-hosting.
- Use repository deployment guidance to verify a supported inference engine.
- Plan memory for the full checkpoint; do not use activated parameters as the GPU estimate.
- Check regional eligibility, price thresholds and priority conditions for API traffic.
- Test long-context retrieval instead of relying on the 1M headline.
- Validate tool use and structured output on the exact service configuration.
- Do not treat MiniMax repository stars as deployment counts.
- Recheck lifecycle before selecting any additional M-series product.
- Keep provider benchmark claims attributed to MiniMax.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

> Source: https://platform.minimax.io/docs/guides/local-deploy

## Claims to keep bounded

- Open weights does not establish a particular commercial license.
- An official GitHub repo does not equal published model-weight terms.
- Activated parameter counts do not state total memory needs.
- Hosted token pricing and self-hosted operating costs use different denominators.
- A large context does not prove accurate recall over a long corpus.
- Product availability is not quantitative adoption evidence.
- Company-reported speed comparisons need attribution and workload context.
- Multimodal understanding does not guarantee all file types are accepted.
- Unknown license should remain a blocker to making rights assurances.
- Plan access and API access may have different terms.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

> Source: https://platform.minimax.io/docs/guides/local-deploy

## Review checklist for a recommendation

- Identify exact M-series model (`MiniMax-M4`, `MiniMax-M3.1-Flash` or `MiniMax-M3`) and hosting route.
- Confirm image/video need and reasoning mode expectations.
- Check hosted price conditions or local infrastructure costs.
- Keep weight license labeled unknown until verified.
- Check serving engine, memory and concurrency on target hardware.
- Test long-context and agent workflows with real examples.
- Attribute repository counters and benchmark comparisons.
- Recheck current model and deployment docs.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

> Source: https://platform.minimax.io/docs/guides/local-deploy


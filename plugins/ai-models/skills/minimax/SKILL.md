---
name: minimax
description: "MiniMax model selection focused on M3 for hosted or downloadable multimodal and agentic workloads. Use for identity, deployment, terms and tradeoffs. Do NOT use for AI API/SDK mechanics, harnesses, evaluation infrastructure, inference routing, or other model families."
license: MIT
---

# Minimax model selection

## Scope and decision boundary

This skill covers MiniMax-M3’s model-level capabilities, lifecycle, terms and deployment fit. It excludes API mechanics, evaluation infrastructure and cross-provider routing.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Model routing table

| Model | Choose it for | Key constraint | Reference |
|---|---|---|---|
| `MiniMax-M3` | General multimodal reasoning, long context, coding and agent tasks | Model-weight license unknown; full local hosting is large | [version](references/versions/minimax-m3.md) |

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Current identity

MiniMax-M3 is the selected current M-series flagship with hosted API and downloadable weights. Keep this identity separate from MiniMax speech, music, image or video products.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Capability fit

M3 is documented for text, image and video understanding, agentic reasoning, coding and cowork. Reasoning may be enabled, adaptive or disabled. Validate tools and multimodal behavior on the exact service route.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Context caveat

The catalog records 1M context. Long-context capacity does not guarantee reliable use of every detail. Test retrieval and conflicting evidence with realistic long documents and code inputs.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Architecture and deployment

The official repository lists about 428B total and 23B activated parameters. Active parameter count is not total memory requirement. Full-weight local serving is demanding; evaluate hardware, supported engine, throughput and operations.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## License status

Weight license is unknown in inspected sources. Weight distribution does not grant unrestricted use. Do not infer model rights from repository code terms. Obtain and read the actual weight license before commercial deployment or redistribution.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Hosted costs

Hosted price varies with token thresholds and priority conditions. Confirm current model and price page before budgeting. Compare self-host costs only after including compute, utilization, redundancy and operations.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Adoption evidence

Repository stars and forks are interest signals, not weight downloads, users or production use. No comparable global usage count was confirmed.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Selection workflow

Use M3 if its multimodal, long-context and agent behavior matches the workload. Settle hosted versus local only after reviewing terms, region, privacy, hardware and throughput requirements.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Evaluation dimensions

Test images and video, long documents, code edits, tool calling and structured output. Include edge cases and failures. Provider comparisons are company claims until independently validated on the user’s own tasks.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Lifecycle caution

This catalog selects only M3 in MiniMax. Do not assume another preview or product is equivalent. Check exact status, plan eligibility and retirement terms before replacing it.

> Source: https://github.com/MiniMax-AI/MiniMax-M3

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Freshness

Captured facts date to 2026-10-16. Recheck model overview, text generation, local deployment and model card before quoting price, limits, engines or rights.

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

Fetched: 2026-10-16
## Decision checks before selecting M3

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

- Identify exact M3 model and hosting route.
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


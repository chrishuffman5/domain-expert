# MiniMax-M4

Canonical model ID: `MiniMax-M4`

## Identity and status

- Provider: MiniMax.
- Family: `minimax`.
- Role: frontier.
- Status: Current flagship of the M-series, listed as 'Current flagship' on the MiniMax model overview; hosted API. Open weights announced but not yet published as of 2026-12-25 (GitHub README: 'We will release the weights soon'; no M4 repo on the MiniMaxAI Hugging Face page). `MiniMax-M4-Highspeed` is a serving variant, not counted separately.
- Release: 2026-12-03.
- Availability: MiniMax API; MiniMax paid plans; open weights promised, not yet released.

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

## Canonical ID, versions and aliases

- Canonical catalog ID: `MiniMax-M4`.
- Display name: MiniMax-M4.
- Version/checkpoint date: 2026-12-03.
- Alias and region note: Hosted API ID `MiniMax-M4`; speed variant `MiniMax-M4-Highspeed`. No Hugging Face weights identity published yet.
- Region-specific IDs: No additional regional ID stated in fetched sources.

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

> Source: https://platform.minimax.io/docs/guides/pricing-paygo

> Source: https://platform.minimax.io/docs/release-notes/models

> Source: https://github.com/MiniMax-AI/MiniMax-M4

## Capabilities and context

- Capabilities: natively multimodal (text/image/video input per M-series docs); agentic reasoning; coding; effort-controlled thinking (low/medium/high/xhigh/max, default max; cannot be disabled).
- Context/output: 1,000,000 tokens context; max output not stated; 2.74T total / 66B active parameters per MiniMax text-generation guide.
- Strengths: Current M-series flagship with 1M context; Tunable thinking depth with highspeed variant; Competitive list price relative to its size.
- Limitations: Thinking is always on; sending thinking disabled or effort none returns a 400; Weights and license not available yet; Benchmark claims (e.g. leading open-weight models on 27 of 30 evaluations) are MiniMax technical-report claims, not independently verified; 2.74T-parameter scale makes self-hosting extreme once weights ship.

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

> Source: https://platform.minimax.io/docs/guides/pricing-paygo

> Source: https://platform.minimax.io/docs/release-notes/models

> Source: https://github.com/MiniMax-AI/MiniMax-M4

## Pricing and access

- Price: MiniMax pay-as-you-go per 1M tokens: MiniMax-M4 input $0.80, output $3.10, cache read $0.05; MiniMax-M4-Highspeed (about 2-3x output speed, pay-as-you-go only) input $1.60, output $6.20, cache read $0.10.
- Recheck live price, account eligibility, service region, context mode and cache/peak conditions before budgeting.
- Self-host costs are separate from hosted API rates and depend on hardware and workload.

Prices checked 2026-12-26: https://platform.minimax.io/docs/guides/pricing-paygo

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

> Source: https://platform.minimax.io/docs/guides/pricing-paygo

> Source: https://platform.minimax.io/docs/release-notes/models

> Source: https://github.com/MiniMax-AI/MiniMax-M4

## License and use

> Source: https://huggingface.co/MiniMaxAI

- License/terms: Unknown: weights not yet published, no license file found. Do not assume the M3 'minimax-community' license applies.
- Do not infer weight rights from API availability, code repository license, or the words open weights.
- For hosted models, service terms govern access; a weight license applies only where weights are explicitly distributed under it.

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

> Source: https://platform.minimax.io/docs/guides/pricing-paygo

> Source: https://platform.minimax.io/docs/release-notes/models

> Source: https://github.com/MiniMax-AI/MiniMax-M4

## Adoption evidence and caveats

- Evidence: No measured usage found; announcement coverage and the GitHub repo exist but no download or traffic counter was inspected.
- Scope: MiniMax API / launch coverage
- Date: 2026-12-14
- Repository engagement, routed traffic and API availability have different denominators; none establishes total global use or quality.

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

> Source: https://platform.minimax.io/docs/guides/pricing-paygo

> Source: https://platform.minimax.io/docs/release-notes/models

> Source: https://github.com/MiniMax-AI/MiniMax-M4

## Selection guidance

Choose `MiniMax-M4` for new hosted MiniMax work that needs the strongest model; use M3.1-Flash for cost-sensitive volume. Do not plan self-hosting or license-dependent decisions until weights and a LICENSE are actually published.

> Source: https://platform.minimax.io/docs/guides/models-intro

> Source: https://platform.minimax.io/docs/guides/text-generation

> Source: https://platform.minimax.io/docs/guides/pricing-paygo

> Source: https://platform.minimax.io/docs/release-notes/models

> Source: https://github.com/MiniMax-AI/MiniMax-M4

## Sources

- https://platform.minimax.io/docs/guides/models-intro
- https://platform.minimax.io/docs/guides/text-generation
- https://platform.minimax.io/docs/guides/pricing-paygo
- https://platform.minimax.io/docs/release-notes/models
- https://github.com/MiniMax-AI/MiniMax-M4
- https://huggingface.co/MiniMaxAI

Fetched: 2026-12-14
Re-verified 2026-12-25: https://github.com/MiniMax-AI/MiniMax-M4, https://platform.minimax.io/docs/release-notes/models, https://huggingface.co/MiniMaxAI (stored copy of 2026-12-21) (prices not rechecked)

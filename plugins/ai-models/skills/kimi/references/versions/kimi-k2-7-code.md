# Kimi K2.7 Code

Canonical model ID: `kimi-k2.7-code`

## Identity and status

- Provider: Moonshot AI.
- Family: `kimi`.
- Role: code.
- Status: Deprecated (restricted): not available to users registered after 2026-10-31 (users registered before November 1 can continue); Moonshot plans to retire all K2-series models by the end of December 2026 (not yet shown as retired on 2026-12-25). High-speed variant kimi-k2.7-code-highspeed carries the same restriction.
- Release: 2026-06-16.
- Availability: Kimi API; Kimi Code; Hugging Face open weights moonshotai/Kimi-K2.7-Code.

> Source: https://platform.moonshot.ai/docs/models

## Canonical ID, versions and aliases

- Canonical catalog ID: `kimi-k2.7-code`.
- Display name: Kimi K2.7 Code.
- Version/checkpoint date: 2026-06-16.
- Alias and region note: API ID: `kimi-k2.7-code`; high-speed is a serving tier, not another model identity.
- Region-specific IDs: No additional regional ID confirmed in the catalog sources; verify the target region.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Capabilities and context

- Capabilities: coding; programming-agent tasks; higher-speed code generation variant.
- Context/output: 262,144 tokens (pricing page states this for all K2-series models).
- Strengths: Purpose-specific coding model; Official model list separates its use case from general Kimi flagship; A high-speed alias exists for latency-sensitive workflows.
- Limitations: Narrower coding specialization than the K3-series models; Preview/high-speed naming can be confused with a new base-model identity; Hosted endpoint retiring by end of December 2026; not available to newly registered users.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Pricing and access

- Price: Kimi API pricing page per MTok: uncached input $0.95, output $4.00, cached input $0.19 (column order inferred); kimi-k2.7-code-highspeed $1.90 / $8.00 / $0.38. Last read 2026-12-14; the pricing tables were empty on 2026-12-25.
- Recheck live price, account eligibility, service region, context mode and cache/peak conditions before budgeting.
- Self-host costs are separate from hosted API rates and depend on hardware and workload.

Prices checked 2026-12-14 (last read; the page showed empty tables on 2026-12-26): https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## License and use

> Source: https://huggingface.co/moonshotai

- License/terms: Hosted API terms; open weights are published as moonshotai/Kimi-K2.7-Code on Hugging Face (license tag 'other'; text not read).
- Do not infer weight rights from API availability, code repository license, or the words open weights.
- For hosted models, service terms govern access; a weight license applies only where weights are explicitly distributed under it.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Adoption evidence and caveats

- Evidence: Official model catalog confirms current support; no measured usage signal found.
- Scope: Kimi API
- Date: 2026-10-16
- Repository engagement, routed traffic and API availability have different denominators; none establishes total global use or quality.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Selection guidance

Use this entry when the task matches its documented strengths: Purpose-specific coding model; Official model list separates its use case from general Kimi flagship; A high-speed alias exists for latency-sensitive workflows. Compare other entries in the family on modality, price, reasoning, context, terms and hosting. Confirm the exact model string and live lifecycle before use.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Sources

- https://platform.moonshot.ai/docs/models
- https://platform.moonshot.ai/docs/pricing/chat
- https://huggingface.co/moonshotai

Fetched: 2026-10-16
Re-verified 2026-12-14: https://platform.moonshot.ai/docs/models, https://platform.moonshot.ai/docs/pricing/chat
Re-verified 2026-12-25: https://platform.moonshot.ai/docs/models, https://platform.moonshot.ai/docs/pricing/chat (read at platform.kimi.ai; price tables were empty), https://huggingface.co/moonshotai (stored copy of 2026-12-25)

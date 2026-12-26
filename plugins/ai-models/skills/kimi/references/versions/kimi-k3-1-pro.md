# Kimi K3.1 Pro

Prices checked (this file, unless noted) 2026-12-14 (last read; the page showed empty tables on 2026-12-26): https://platform.moonshot.ai/docs/pricing/chat

Canonical model ID: `kimi-k3.1-pro`

## Identity and status

- Provider: Moonshot AI.
- Family: `kimi`.
- Role: frontier.
- Status: Current flagship (first model of the K3.1 series); hosted API and open weights on Hugging Face. A faster serving variant `kimi-k3.1-pro-highspeed` exists and is not counted as a separate identity.
- Release: unknown (vendor pages state no date; Hugging Face repository created 2026-11-02, which is not necessarily the release date).
- Availability: Kimi API (platform.kimi.ai); Kimi app, Kimi Code and developer products; Hugging Face open weights moonshotai/Kimi-K3.1-Pro.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Canonical ID, versions and aliases

- Canonical catalog ID: `kimi-k3.1-pro`.
- Display name: Kimi K3.1 Pro.
- Version/checkpoint date: unknown.
- Alias and region note: API ID `kimi-k3.1-pro` (serving variant `kimi-k3.1-pro-highspeed`, about 2-3x speed, not counted separately); weights identity `moonshotai/Kimi-K3.1-Pro`.
- Region-specific IDs: No regional ID stated in fetched sources; docs use https://api.moonshot.ai/v1 for K3 and platform.kimi.ai as the console.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro/blob/main/LICENSE

## Capabilities and context

- Capabilities: text, image, and video input; long-horizon coding; 3D creation; financial research and modeling; reasoning (always on; reasoning_effort low/high/max).
- Context/output: 1,048,576 tokens; 2.8T total parameters and 104B activated per Hugging Face model card.
- Strengths: Moonshot's most capable flagship per its docs, a post-trained successor to K3; 1M context with native visual understanding; Official docs position it for programming agents (Kimi Code, Codex, Claude Code), knowledge work and deep reasoning; Lower list price than K3.
- Limitations: Thinking cannot be turned off; reasoning_effort only reduces it; Benchmarks are Moonshot self-reported (Terminal-Bench 4.0 65.7 vs Claude Opus 5.5 66.4 per model card/docs); 2.8T-class weights impose extreme self-hosting requirements; Unlocked only after a minimum $1 top-up; web search tool noted as being updated.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro/blob/main/LICENSE

## Pricing and access

- Price: Kimi API pricing page lists per MTok: kimi-k3.1-pro uncached input $2.00, output $10.00, cached input $0.20; kimi-k3.1-pro-highspeed $4.00 / $20.00 / $0.20. Flat pricing with no context-length tiering; cache writes billed by TTL (5m/1h); batch API at 60% of standard price. Column order inferred from table layout; verify on the live page.
- Recheck live price, account eligibility, service region, context mode and cache/peak conditions before budgeting.
- Self-host costs are separate from hosted API rates and depend on hardware and workload.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro/blob/main/LICENSE

## License and use

- License/terms: Kimi K3.1-Pro License (custom): free use/modification/distribution; separate agreement needed for Model-as-a-Service businesses with combined revenue over $20M in 12 months; products with over 100M MAU or over $20M monthly revenue must display 'Kimi K3.1-Pro'; internal use and use via Moonshot official products or certified inference partners exempt. Not an unqualified OSI license.
- Do not infer weight rights from API availability, code repository license, or the words open weights.
- For hosted models, service terms govern access; a weight license applies only where weights are explicitly distributed under it.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro/blob/main/LICENSE

## Adoption evidence and caveats

- Evidence: Official Hugging Face page showed 2.2k likes and 162,313 downloads last month when inspected; distribution/engagement proxy, not production usage.
- Scope: moonshotai/Kimi-K3.1-Pro Hugging Face repository
- Date: 2026-12-14
- Repository engagement, routed traffic and API availability have different denominators; none establishes total global use or quality.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro/blob/main/LICENSE

## Selection guidance

Choose `kimi-k3.1-pro` as the default Kimi model for new work needing multimodal reasoning, 1M context and agentic coding; choose the highspeed variant only when latency matters and double the price is acceptable. Release date is not stated on official pages; treat as unknown. K3 remains served but the docs call it the previous-generation flagship.

> Source: https://platform.moonshot.ai/docs/models

> Source: https://platform.moonshot.ai/docs/pricing/chat

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro

> Source: https://huggingface.co/moonshotai/Kimi-K3.1-Pro/blob/main/LICENSE

## Sources

- https://platform.moonshot.ai/docs/models
- https://platform.moonshot.ai/docs/pricing/chat
- https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart
- https://huggingface.co/moonshotai/Kimi-K3.1-Pro
- https://huggingface.co/moonshotai/Kimi-K3.1-Pro/blob/main/LICENSE

Fetched: 2026-12-14
Re-verified 2026-12-25: https://platform.moonshot.ai/docs/models, https://platform.moonshot.ai/docs/pricing/chat (read at platform.kimi.ai; price tables were empty), https://huggingface.co/moonshotai (stored copy of 2026-12-25)

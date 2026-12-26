# Kimi K3.2 Flash

Canonical model ID: `kimi-k3.2-flash`

## Identity and status

- Provider: Moonshot AI.
- Family: `kimi`.
- Role: efficient.
- Status: Announced in Moonshot docs; not yet available on the Kimi API Platform (access through sales). Not yet listed on the model list page.
- Release: unknown (the pages read state no date).
- Availability: Kimi API Platform on request via sales (general availability not yet).

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Capabilities and context

- Capabilities: native image and video input; reasoning always on (reasoning_effort low/medium/high/xhigh/max, default max); tool calls and dynamic tool loading; strict JSON Schema structured output; partial mode; context caching (5m default or 1h TTL).
- Context/output: 1,048,576 tokens; max_completion_tokens default 131,072, settable up to 1,048,576.
- Strengths: Much lower list price than Kimi K3.1 Pro; 1M context with image and video input.
- Limitations: Not generally available on the API platform; Thinking cannot be turned off; Moonshot warns it overthinks at max and suggests low to high; Sampling parameters are fixed; images must be base64 or ms:// file IDs; Benchmark figures are vendor-reported.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Pricing and access

- Price: Per MTok: uncached input $0.30, output $1.20, cached input $0.006 (quickstart page); flat across the context window.
- Once generally available the docs require a top-up of at least $1; rate limits depend on cumulative top-up tier.

Prices checked 2026-12-25: https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

> Source: https://platform.moonshot.ai/docs/pricing/chat

## License and use

- License/terms: Hosted service terms; no downloadable weights found (none on the moonshotai Hugging Face page checked 2026-12-25).
- Do not infer weight rights from API availability.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Selection guidance

Consider `kimi-k3.2-flash` for cost-sensitive Kimi work only after confirming access with Moonshot. Keep `kimi-k3.1-pro` as the default until then, and compare both on the same tasks.

> Source: https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart

> Source: https://platform.moonshot.ai/docs/pricing/chat

## Sources

- https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart
- https://platform.moonshot.ai/docs/pricing/chat
- https://huggingface.co/moonshotai

Fetched: 2026-12-25

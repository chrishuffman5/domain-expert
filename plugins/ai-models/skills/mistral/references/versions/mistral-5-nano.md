# Mistral 5 Nano (preview) (`mistral-5-nano`)

**Canonical ID:** `mistral-5-nano`  
**Status:** public preview (Mistral's newest release); no GA date stated  
**Release:** 2026-12-17  
**License:** Mistral Ecosystem Open-Weight 5 per the announcement (modified MIT with commercial thresholds)

## Capability and limits

- text and image input, text output
- reasoning
- coding
- agentic use
- Context: 1M tokens; max output 256K (Mistral release note)
- Pricing: Mistral API: $0.105/M input, $0.0125/M cached input, $0.30/M output (USD)
- Availability: Mistral API (mistral-5-nano); Hugging Face (repository ID not confirmed); Mistral Vibe (paid users)

Prices checked 2026-12-26: https://docs.mistral.ai/inference/pricing

Mistral calls both Mistral 5 models previews ("NemoChonk" is the informal name) with more improvements to come. API aliases: `mistral-5-0-flash` / `mistral-5-0-nano`.

> Source: https://mistral.ai/news/mistral-5/ ; https://docs.mistral.ai/resources/release-notes/2026-12-17-mistral-5-nano-and-flash-public-preview ; https://docs.mistral.ai/inference/pricing

## Selection guidance

Test it where price and a 1M context matter and preview status is acceptable; keep a GA model (Small 4 or Large 4) as the production default until evaluation says otherwise.

**Strengths recorded:** 95B total / 7B active MoE; runs on a single NVIDIA Hopper GPU (vendor statement); low API price ($0.105/$0.30 per M tokens).

**Limitations recorded:** preview; behavior may change; Hugging Face repository ID not confirmed; benchmarks are vendor-reported.

## Adoption

unknown (No model-level usage or download figure on the pages fetched; 2026-12-25).

## Sources

- https://mistral.ai/news/mistral-5/
- https://docs.mistral.ai/resources/release-notes/2026-12-17-mistral-5-nano-and-flash-public-preview
- https://docs.mistral.ai/inference/pricing

Fetched: 2026-12-25
Pages were served as stored copies retrieved 2026-12-21 to 2026-12-25.

# Mistral 5 Flash (preview) (`mistralai/NemoChonk-Flash-422B-A24B-Preview`)

**Canonical ID:** `mistralai/NemoChonk-Flash-422B-A24B-Preview`  
**Status:** public preview (Mistral's newest release); no GA date stated  
**Release:** 2026-12-17  
**License:** Mistral 5 Ecosystem Open-Weight License (modified MIT; separate agreement for Model-as-a-Service businesses or organizations above $1B annual revenue)

## Capability and limits

- text and image input, text output
- reasoning
- coding
- agentic use
- Context: 1M tokens; max output 256K (Mistral release note)
- Pricing: Mistral API: $0.21/M input, $0.025/M cached input, $0.60/M output (USD)
- Availability: Mistral API (mistral-5-flash); Hugging Face; Mistral Vibe (paid users)

Prices checked 2026-12-26: https://docs.mistral.ai/inference/pricing

Mistral calls both Mistral 5 models previews ("NemoChonk" is the informal name) with more improvements to come. API aliases: `mistral-5-0-flash` / `mistral-5-0-nano`.

> Source: https://huggingface.co/mistralai/NemoChonk-Flash-422B-A24B-Preview ; https://mistral.ai/news/mistral-5/ ; https://docs.mistral.ai/resources/release-notes/2026-12-17-mistral-5-nano-and-flash-public-preview ; https://docs.mistral.ai/inference/pricing

## Selection guidance

Test it where price and a 1M context matter and preview status is acceptable; keep a GA model (Small 4 or Large 4) as the production default until evaluation says otherwise.

**Strengths recorded:** 422B total / 24B active MoE with 1M context; API output price equal to Small 4 and well below Large 4; developed with NVIDIA (vendor statement).

**Limitations recorded:** preview; behavior may change; card lists 8xH100, 4xH200, 2xB200 or 2xB300 and recommends a Mistral-maintained vLLM fork; benchmarks are vendor-reported.

## Adoption

Hugging Face card showed 6,537 downloads last month and 770 likes (HF-defined window, not unique users; stored copy) (Mistral official Hugging Face model card; 2026-12-21).

## Sources

- https://huggingface.co/mistralai/NemoChonk-Flash-422B-A24B-Preview
- https://mistral.ai/news/mistral-5/
- https://docs.mistral.ai/resources/release-notes/2026-12-17-mistral-5-nano-and-flash-public-preview
- https://docs.mistral.ai/inference/pricing

Fetched: 2026-12-25
Pages were served as stored copies retrieved 2026-12-21 to 2026-12-25.

# Qwen4-35B-A3B

Canonical model ID: `Qwen/Qwen4-35B-A3B`

## Identity and status

- Provider: Alibaba Qwen.
- Family: `qwen`.
- Role: open-weight.
- Status: Current open-weight Qwen4 release (Hugging Face, ModelScope) and hosted in Model Studio as qwen4-35b-a3b. Official FP8 variant Qwen/Qwen4-35B-A3B-FP8 exists. Model Studio describes it as the open-source version of the flagship series.
- Release: 2026-12-04 (Model Studio and QwenLM/Qwen4 README); Hugging Face repository created 2026-12-03; MTP module updated 2026-12-07.
- Availability: Hugging Face; ModelScope; Alibaba Cloud Model Studio (qwen4-35b-a3b); Qwen Cloud; OpenRouter; SGLang, vLLM, TokenSpeed, llama.cpp, Ollama, Unsloth, mlx-vlm, LiteRT-LM.

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

> Source: https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B

> Source: https://github.com/QwenLM/Qwen4

> Source: https://help.aliyun.com/en/model-studio/qwen4-35b-a3b

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

## Canonical ID, versions and aliases

- Canonical catalog ID: `Qwen/Qwen4-35B-A3B`.
- Display name: Qwen4-35B-A3B.
- Version/checkpoint date: 2026-12-04 (Model Studio and QwenLM/Qwen4 README); Hugging Face repository created 2026-12-03; MTP module updated 2026-12-07.
- Callable ID: Not itself a universal API ID; use the repository with a compatible runtime, or hosted ID qwen4-35b-a3b on Model Studio.
- Identity kind: checkpoint_repository_id.

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

> Source: https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B

> Source: https://github.com/QwenLM/Qwen4

> Source: https://help.aliyun.com/en/model-studio/qwen4-35b-a3b

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

## Capabilities and context

- Capabilities: native text, image and video input; text output; reasoning_effort xhigh/high (default)/low/off; function calling and structured output (hosted); hybrid Gated DeltaNet and Qwen Sparse Attention MoE with n-gram embeddings and MTP.
- Context/output: 1,048,576 tokens native on the HF card (1M on Model Studio); recommended output up to 262,144 tokens for reasoning and 131,072 for the final response. 35B total, 3B activated (plus 20B n-gram embedding and 2B MTP; Safetensors lists 57B BF16).
- Strengths: Only 3B activated parameters with 1M native context and image/video input; Very low hosted price; Permissive Apache-2.0 license; Switchable reasoning effort including off.
- Limitations: Full 35B (57B incl. embeddings) weights still need substantial memory; Benchmark figures on the card are image charts or third-party-harness results marked with asterisks; Weights/config use qwen4-specific code files (trust_remote_code-style files in repo); The 2026-12-07 MTP update changed generation speed only, not the main weights.

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

> Source: https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B

> Source: https://github.com/QwenLM/Qwen4

> Source: https://help.aliyun.com/en/model-studio/qwen4-35b-a3b

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

## Pricing and access

- Price: Model Studio hosted price, CNY per 1M tokens (input/output): China (Beijing) and Global scopes (US Virginia, Frankfurt, Tokyo, Hong Kong) 0.4/2.4; Singapore International 0.438/2.625; cache hit 0.02 (0.022 Singapore). Open weights have no provider inference price. Also on OpenRouter and Qwen Cloud per the card.
- Recheck live price, account eligibility, service region, context mode and cache/peak conditions before budgeting.
- Self-host costs are separate from hosted API rates and depend on hardware and workload.

Prices checked 2026-12-14 (last read): https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

> Source: https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B

> Source: https://github.com/QwenLM/Qwen4

> Source: https://help.aliyun.com/en/model-studio/qwen4-35b-a3b

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

## License and use

- License/terms: Apache-2.0, per the Hugging Face model card tag and card header (the QwenLM/Qwen4 README does not state a license; Model Studio calls it open-source without naming one).
- Do not infer weight rights from API availability, code repository license, or the words open weights.
- For hosted models, service terms govern access; a weight license applies only where weights are explicitly distributed under it.

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

> Source: https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B

> Source: https://github.com/QwenLM/Qwen4

> Source: https://help.aliyun.com/en/model-studio/qwen4-35b-a3b

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

## Adoption evidence and caveats

- Evidence: Official Hugging Face card showed 9,393 likes and 290,818 downloads in the last month when inspected (HF API); platform engagement/distribution proxy, not production usage.
- Scope: Qwen/Qwen4-35B-A3B Hugging Face repository
- Date: 2026-12-14
- Repository engagement, routed traffic and API availability have different denominators; none establishes total global use or quality.

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

> Source: https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B

> Source: https://github.com/QwenLM/Qwen4

> Source: https://help.aliyun.com/en/model-studio/qwen4-35b-a3b

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

## Selection guidance

Use this entry when the task matches its documented strengths: Only 3B activated parameters with 1M native context and image/video input; Very low hosted price; Permissive Apache-2.0 license; Switchable reasoning effort including off. Compare other entries in the family on modality, price, reasoning, context, terms and hosting. Confirm the exact model string and live lifecycle before use.

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

> Source: https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B

> Source: https://github.com/QwenLM/Qwen4

> Source: https://help.aliyun.com/en/model-studio/qwen4-35b-a3b

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

## Sources

- https://huggingface.co/Qwen/Qwen4-35B-A3B
- https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B
- https://github.com/QwenLM/Qwen4
- https://help.aliyun.com/en/model-studio/qwen4-35b-a3b
- https://help.aliyun.com/en/model-studio/model-pricing
- https://help.aliyun.com/en/model-studio/newly-released-models

Fetched: 2026-12-14

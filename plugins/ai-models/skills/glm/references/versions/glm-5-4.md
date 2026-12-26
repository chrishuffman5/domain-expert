# GLM-5.4

Canonical model ID: `glm-5.4`

## Identity and status

- Provider: Z.ai.
- Family: `glm`.
- Role: code.
- Status: Current Z.ai flagship with hosted API and open weights (zai-org/GLM-5.4, with FP8 and BF16 repos); available to all GLM Coding Plan users.
- Release: unknown (Z.ai pages read state no date; Alibaba Model Studio newly-released list shows 2026-12-02 for ZHIPU/GLM-5.4 and 2026-12-04 for glm-5.4).
- Availability: Z.ai API; GLM Coding Plan; Alibaba Cloud Model Studio (glm-5.4); Hugging Face open weights zai-org/GLM-5.4.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/glm

## Canonical ID, versions and aliases

- Canonical catalog ID: `glm-5.4`.
- Display name: GLM-5.4.
- Version/checkpoint date: unknown (Z.ai pages read state no date; Alibaba Model Studio newly-released list shows 2026-12-02 for ZHIPU/GLM-5.4 and 2026-12-04 for glm-5.4).
- Callable ID: glm-5.4
- Identity kind: provider_model_id.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/glm

## Capabilities and context

- Capabilities: text, image, video and file input; text output; thinking mode (type enabled only) with reasoning_effort, recommended max; function calling, context caching, structured output, tool streaming; coding including video/game/3D/CAD generation examples.
- Context/output: 1M tokens; max output 128K; input video, image, text, file; Loop Transformer architecture (28 GLM-5 base layers looped twice). Weights: 744B-A40B per the GitHub README (Hugging Face shows 754B); main repo is MXFP8.
- Strengths: Z.ai's newest flagship with 1M context and multimodal input; Open weights with hosted option; Same list price as GLM-5.3; Reasoning efforts up to max; streaming up to 200 tokens/s off-peak per the docs.
- Limitations: The page states a known issue of overly long 'marathon thinking' loops; Thinking cannot be disabled (type accepts only enabled); No numeric benchmark table on the model page; release date not stated; Weight license is custom and was not read; 744B total / 40B active (README) makes self-hosting demanding.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/glm

## Pricing and access

- Price: Z.ai list price USD per 1M tokens: input $1.40, cached input $0.26, output $4.40 (same as GLM-5.3). Alibaba Model Studio glm-5.4 (CNY input/output): Beijing and Global scopes 8/28; Singapore International 10.208/32.084. Coding Plan weekly-quota plans get 1.5x the GLM-5.3 quota.
- Recheck live price, account eligibility, service region, context mode and cache/peak conditions before budgeting.
- Self-host costs are separate from hosted API rates and depend on hardware and workload.

Prices checked 2026-12-26 (USD): https://docs.z.ai/guides/overview/pricing; 2026-12-14 (CNY, last read): https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/glm

## License and use

> Source: https://huggingface.co/zai-org/GLM-5.4

> Source: https://github.com/zai-org/GLM-5

- License/terms: Open weights on Hugging Face with license tag 'other' (license text not read); hosted terms apply to the API.
- Do not infer weight rights from API availability, code repository license, or the words open weights.
- For hosted models, service terms govern access; a weight license applies only where weights are explicitly distributed under it.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/glm

## Adoption evidence and caveats

- Evidence: Hugging Face repo zai-org/GLM-5.4 showed 804 likes and 4,275 downloads last month when inspected, shortly after publication; engagement/distribution proxy, not production usage.
- Scope: zai-org/GLM-5.4 Hugging Face repository
- Date: 2026-12-25
- Repository engagement, routed traffic and API availability have different denominators; none establishes total global use or quality.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/glm

## Selection guidance

Use this entry when the task matches its documented strengths: Z.ai's newest flagship with 1M context and multimodal input; Open weights with hosted option; Same list price as GLM-5.3; Reasoning efforts up to max; streaming up to 200 tokens/s off-peak per the docs. Compare other entries in the family on modality, price, reasoning, context, terms and hosting. Confirm the exact model string and live lifecycle before use.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/glm

## Sources

- https://docs.z.ai/guides/llm/glm-5.4
- https://docs.z.ai/guides/overview/overview
- https://docs.z.ai/guides/overview/pricing
- https://help.aliyun.com/en/model-studio/model-pricing
- https://help.aliyun.com/en/model-studio/glm
- https://huggingface.co/zai-org/GLM-5.4
- https://github.com/zai-org/GLM-5
- https://help.aliyun.com/en/model-studio/newly-released-models

Fetched: 2026-12-14
Re-verified 2026-12-25: https://github.com/zai-org/GLM-5, https://huggingface.co/zai-org/GLM-5.4 (stored copy of 2026-12-25), https://docs.z.ai/release-notes/new-released, https://help.aliyun.com/en/model-studio/newly-released-models (stored copy of 2026-12-24)

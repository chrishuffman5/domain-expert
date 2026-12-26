# Qwen4-Max

Canonical model ID: `qwen4-max`

## Identity and status

- Provider: Alibaba Qwen.
- Family: `qwen`.
- Role: frontier.
- Status: Current Alibaba Cloud Model Studio flagship hosted model ('Prioritize quality' tier). qwen4-max-preview (2026-11-11) was retired 2026-11-25 and its ID now routes to qwen4-max at the standard rate.
- Release: 2026-11-16.
- Availability: Alibaba Cloud Model Studio (China Beijing, Singapore, US Virginia, Frankfurt, Tokyo, Hong Kong); Batch inference in China (Beijing) only; Qwen Cloud.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

> Source: https://qwen.ai/blog?id=qwen4-max

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

## Canonical ID, versions and aliases

- Canonical catalog ID: `qwen4-max`.
- Display name: Qwen4-Max.
- Version/checkpoint date: 2026-11-16.
- Callable ID: qwen4-max
- Identity kind: provider_model_id.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

> Source: https://qwen.ai/blog?id=qwen4-max

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

## Capabilities and context

- Capabilities: text, image and video input; text output; deep thinking on by default with low/high/xhigh effort (default high); function calling, parallel tool calls, built-in web search; structured output (JSON Object and JSON Schema); explicit and implicit context caching; OpenAI Chat Completions, OpenAI Responses, Anthropic Messages and DashScope protocols.
- Context/output: 1,000,000-token context; max input 991,808 (983,616 thinking); max output 131,072 (262,144 in thinking mode); max chain-of-thought 262,144; default thinking budget 131,072.
- Strengths: Alibaba's current flagship; positioned for coding, office tasks and agentic work; Three thinking-effort levels with an explicit budget; Multimodal (image, video) input at 1M context; Rate limits of 5M TPM on Global scopes.
- Limitations: Hosted only; fine-tuning and model deployment are not supported in any region; The newly-released-models page described the 2026-11-16 entry as 'Chinese mainland only', while the model page lists many regions; check the exact region; Provider claims are not independent benchmarks (the qwen.ai blog page fetched returned only a headline); Output is text only.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

> Source: https://qwen.ai/blog?id=qwen4-max

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

## Pricing and access

- Price: Model Studio list price, CNY per 1M tokens (input/output), up to 1M input per request: China (Beijing) 10/30 (batch file 5/15, listed at a limited-time 50% discount); Global scopes (US Virginia, Singapore, Frankfurt, Tokyo, Hong Kong) 10/30; US (Virginia) Virginia scope and Singapore International 10.938/32.813. Beijing free quota 1M tokens for 90 days.
- Recheck live price, account eligibility, service region, context mode and cache/peak conditions before budgeting.
- Self-host costs are separate from hosted API rates and depend on hardware and workload.

Prices checked 2026-12-25 (Beijing; other regions last read 2026-12-14): https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

> Source: https://qwen.ai/blog?id=qwen4-max

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

## License and use

- License/terms: Hosted model; no downloadable weights or weight license stated for Qwen4-Max.
- Do not infer weight rights from API availability, code repository license, or the words open weights.
- For hosted models, service terms govern access; a weight license applies only where weights are explicitly distributed under it.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

> Source: https://qwen.ai/blog?id=qwen4-max

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

## Adoption evidence and caveats

- Evidence: Official API and model catalog list the exact ID; no usage telemetry found. Availability is not a popularity metric.
- Scope: Alibaba Cloud Model Studio
- Date: 2026-12-14
- Repository engagement, routed traffic and API availability have different denominators; none establishes total global use or quality.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

> Source: https://qwen.ai/blog?id=qwen4-max

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

## Selection guidance

Use this entry when the task matches its documented strengths: Alibaba's current flagship; positioned for coding, office tasks and agentic work; Three thinking-effort levels with an explicit budget; Multimodal (image, video) input at 1M context; Rate limits of 5M TPM on Global scopes. Compare other entries in the family on modality, price, reasoning, context, terms and hosting. Confirm the exact model string and live lifecycle before use.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/newly-released-models

> Source: https://qwen.ai/blog?id=qwen4-max

> Source: https://huggingface.co/Qwen/Qwen4-35B-A3B

## Sources

- https://help.aliyun.com/en/model-studio/qwen4-max
- https://help.aliyun.com/en/model-studio/text-generation-model/
- https://help.aliyun.com/en/model-studio/model-pricing
- https://help.aliyun.com/en/model-studio/newly-released-models
- https://qwen.ai/blog?id=qwen4-max
- https://huggingface.co/Qwen/Qwen4-35B-A3B

Fetched: 2026-12-14
Re-verified 2026-12-25: https://help.aliyun.com/en/model-studio/model-pricing, https://help.aliyun.com/en/model-studio/newly-released-models (stored copy of 2026-12-24)

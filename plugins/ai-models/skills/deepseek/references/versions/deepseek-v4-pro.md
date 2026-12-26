# DeepSeek-V4-Pro-0813

Canonical model ID: `deepseek-v4-pro`

## Identity and status

- Provider: DeepSeek.
- Family: `deepseek`.
- Role: reasoning.
- Status: Current hosted API model.
- Release: 2026-08-13 (general availability per the DeepSeek changelog; supersedes the April 2026 preview).
- Availability: DeepSeek API; OpenAI-compatible and Anthropic-compatible API.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Canonical ID, versions and aliases

- Canonical catalog ID: `deepseek-v4-pro`.
- Display name: DeepSeek-V4-Pro-0813.
- Version/checkpoint date: 2026-08-13 (general availability per the DeepSeek changelog; supersedes the April 2026 preview).
- Callable ID: deepseek-v4-pro
- Identity kind: provider_model_id.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Capabilities and context

- Capabilities: text input/output; thinking and non-thinking modes; tool calls; JSON output; FIM completion in non-thinking mode.
- Context/output: 1,048,576 tokens; max output 393,216 (384K); thinking effort low/high/max (default high); concurrency limit 500.
- Strengths: Current higher-capability DeepSeek API option; Million-token context and long output; Thinking mode and coding-oriented FIM completion.
- Limitations: No image input in the current API listing; Costs more than DeepSeek-V4.1-Flash; Peak/off-peak rates differ.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Pricing and access

- Price: USD per 1M tokens: cache-hit input $0.022 off-peak / $0.044 peak; cache-miss input $0.66 / $1.32; output $1.98 / $3.96. Peak is 01:00-04:00 and 06:00-10:00 UTC Mon-Fri excluding Chinese public holidays; off-peak is half price. On Alibaba Model Studio (CNY, input/output): deepseek-v4-pro-0813 Beijing 9/27 busy, 4.5/13.5 idle.
- Recheck live price, account eligibility, service region, context mode and cache/peak conditions before budgeting.
- Self-host costs are separate from hosted API rates and depend on hardware and workload.

Prices checked 2026-12-25 (USD): https://api-docs.deepseek.com/quick_start/pricing/; 2026-12-14 (CNY, last read): https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## License and use

- License/terms: Hosted API terms apply; the Hugging Face repository deepseek-ai/DeepSeek-V4-Pro-0813 states the repository and model weights are MIT-licensed (1.7T parameters per Safetensors metadata).
- Do not infer weight rights from API availability, code repository license, or the words open weights.
- For hosted models, service terms govern access; a weight license applies only where weights are explicitly distributed under it.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Adoption evidence and caveats

- Evidence: Official HF card showed 887 likes and 40,146 downloads last month when inspected; platform engagement/distribution proxy. No comparable hosted usage figure found.
- Scope: deepseek-ai/DeepSeek-V4-Pro-0813 Hugging Face repository
- Date: 2026-12-14
- Repository engagement, routed traffic and API availability have different denominators; none establishes total global use or quality.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Selection guidance

Use this entry when the task matches its documented strengths: Current higher-capability DeepSeek API option; Million-token context and long output; Thinking mode and coding-oriented FIM completion. Compare other entries in the family on modality, price, reasoning, context, terms and hosting. Confirm the exact model string and live lifecycle before use.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Sources

- https://api-docs.deepseek.com/quick_start/pricing/
- https://api-docs.deepseek.com/api/list-models/
- https://api-docs.deepseek.com/updates/
- https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813
- https://help.aliyun.com/en/model-studio/model-pricing

Fetched: 2026-10-16
Re-verified 2026-12-14: https://api-docs.deepseek.com/quick_start/pricing/, https://api-docs.deepseek.com/api/list-models/, https://api-docs.deepseek.com/updates/, https://huggingface.co/deepseek-ai/DeepSeek-V4-Pro-0813, https://help.aliyun.com/en/model-studio/model-pricing
Re-verified 2026-12-25: https://api-docs.deepseek.com/updates/ (stored copy of 2026-12-24), https://api-docs.deepseek.com/quick_start/pricing/ (stored copy of 2026-12-24)

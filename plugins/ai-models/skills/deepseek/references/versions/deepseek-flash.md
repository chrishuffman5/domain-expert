# DeepSeek-V4.1-Flash

Canonical model ID: `deepseek-flash`

## Identity and status

- Provider: DeepSeek.
- Family: `deepseek`.
- Role: reasoning.
- Status: Current hosted API model (resolves to DeepSeek-V4.1-Flash-1017); legacy deepseek-v4-flash and deepseek-v4-flash-vision-exp names route to it. No V4.2/V5 listed as of 2026-12-14.
- Release: 2026-09-10 (DeepSeek-V4.1-Flash); upgraded in place to DeepSeek-V4.1-Flash-1017 on 2026-10-17 at unchanged price and API name.
- Availability: DeepSeek API; OpenAI-compatible and Anthropic-compatible API.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://openrouter.ai/rankings?benchmark=intelligence

## Canonical ID, versions and aliases

- Canonical catalog ID: `deepseek-flash`.
- Display name: DeepSeek-V4.1-Flash.
- Version/checkpoint date: 2026-09-10 (DeepSeek-V4.1-Flash); upgraded in place to DeepSeek-V4.1-Flash-1017 on 2026-10-17 at unchanged price and API name.
- Callable ID: deepseek-flash
- Identity kind: provider_model_id.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://openrouter.ai/rankings?benchmark=intelligence

## Capabilities and context

- Capabilities: text and image input; thinking and non-thinking modes; tool calls; JSON output; FIM completion in non-thinking mode.
- Context/output: 1,048,576 tokens (list-models) / 1M (pricing page); max output 393,216 (384K); thinking effort low/high/max (default high); concurrency limit 2,500.
- Strengths: Current low-cost multimodal DeepSeek offering; Long context and unusually high output ceiling; Thinking mode plus tool calling.
- Limitations: Vision is input-only; Pricing varies by peak/off-peak schedule; Legacy model IDs may obscure that old V4-Flash variants are retired and routed here.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://openrouter.ai/rankings?benchmark=intelligence

## Pricing and access

- Price: USD per 1M tokens: cache-hit input $0.003 off-peak / $0.006 peak; cache-miss input $0.15 / $0.30; output $0.60 / $1.20. Peak is 01:00-04:00 and 06:00-10:00 UTC Mon-Fri excluding Chinese public holidays; all else off-peak (half price). On Alibaba Model Studio (CNY, input/output): deepseek-v4.1-flash Beijing 2/8 busy, 1/4 idle.
- Recheck live price, account eligibility, service region, context mode and cache/peak conditions before budgeting.
- Self-host costs are separate from hosted API rates and depend on hardware and workload.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://openrouter.ai/rankings?benchmark=intelligence

## License and use

- License/terms: Hosted API terms apply; the Hugging Face repository deepseek-ai/DeepSeek-V4.1-Flash-1017 states the repository and model weights are MIT-licensed.
- Do not infer weight rights from API availability, code repository license, or the words open weights.
- For hosted models, service terms govern access; a weight license applies only where weights are explicitly distributed under it.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://openrouter.ai/rankings?benchmark=intelligence

## Adoption evidence and caveats

- Evidence: Observed platform usage: OpenRouter ranked DeepSeek V4.1 Flash first in the displayed tokens-processed table with 40.5T tokens and +37%; usage data was through 2026-10-13. The selected current API ID aliases to this release per DeepSeek docs.
- Scope: OpenRouter public-routed traffic, prompt plus completion tokens in UTC buckets. Excludes private traffic and direct/other-router use; tokens are not users, spend, task preference, or quality.
- Date: 2026-10-16
- Repository engagement, routed traffic and API availability have different denominators; none establishes total global use or quality.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://openrouter.ai/rankings?benchmark=intelligence

## Selection guidance

Use this entry when the task matches its documented strengths: Current low-cost multimodal DeepSeek offering; Long context and unusually high output ceiling; Thinking mode plus tool calling. Compare other entries in the family on modality, price, reasoning, context, terms and hosting. Confirm the exact model string and live lifecycle before use.

> Source: https://api-docs.deepseek.com/quick_start/pricing/

> Source: https://api-docs.deepseek.com/api/list-models/

> Source: https://api-docs.deepseek.com/updates/

> Source: https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017

> Source: https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://openrouter.ai/rankings?benchmark=intelligence

## Sources

- https://api-docs.deepseek.com/quick_start/pricing/
- https://api-docs.deepseek.com/api/list-models/
- https://api-docs.deepseek.com/updates/
- https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017
- https://help.aliyun.com/en/model-studio/model-pricing
- https://openrouter.ai/rankings?benchmark=intelligence

Fetched: 2026-10-16
Re-verified 2026-12-14: https://api-docs.deepseek.com/quick_start/pricing/, https://api-docs.deepseek.com/api/list-models/, https://api-docs.deepseek.com/updates/, https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1017, https://help.aliyun.com/en/model-studio/model-pricing

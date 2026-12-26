# Amazon Ergo-1.0 (`us.amazon.ergo-1.0`)

Prices checked (this file, unless noted) 2026-12-26: https://aws.amazon.com/bedrock/pricing/

Status: active. Amazon announced Ergo on 2026-12-01 (Bedrock model card launch date: December 1, 2026; Hugging Face card: release December 1, 2026). Ergo is branded "Amazon Ergo", not "Nova", but it is Amazon's own first-party model served on Bedrock and listed on aws.amazon.com/nova beside Nova 2 Lite and Sonic, so it is catalogued in this family. Bedrock base model ID `amazon.ergo-1.0`; the callable IDs are the cross-Region inference profiles `us.amazon.ergo-1.0` (US Geo) and `global.amazon.ergo-1.0`. The model card states that Ergo is available through US Geo and Global cross-Region inference only; in-Region inference is not supported. The catalog uses the US profile as the callable ID, consistent with the Nova 2 rows.

## Capabilities and limits

Ergo is an open-weight, text-only model for software engineering and agentic workflows (long-running tasks, tool calls, self-checking). Architecture: mixture-of-experts transformer, 1.1 trillion total parameters, 55 billion active per token (Hugging Face card: 256 routed experts, 8 active per token, plus one shared expert). Context window 1M tokens; maximum output 128K (131,072); knowledge cutoff June 2026. Reasoning effort via the Chat Completions API: low, medium, high, xhigh, max; "none" returns HTTP 400. Keep `max_completion_tokens` at 8192 or more because reasoning consumes part of it (AWS sample code comment).

Bedrock APIs: Responses, Chat Completions, Converse, InvokeModel on `bedrock-runtime`. Supported: streaming, implicit and explicit prompt caching, client-side tool use, server-side web search, structured outputs, system prompts, Guardrails, summarized reasoning, batch inference, application inference profiles. Not supported: Knowledge Bases, intelligent prompt routing, count tokens, watermarking. AWS lists compatibility with Claude Code (through a LiteLLM proxy), Codex, Kiro and OpenCode.

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-ergo-1-0.html ; https://huggingface.co/Amazon-FMR/Ergo (inspected 2026-12-14)

## Price and deployment

Bedrock on-demand prices per 1M tokens: Global CRIS standard tier $1.00 input, $3.00 output, $0.03 cache read, $1.25 cache write (30-minute TTL); US CRIS standard tier $1.10 / $3.30 / $0.033 / $1.375. Standard, Flex and Batch service tiers are priced at the same rate. AWS states it runs at over 400 output tokens per second on Bedrock. Secondary aggregators quote only $1/$3 without the US surcharge; prefer the model card.

Bedrock runs Ergo with Zero Data Retention and Zero Operator Access. The lifecycle is Active; the card says at least 45 days' EOL notice will be given (this model follows the post-2026-09-07 lifecycle policy). Region availability: US Geo profile from us-east-1/us-east-2/us-west-1/us-west-2 (destination us-east-2 per the table); Global profile from most commercial regions, but not ap-east-1, me-central-1 or me-south-1. Re-check `GetInferenceProfile` for routing.

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-ergo-1-0.html (inspected 2026-12-14)

## Weights and license

Weights are public at huggingface.co/Amazon-FMR/Ergo under the Amazon Ergo Open-Weights License, free of charge; per the Hugging Face card it allows running, fine-tuning, modifying, redistributing and commercial use subject to an acceptable use policy. Variants: MXFP4 (626 GB), MXFP8 (1.17 TB), BF16 (2.22 TB, repo Amazon-FMR/Ergo-bf16). Self-hosting is supported by SGLang and vLLM (Docker Model Runner also listed); recommended sampling temperature 1.0, top_p 0.99. The aboutamazon.com announcement text fetched does not name a specific license, while the Hugging Face card does. On Bedrock, the terms are your existing AWS agreement.

> Source: https://huggingface.co/Amazon-FMR/Ergo ; https://www.aboutamazon.com/amazon-ergo (inspected 2026-12-14)

## Evidence and adoption

Hugging Face card: 51,784 downloads last month, 3.15k likes, 21 finetunes and 37 quantizations (as of 2026-12-14, two weeks after launch). Benchmarks are Amazon-reported: DeepSWE 74.2 (card says Kimi K3.1 Pro leads at 77.9), FMR-Bench AI SWE 65.4 (internal), FrontierSWE v2 31.5, Terminal-Bench 4.0 46.2 (Kimi K3.1 Pro 63.3), GDPval-AA 86.2. The announcement claims 14.3 minutes and $1.41 per AI SWE task. These are vendor figures; the card itself shows Ergo trailing the best open-weights model on several public benchmarks, and the announcement's "#1 U.S. open-weights" framing conflicts with its own Terminal-Bench table. Validate on your own tasks.

> Source: https://huggingface.co/Amazon-FMR/Ergo ; https://www.aboutamazon.com/amazon-ergo (inspected 2026-12-14)

## Selection guidance

Choose Ergo for agentic coding and long-horizon text agents on Bedrock when you want low per-token cost, 1M context, or the option to self-host the same weights. Choose Nova 2 Lite when the input includes images, video or documents (Ergo is text-only). Choose Nova 2 Sonic for speech. Do not choose Ergo for multimodal document pipelines. Confirm that your region can route the US or Global profile, and that cross-Region routing is acceptable for your data policy.

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-ergo-1-0.html (inspected 2026-12-14)

## Sources

- https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-ergo-1-0.html
- https://huggingface.co/Amazon-FMR/Ergo
- https://www.aboutamazon.com/amazon-ergo
- https://aws.amazon.com/nova/

Fetched: 2026-12-14

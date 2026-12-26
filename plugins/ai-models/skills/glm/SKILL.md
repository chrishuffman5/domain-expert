---
name: glm
description: "GLM model selection across Z.ai GLM-5.4 (Loop Transformer flagship), GLM-5.3 text reasoning and GLM-5.3-Flash multimodal, all with downloadable weights. Use for model-level capability, weight terms, lifecycle, price and task fit. Do NOT use for AI API/SDK mechanics, harnesses, evaluation infrastructure, inference routing or other model families."
license: MIT
---

# GLM model selection

Prices checked (this file, unless noted) 2026-12-26 (USD): https://docs.z.ai/guides/overview/pricing; 2026-12-14 (CNY, last read): https://help.aliyun.com/en/model-studio/model-pricing

## Scope and decision boundary

This skill covers GLM model identities, capability, lifecycle, adoption, weight terms and task selection. It does not provide implementation or evaluation workflows.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Model routing table

| Model | Choose it for | Key constraint | Reference |
|---|---|---|---|
| `glm-5.4` | Newest Z.ai flagship: hard coding, long-horizon agents, image/video/file input | Thinking cannot be disabled; custom weight license; release date not stated | [version](references/versions/glm-5-4.md) |
| `glm-5.3` | Text-only coding and agents at the same list price; has open weights | Superseded by GLM-5.4; weight license unconfirmed | [version](references/versions/glm-5-3.md) |
| `glm-5.3-flash` | Cheap multimodal and visual/document coding; MIT weights | 320B total / 18B active; local serving demanding | [version](references/versions/glm-5-3-flash.md) |

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Newest release check (2026-12-25)

GLM-5.4 is the newest GLM model found. Its weights are published as zai-org/GLM-5.4, with FP8 and BF16 repos, per the zai-org/GLM-5 README. Z.ai's release-notes page still ends at GLM-5.3 and states no GLM-5.4 date; Alibaba Model Studio lists it on 2026-12-02 (ZHIPU/GLM-5.4) and 2026-12-04 (glm-5.4).

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Choose by input type

GLM-5.4 and GLM-5.3-Flash accept text, image, video and file input with text output. Base GLM-5.3 is text-only. Do not infer modality from the GLM brand.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Text reasoning and coding

GLM-5.4 is Z.ai's first Loop Transformer flagship (28 GLM-5 base layers looped twice) with 1M context and 128K output. Thinking is enabled only; use reasoning_effort max for hard work, as the docs recommend. GLM-5.3 reasoning is always on with low/high/max effort. Avoid both when disabling reasoning is a requirement.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Flash fit

GLM-5.3-Flash is documented for text, image, video and file input, tool use and visual coding, at $0.15 in / $0.50 out per 1M versus $1.40 / $4.40 for GLM-5.4 and GLM-5.3. FlashX ($0.37 / $1.25) is a faster serving tier, not a distinct weight identity.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Context and output

The three selected models each list 1M context and 128K maximum output on Z.ai docs. Confirm host-specific limits and whether output includes reasoning tokens before planning long jobs.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Price

Z.ai USD per 1M tokens (input / cached / output): GLM-5.4 $1.40 / $0.26 / $4.40; GLM-5.3 $1.40 / $0.26 / $4.40; GLM-5.3-Flash $0.15 / $0.03 / $0.50. Alibaba Model Studio lists glm-5.4 and glm-5.3 at CNY 8/28 (Beijing, Global) and 10.208/32.084 (Singapore International). Coding Plan quotas: GLM-5.4 is 1.5x the GLM-5.3 quota on weekly-quota plans.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## License boundary

Flash's model card identifies MIT for its weights. GLM-5.3's Hugging Face license field reads only 'glm-5.3'; its terms were not confirmed. GLM-5.4 weights carry the Hugging Face license tag `other`; read the license file before use. The repository code license does not establish weight rights.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Serving constraints

Flash is 320B total and 18B activated parameters (card lists SGLang, vLLM, Transformers, KTransformers, Unsloth, TokenSpeed). GLM-5.4 is 744B total / 40B active per the GitHub README (Hugging Face shows 754B). GLM-5.3 shows 753B parameters in Safetensors metadata. Sparse activation does not remove memory demands.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Benchmark and adoption evidence

Z.ai's claimed gains (GLM-5.3 over GLM-5.2 on Code Bench; Flash approaching Claude Opus 4.8) are provider-authored. OpenRouter usage for Flash is router-scoped. Hugging Face: GLM-5.4 804 likes and 4,275 downloads shortly after publication (2026-12-25); Flash 3.32k likes and 4.67M downloads last month; GLM-5.3 2.6k likes and 584,755 downloads.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Name and version hygiene

Use GLM-5.4, GLM-5.3 or GLM-5.3-Flash. Do not treat FlashX or FlashX-Legal as new base models. Preserve marketplace dated IDs and verify them there.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Known limitation

The GLM-5.4 page reports a tendency toward very long 'marathon thinking' loops; budget tokens and latency accordingly.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Selection workflow

Choose text-only versus multimodal first, then establish local-weight rights and hardware. Evaluate GLM-5.4 for frontier work, hosted or self-hosted where its license and hardware needs are acceptable; GLM-5.3-Flash for cheap multimodal or MIT-licensed local use; GLM-5.3 only to keep a text-only workflow stable.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Migration caveats

Reasoning is always on for 5.3 and 5.4 (thinking.type disabled fails). Verify effort support on the selected host. Marketplace snapshots may differ in endpoint, billing and capabilities.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Freshness

Facts are dated 2026-12-25 for GLM-5.4 weights and the release notes; Z.ai prices and limits are from 2026-12-14. Reopen Z.ai guides, release notes and the exact model card before quoting current IDs, prices, limits, licenses or lifecycle.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Official Vendor Sources
Cite and fetch only these domains for GLM; anything else needs owner vetting.
- Vendor: Zhipu AI (Z.ai)
- Domains: `docs.z.ai`, `z.ai`, `bigmodel.cn`, `huggingface.co/zai-org`, `github.com/zai-org`
- Key pages: https://docs.z.ai/legal-agreement/privacy-policy, https://docs.z.ai/guides/llm/glm-5.3, https://huggingface.co/zai-org/GLM-5.3-Flash, https://github.com/zai-org/GLM-5

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Z.ai has published no PQC statement for its hosted API [UNVERIFIED]; its privacy policy names no TLS version or algorithm. GLM-5.3-Flash weights (MIT, safetensors on Hugging Face `zai-org`) inherit your serving stack.

- Always run `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client) against the Z.ai or marketplace endpoint you actually use; marketplace hosts differ from Z.ai's own.
- Always put self-hosted GLM Flash behind a PQ-capable TLS terminator (OpenSSL 3.5+ proxy, Go 1.24+ proxy with go.mod `go 1.24`+, or a cloud load balancer with a PQ policy; see the cloud-platforms `aws`, `azure` and `gcp` skills) and keep the inference port off public networks; the model server's own TLS stack decides nothing once a proxy terminates.
- Always pin weights by revision and SHA-256 digest and verify before load: the Z.ai model card publishes no checksum or signature. Hashes survive quantum attack, but publisher signatures (including Sigstore-based OpenSSF `model-signing` [UNVERIFIED]) are classical today, so keep the digests to re-sign with ML-DSA when tooling ships [UNVERIFIED roadmap].

Sources: https://docs.z.ai/legal-agreement/privacy-policy (fetched 2026-12-05); https://huggingface.co/zai-org/GLM-5.3-Flash (fetched 2026-12-05). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

- https://docs.z.ai/guides/llm/glm-5.4
- https://docs.z.ai/guides/llm/glm-5.3
- https://docs.z.ai/guides/overview/overview
- https://docs.z.ai/guides/overview/pricing
- https://docs.z.ai/guides/vlm/glm-5.3-flash
- https://docs.z.ai/release-notes/new-released
- https://huggingface.co/api/models?author=zai-org&sort=createdAt&direction=-1&limit=15
- https://huggingface.co/zai-org/GLM-5.3
- https://huggingface.co/zai-org/GLM-5.4
- https://huggingface.co/zai-org/GLM-5.3-Flash
- https://github.com/zai-org/GLM-5
- https://help.aliyun.com/en/model-studio/model-pricing
- https://help.aliyun.com/en/model-studio/glm
- https://help.aliyun.com/en/model-studio/newly-released-models
- https://openrouter.ai/rankings?benchmark=intelligence

Fetched: 2026-10-16
Re-verified 2026-12-14: https://docs.z.ai/guides/llm/glm-5.4, https://docs.z.ai/guides/llm/glm-5.3, https://docs.z.ai/guides/overview/overview, https://docs.z.ai/guides/overview/pricing, https://docs.z.ai/guides/vlm/glm-5.3-flash, https://docs.z.ai/release-notes/new-released, https://huggingface.co/zai-org/GLM-5.3, https://huggingface.co/zai-org/GLM-5.3-Flash, https://help.aliyun.com/en/model-studio/model-pricing, https://help.aliyun.com/en/model-studio/glm
Re-verified 2026-12-25: https://github.com/zai-org/GLM-5, https://huggingface.co/zai-org/GLM-5.4 (stored copy of 2026-12-25), https://docs.z.ai/release-notes/new-released, https://help.aliyun.com/en/model-studio/newly-released-models (stored copy of 2026-12-24)

## Decision checks before selecting a tier

- Route screenshot, video or document-image work to GLM-5.4 or Flash; base GLM-5.3 is text-only.
- For text-only complex code, test at lower effort before max.
- If reasoning must be disabled, do not recommend GLM-5.3 or 5.4 as the only candidate.
- For local multimodal hosting, check Flash weight size first.
- Use FlashX only when faster hosted serving fits; keep it attached to Flash.
- Check whether the target service exposes the same limits as Z.ai direct docs.
- Use the model-specific license; MIT on Flash does not transfer to GLM-5.3 or 5.4.
- Compare provider coding claims with task-specific evaluation.
- Confirm current release notes before migrating; the notes page may lag the model guides.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Claims to keep bounded

- GLM-5.4's release date is not stated by Z.ai pages inspected.
- An OpenRouter rank is restricted to public traffic routed through OpenRouter.
- FlashX speed does not establish improved accuracy or new weights.
- An 18B active count is not the memory footprint.
- API access does not imply redistribution rights for weights.
- Multimodal input does not mean image or video generation.
- Unknown terms stay unknown until the card or license is inspected.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

## Review checklist for a recommendation

- Identify text-only versus multimodal inputs before naming a tier.
- Note always-on reasoning for 5.3 and 5.4.
- Record which service and region expose the chosen model.
- Check weight-license text before local or commercial use.
- Attribute benchmark claims to Z.ai and usage claims to OpenRouter.

> Source: https://docs.z.ai/guides/llm/glm-5.4

> Source: https://docs.z.ai/guides/overview/overview

> Source: https://docs.z.ai/guides/overview/pricing

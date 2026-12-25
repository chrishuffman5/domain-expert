# Amazon Nova 2 Sonic (`us.amazon.nova-2-sonic-v1:0`)

Status: active at the last check of its card (2026-12-14); superseded for new work by [Nova 2.5 Sonic](amazon-nova-2-5-sonic.md) (2026-10-05). Release date: Dec 2, 2025 (Bedrock model card launch date; this resolves the earlier unknown). Canonical ID shown here is the US inference profile; `global.amazon.nova-2-sonic-v1:0` is also documented. These profile forms route to the same family model and are not separate identities.

## Modality and use

Nova 2 Sonic is a speech/text model for voice-enabled applications. AWS lists speech and text as input and output modalities. It supports real-time bidirectional streaming conversations and is positioned for low-latency voice agents, assistants and customer service experiences. It is not a general text-only chat model: its distinctive strength is handling speech in an interactive loop and returning speech with associated text/transcription.

The Nova 2 product guide describes a family-wide context ceiling up to 1M tokens and output up to 65,536 tokens, but does not state Sonic-specific audio context or duration limits in the inspected core inference page. Do not apply the family maxima blindly to an audio session. Check the current Sonic guide for audio duration, accepted codecs/sample rates, turn/session bounds and supported languages before designing around them.

> Source: https://docs.aws.amazon.com/nova/latest/nova2-userguide/what-is-nova-2.html ; https://docs.aws.amazon.com/nova/latest/nova2-userguide/core-inference.html (inspected 2026-10-16)

## Bedrock model card facts (2026-12-14)

The Bedrock model card lists: launch date Dec 2, 2025; lifecycle Active; "EOL no sooner than" Dec 2, 2026 with a legacy period of at least 6 months; Model EOL date N/A; context 1M tokens; max output 64K. Input and output: speech and text. The only supported API is `InvokeModelWithBidirectionalStream` on `bedrock-runtime` (Invoke, Converse, Responses and Chat Completions are marked not supported). Default quota: 20 concurrent bidirectional-stream sessions per account per supported Region, not adjustable. Service tier: Standard only. Not supported on the card: Guardrails, Agents, Flows, count tokens, prompt management; response streaming and watermarking are supported. Pricing: the card gives no rate and links to Bedrock pricing.

Region listing: in-Region only in us-east-1, us-west-2, eu-north-1 and ap-northeast-1. SOURCE CONFLICT: the card's Programmatic Access table lists the base model ID `amazon.nova-2-sonic-v1:0` with Geo and Global inference IDs "Not supported" and no Geo/Global region support, whereas the Nova 2 user guide core-inference page (fetched 2026-12-14) still lists `global.amazon.nova-2-sonic-v1:0` and `us.amazon.nova-2-sonic-v1:0` as model IDs. The Bedrock card is the more specific and later-dated source for Bedrock behavior, so treat `amazon.nova-2-sonic-v1:0` in one of the four listed regions as the safe call target and verify the `us.` profile in your account before relying on it. The catalog's callable ID `us.amazon.nova-2-sonic-v1:0` is retained because the user guide documents it.

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-nova-2-sonic.html ; https://docs.aws.amazon.com/nova/latest/nova2-userguide/core-inference.html (inspected 2026-12-14)

## Price and availability

Sonic inference pricing is token-based according to the Nova 2 overview, but the inspected page does not provide an exact current per-token rate. Audio input/output billing may differ by modality. Consult the current Bedrock price table for the exact region/profile and input/output types rather than applying Nova 2 Lite's rate or a text-only estimate.

Availability is through Amazon Bedrock, with US and global inference-profile forms in the current model ID listing. Confirm region eligibility, account access, quotas and profile choice for the target application. The documentation inspected here does not establish self-hosted weights or a separate public license; treat Sonic as a proprietary Bedrock service.

> Source: https://docs.aws.amazon.com/nova/latest/nova2-userguide/core-inference.html ; https://docs.aws.amazon.com/nova/latest/nova2-userguide/what-is-nova-2.html (inspected 2026-10-16)

## Selection guidance

Use Sonic when the product must perceive speech and produce speech with short conversational turns. It is a better model-family fit than Nova 2 Lite for a streaming voice assistant. Lite is the current catalog choice for multimodal text/document/video understanding and text output. If the application needs only transcription, separate speech recognition may be a simpler architecture; Sonic's multimodal dialogue behavior should be evaluated against a speech-to-text plus text model pipeline.

For voice interactions, evaluate interruption handling, latency per turn, transcription quality, prosody, noise conditions, language coverage and total audio duration. No single context-window number answers these questions. Keep human confirmation and explicit application controls for consequential actions proposed during speech interaction.

> Source: https://docs.aws.amazon.com/nova/latest/nova2-userguide/what-is-nova-2.html ; https://docs.aws.amazon.com/nova/latest/nova2-userguide/core-inference.html (inspected 2026-10-16)

## Limits and lifecycle checks

The source describes low-latency bidirectional voice, but exact turn-duration limits, detailed language coverage, model-specific context and current pricing were not available in the inspected docs. Treat these as unknown pending a check of the current model guide. Do not transfer the five-document file rules for Nova 2 Lite's document flow to Sonic audio sessions.

AWS documents inference profiles in its model-ID table. A `us.` or `global.` profile is a routing choice, not a dated version. No release or retirement date is recorded in this catalog. Recheck the model list, supported regions and audio-specific limits before launch.

> Source: https://docs.aws.amazon.com/nova/latest/nova2-userguide/core-inference.html (inspected 2026-10-16)

## Adoption evidence

AWS documents a voice-agent use case and an Amazon Nova Sonic workshop, but did not disclose model-level traffic, deployment or download counts in the inspected material. The catalog leaves adoption unknown; workshop availability is an ecosystem resource, not measured model use.

> Source: https://docs.aws.amazon.com/nova/latest/nova2-userguide/what-is-nova-2.html (inspected 2026-10-16)

## Sources

- https://docs.aws.amazon.com/nova/latest/nova2-userguide/core-inference.html
- https://docs.aws.amazon.com/nova/latest/nova2-userguide/what-is-nova-2.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-nova-2-sonic.html

Fetched: 2026-10-16
Re-verified 2026-12-14: https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-nova-2-sonic.html ; https://docs.aws.amazon.com/nova/latest/nova2-userguide/core-inference.html ; https://docs.aws.amazon.com/nova/latest/nova2-userguide/what-is-nova-2.html
Re-verified 2026-12-25: https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-nova-2-5-sonic.html

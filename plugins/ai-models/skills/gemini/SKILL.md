---
name: gemini
description: "Select Google Gemini model endpoints by task, modality, latency, reasoning depth, context, and cost. Covers Gemini Helium, Gemini 4 Carbon, Neon, Hydrogen and Live, 3.8 Flash, 3.5 Flash-Lite, 3.8 Live, Transcribe 1 and 3.5 Transcribe. Do NOT use for API/SDK implementation, agent harnesses, provider routing, or evaluation infrastructure; use `ai`. Do NOT use for Claude or other provider families. Do NOT use for Gemma open weights; use `gemma`."
license: MIT
---

# Gemini model selection

Prices checked (this file, unless noted) 2026-12-26: https://aistudio.google.com/docs/pricing

This skill covers Google's hosted Gemini model identities and selection tradeoffs. It distinguishes general reasoning models from low-cost processing and specialist audio endpoints. It does not document API call mechanics.

The selected catalog covers Gemini Helium, Gemini 4 Carbon, Neon, Hydrogen and Live, Gemini 3.8 Flash, 3.5 Flash-Lite, 3.8 Live, Gemini Transcribe 1 and 3.5 Transcribe, plus the retired-from-AI-Studio Gemini 4 Argon. It does not include every Google model: `gemini-4-live-translate`, `gemini-decision-1` (typed Decisions API), TTS, image, video and music models have no row. Gemma is an open-weight family with a separate selection skill; Gemini and Gemma are not interchangeable deployment choices.

## Do NOT use
> Source: https://ai.google.dev/gemini-api/docs/models.md


- Do NOT use this skill for Gemini API or Vertex AI request syntax, SDKs, authentication, retries, streaming code, or response schemas; use the `ai` plugin.
- Do NOT use it to build agent harnesses, tool loops, computer-use integrations, MCP servers, or conversation-state infrastructure; use the `ai` plugin.
- Do NOT use it for provider gateways, model routing, cloud deployment, regional endpoint setup, failover, or batch job implementation; use the `ai` plugin.
- Do NOT use it to build training, fine-tuning, benchmark, red-team, or evaluation infrastructure; use the `ai` plugin.
- Do NOT use it to select Anthropic Claude or any non-Google model family; route to that provider's family skill.
- Do NOT use it for Google Gemma open-weight downloads, local inference, tuning, or license interpretation; use the `gemma` skill.
- Do NOT use it for Gemini API features that are not model selection, such as Search grounding or URL-context mechanics; use `ai` for feature integration.

## Route by task shape
> Source: https://ai.google.dev/gemini-api/docs/models.md


| Workload | First candidate | Compare against | Selection reason |
|---|---|---|---|
| Hard general reasoning, complex coding, math/science | Gemini 4 Carbon | Gemini 4 Neon | Google's strongest reasoning model ($4/$20) with long decode to 1M tokens; Neon ($3/$15) may meet the bar with faster completion. |
| Everyday coding, agentic or general multimodal work | Gemini Helium | Gemini 4 Neon, Gemini 3.8 Flash | Google's recommended starting point; $1.50/$7.50 with a free tier and `minimal` to `xhigh` thinking. |
| Frontier-level work where turnaround matters | Gemini 4 Neon | Gemini 4 Carbon, Gemini Helium | Sits between Helium and Carbon on price; paid tier. |
| Workload validated on Gemini 4 Hydrogen | Gemini 4 Hydrogen | Gemini Helium | Still served at the same list price; Helium is its stated successor. |
| Workload still pinned to Gemini 4 Argon | Migrate to Gemini 4 Carbon | Gemini 4 Neon | Argon is deprecated; existing projects are routed to Carbon and new projects cannot call it. |
| Stable previous-generation Flash | Gemini 3.8 Flash | Gemini Helium | Still Stable at $0.75/$3.75 through 2026-12-31, then $1.50/$7.50 (the same list price as Helium). |
| High-volume translation or simple structured processing | Gemini 3.5 Flash-Lite | Gemini Helium at `minimal` thinking | Lite is the lowest-cost tier; check error rates on your own data. |
| Real-time streaming voice conversation | Gemini 4 Live | Gemini 3.8 Live (superseded) | Specialist Live endpoint with over 3x faster first audio and configurable thinking on one endpoint; token prices match 3.8 Live. |
| File-based transcription with speaker and timing annotations | Gemini Transcribe 1 | Gemini 3.5 Transcribe | Specialist endpoint at $1.25/$7.50; drop-in upgrade over 3.5 Transcribe. |
| High-precision or expensive decisions | Carbon or Neon after evaluation | Other provider families | Select on representative evidence; model family alone does not establish accuracy. |

Treat “stable” as a provider lifecycle label, not a guarantee of quality for a particular workload. The catalog contains no comparable public usage metric for most selected Google endpoints; stability and documentation are availability evidence, not adoption measurements.

## Selection workflow
> Source: https://ai.google.dev/gemini-api/docs/models.md


1. Name the required input and output modalities: text, image, video, audio, PDF, or live audio stream.
2. Determine whether the task needs general generation, long reasoning, live interaction, transcription, or a high-volume inexpensive pass.
3. Check the exact endpoint and current lifecycle status in its reference file and official model catalog.
4. Estimate context use, including supplied media, tool results, conversation history, thinking budget, and expected answer.
5. Identify the applicable price tier and modality-specific charges before comparing costs.
6. Evaluate quality, latency, and cost on examples from the intended workload.
7. Record the exact model ID and date of the status/pricing check.
8. Recheck provider deprecation notices before changing a production ID.

A short prompt can still require difficult reasoning, and a long prompt can be routine extraction. Use task complexity and input size together; do not route by token count alone.

Make the first comparison with a stable, lower-cost model when the error cost is modest. Add a stronger candidate when the baseline misses hard examples. For high-impact tasks, plan human review or deterministic validation; model capability and Google tooling do not guarantee correctness.

Measure the complete task cost, not input tokens alone. Include output and thinking tokens where billed, audio/video tokens, grounding or tool charges where applicable, cache storage, batch discount, and retries. Do not compare modalities using a single text token rate.

The list below is a decision aid. It does not set a universal rank or recommend one endpoint for every application.

## General reasoning and multimodal work
> Source: https://ai.google.dev/gemini-api/docs/models.md


### Gemini Helium
> Source: https://ai.google.dev/gemini-api/docs/latest-model
> Source: https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb

Use Gemini Helium (`gemini-helium`) as the first candidate for everyday coding, parallel subagents, computer use and multimodal work. Google's latest-model page names it the recommended starting point, and its cookbook describes it as succeeding `gemini-4-hydrogen` with better speed and output efficiency (vendor-reported). It costs $1.50 input / $7.50 output per million tokens with free and paid tiers, shares a 1,048,576-token context across input, thinking and output, and offers thinking levels `minimal`, `low`, `medium`, `high` (default) and `xhigh`. It reads PDFs as rendered page images by default. The release date was not found.

### Gemini 4 Carbon
> Source: https://aistudio.google.com/docs/models/gemini-4-carbon

Use Gemini 4 Carbon for the hardest reasoning, complex software engineering, math/science, high-factuality work, autonomous multi-step agents, and long decode. It accepts text, image, video, audio, and documents (PDF, Office, OpenDocument) and outputs text only; tools include function calling, code execution, computer use, file search, Search and Maps grounding, structured outputs, and URL context.

Context is a shared 1,048,576 tokens for input plus output. Synchronous output is capped at 65,536 tokens; long decode (background execution) reaches 1,048,576. Thinking levels are low, medium (default) and high. Because input, thinking, and output share the budget, a large source document leaves less room for the answer.

Pricing (paid tier only, checked 2026-12-25): $4 input / $20 output per million tokens Standard, $2/$10 Batch or Flex, $7.20/$36 Priority. Implicit caching only; from 2027-01-12 cache writes cost 1.25x the input rate. The page states no knowledge cutoff or rate limits.

### Gemini 4 Neon
> Source: https://ai.google.dev/gemini-api/docs/latest-model
> Source: https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb

Use Gemini 4 Neon (`gemini-4-neon`) for frontier-level software engineering, knowledge work and science where faster completion matters more than Carbon's maximum depth. $3 input / $15 output per million tokens on the paid tier, shared 1M context, 64K default maximum output (1M with long decode), thinking `low`, `medium`, `high` (default) and `xhigh`.

### Gemini 4 Hydrogen
> Source: https://aistudio.google.com/docs/models/gemini-4-hydrogen
> Source: https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb

Hydrogen is the earlier everyday tier that Helium succeeds. It remains served at $1.50 input / $7.50 output with a free tier, the same 1M shared context and long decode, and thinking up to `xhigh`. Keep it for deployments already validated on it; start new work on Helium.

### Gemini 4 Argon (deprecated)
> Source: https://ai.google.dev/gemini-api/docs/whats-new-gemini-4-carbon

Argon (GA 2026-10-13) is deprecated and no longer available in Google AI Studio. Requests from existing projects are routed to `gemini-4-carbon` (same request schema, Carbon rates, invoiced as Carbon); new projects cannot call it. The reroute was announced for 2026-12-15. Change the model string to `gemini-4-carbon` (or `gemini-4-neon` for speed). Google's cookbook still lists Argon as selectable, which conflicts with the deprecation notice.

### Gemini 3.8 Flash
> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.8-flash


Use Gemini 3.8 Flash for current stable general work, including long-horizon software engineering, autonomous agents, and multimodal tasks where a Flash cost/speed profile is attractive. Its catalog record lists up to 1,048,576 input tokens and 65,536 output tokens, with text, image, video, audio, and PDF input.

Compare Flash with Helium or Carbon when task difficulty is uncertain. If Flash meets the quality threshold on challenging examples, it may be the more economical general choice. If it fails, inspect whether the failure requires deeper reasoning, more context, a better prompt, or a different specialist modality before escalating every request.

Standard pricing is $0.75 input / $3.75 output per million through 2026-12-31 and $1.50/$7.50 from 2027-01-01 (cache $0.075 then $0.15; Priority $1.35/$6.75 then $2.70/$13.50); the earlier $0.50/$3 figure is gone. Google's models page now calls it the previous-generation Flash, still Stable with no deprecation notice; `gemini-2.5-pro` requests route to it from 2026-12-01. Budget for the 2027-01-01 doubling.

### Gemini 3.5 Flash-Lite
> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.8-flash


Choose Flash-Lite for high-volume agentic tasks, translation, and simple data processing when price and throughput matter. The catalog lists $0.30 per million input and $2.50 per million output, plus a cache rate; current modality and tier terms are in its reference.

Flash-Lite is not the default for difficult reasoning simply because it is cheaper. Evaluate the error rate and review burden on representative, borderline, multilingual, and malformed examples. Compare against 3.8 Flash when quality loss creates downstream costs.

A two-stage selection pattern can use a low-cost pass for routine cases and escalate uncertain cases, but the confidence signal and routing policy must be validated in application logic. No model’s self-reported confidence should be treated as calibrated without evidence.

## Audio and speech tasks
> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.8-live


### Gemini 4 Live
> Source: https://aistudio.google.com/docs/models/gemini-4-live

Choose Gemini 4 Live (2026-12-02) for real-time voice agents. It is a unified real-time audio model: fast voice by default (time to first audio over 3x faster than Gemini 3.8 Live) and deeper reasoning on the same endpoint when `thinking_level` is LOW, MEDIUM, or HIGH (which requires NON_BLOCKING function declarations). It has 131,072 input and 65,536 output tokens, 2,000+ preset voices, Proactive Video, and the same token pricing as 3.8 Live ($0.75 text in, $3.00 audio in, $4.50 text out, $12.00 audio out per million; free tier available; no Batch, Flex or Priority). `gemini-4-live-translate` is the speech-translation variant (no row).

### Gemini 3.8 Live (superseded)
> Source: https://aistudio.google.com/docs/models/gemini-3.8-live


Gemini 3.8 Live is superseded by Gemini 4 Live (not deprecated, no shutdown date). Choose it only to keep an existing voice-agent deployment stable; it serves real-time voice-agent experiences with low latency and streaming audio input/output. Google positions it as the default Live API model for most conversational voice experiences without reasoning-induced delay. Its catalog record lists 131,072 input and 65,536 output tokens.

Live is a specialist interface, not simply a general text model that happens to accept audio. Select it when turn-taking, streaming interaction, and audio output are central. Do not choose it for offline transcription merely because it accepts audio; use the transcription endpoint when diarization, timestamps, and custom vocabulary matter.

Live audio is priced by modality (3.8 Live and 4 Live: audio $3.00 in / $12.00 out per million tokens, about $0.005 and $0.018 per minute). Confirm audio token accounting, streaming conditions, and any tool charges, and do not estimate from text-only prices.

`gemini-3.8-live-extended-thinking` is replaced by Gemini 4 Live as well; it is not a catalog row. Check its own status before substituting it.

### Gemini Transcribe 1 and 3.5 Transcribe
> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.5-transcribe


Choose Gemini Transcribe 1 (`gemini-transcribe-1`) for new speech-to-text work that needs automatic language detection (up to 93 languages), speaker diarization, word timestamps, custom vocabulary or Smart transcription. It takes up to 8 hours of audio per request (15 minutes with diarization) and costs $1.25 audio input / $7.50 text output per million tokens, with a free tier on which data is used to improve Google's products. Use `gemini-transcribe-live-1` for streaming. Gemini 3.5 Transcribe remains served for existing deployments.

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-transcribe-1

Check whether the workload is audio-file transcription or bidirectional live transcription. The catalog records the file transcription identity; a separate live ID may exist and is not interchangeable without checking its current endpoint behavior.

Its predecessor Gemini 3.5 Transcribe is $2.00 audio in / $12.00 text out per million tokens (about $0.005 per minute blended); the live variant is $3.50/$21.00. File processing runs up to 1 hour (30 minutes with diarization or word timestamps), live sessions 10 minutes, diarization up to 8 speakers, and word timestamps and diarization cannot be combined with custom vocabulary. No deprecation notice was found; `gemini-transcribe-1` is its successor. Compare transcription quality on accents, code-switching, noise, speaker overlap, specialized vocabulary, and timestamps that downstream systems consume.

Do not infer transcription accuracy from language-count claims. A language being supported does not establish equal performance across dialects, recording conditions, or domain vocabulary.

## Modality, context, and cost controls
> Source: https://ai.google.dev/gemini-api/docs/models.md


Use the model-specific reference to distinguish supported modalities from endpoint behavior. A catalog capability does not mean every API method accepts the same input packaging or produces the same response shape.

Gemini Helium and Gemini 4 context (Carbon, Neon, Hydrogen) is shared across input and output. Keep reserve for reasoning and response generation. For Flash, the catalog separates input and output limits; check current docs for modality-specific tokenization and request limits.

Audio and video tokenization can differ from text. Estimate representative media length, resolution, sample rate, and output form. Include any generated media output because it can dominate cost even when the text prompt is short.

Pricing can vary by free/paid tier, standard/priority/batch inference, cached tokens, long input, modality, and date. The catalog records conditions known on the research date; the official pricing source is the authority for a current spend estimate.

Gemini Helium and Gemini 4 models have implicit caching only (durable up to 12 hours since 2026-12-04), explicit caching is unsupported, and Gemini 4 cache writes cost 1.25x input from 2027-01-12. Do not carry caching assumptions from older Gemini models into Gemini 4. For all models, verify whether cache charges and discounts cover the actual data pattern.

Google's model catalog includes stable and preview endpoints. Preview status means greater change risk; do not deploy a preview ID as if it were a stable alias. The selected models here are stable as of the catalog snapshot, but status can change.

## Versions, aliases, and lifecycle
> Source: https://ai.google.dev/gemini-api/docs/deprecations


Use the exact identifiers in the routing table and linked references. The catalog records stable API names such as `gemini-4-carbon` and `gemini-3.8-live`; no `-latest` alias is documented on the models, latest-model or Vertex model-versions pages (2026-12-14); it does not record a separate pinned version or alias for these entries.

Do not invent a version suffix, date-stamped ID, or replacement based on a model’s displayed family name. Consult Google's official model list and version patterns for the endpoint currently offered.

Google’s deprecations page distinguishes a deprecation announcement from shutdown and reports earliest possible shutdown dates. Those dates are not guaranteed exact shutdown dates. Deprecated GA IDs are rerouted automatically at the replacement's rates: `gemini-4-argon` to carbon (announced for 2026-12-15, now in effect for existing projects), `gemini-2.5-pro` to 3.8 Flash and `gemini-2.5-flash` to 3.5 Flash-Lite since 2026-12-01 (`gemini-2.5-flash-lite` is not deprecated). Vertex AI publishes its own retirement dates, which can differ from the Gemini API. Check release notes and current deprecations before selecting an ID for a long-lived deployment.

Do not confuse Gemini with Gemma. Gemini is a provider-hosted model line; Gemma is a separately documented open-weight line with different distribution, usage terms, and deployment responsibilities. Route local-weight questions to `gemma`.

Do not count model endpoint variants as independent families. Live, Transcribe, and general Flash belong to the Google Gemini family but solve distinct task shapes; route within the family by modality and output contract.

## Evaluation and operational judgment
> Source: https://ai.google.dev/gemini-api/docs/models.md


This skill supports model selection, not evaluation infrastructure. For each candidate, define success criteria such as exactness, coverage, factual grounding, transcription word error, speaker attribution, latency, cost, and human correction burden.

Use examples sampled from the real workload, including tail cases. Keep evaluation data private and authorized. Compare model versions only after ensuring the request shape and tool context are equivalent.

For complex reasoning, inspect whether improvements persist when prompts contain irrelevant context or ambiguous instructions. Include cases where a correct result is to state uncertainty or ask a follow-up.

For transcription, evaluate both text content and metadata: speaker labels, timestamps, language transitions, and domain words. A clean transcript with incorrect timing may still fail the application.

For live voice, measure turn latency and stability across longer interactions, not just one-shot response quality. Check interruption handling and the application’s fallback behavior as part of system evaluation; building those mechanisms is outside this skill.

For high-volume Lite routing, compare total cost including errors and review. The price delta is useful only if the lower-cost endpoint meets your accepted quality bar.

Re-run comparisons after a material model version, price, endpoint, prompt, or modality change. Save the exact model ID and date so a later result can be reproduced.

## Practical workload checks
> Source: https://ai.google.dev/gemini-api/docs/models.md


### Document analysis
> Source: https://ai.google.dev/gemini-api/docs/models.md


For a long PDF, confirm that the endpoint accepts the document form and that the total input fits once instructions, prior turns, and expected output are included. Gemini 4's shared budget means a large input reduces space available to thinking and response tokens.

When a task requires citations from supplied documents, evaluate whether the answer identifies the relevant passages, not just whether it sounds plausible. Grounding features and model selection are related but distinct; configuring a retrieval or URL tool belongs to `ai`.

### Video understanding and generation
> Source: https://ai.google.dev/gemini-api/docs/models.md


Gemini 3.8 Flash accepts video input and can support agentic video understanding according to the catalog. Estimate media length and resolution, and test whether temporal events are accurately represented. Do not infer video generation capability from video input support.

Gemini Omni Flash is not selected in the final catalog. For video creation, consult the model catalog and pricing directly rather than routing the request to a text-generation model based on its multimodal input support.

### Translation and extraction
> Source: https://ai.google.dev/gemini-api/docs/models.md


Flash-Lite is a candidate for translation and simple data processing at high volume. Evaluate language pairs separately; broad multilingual support does not imply equal quality across them.

For extraction, define required fields and acceptable missing-value behavior. Compare false positives and omissions, then account for downstream schema validation and manual correction.

### Streaming voice
> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.8-live


For live voice interactions, optimize the selection decision for turn latency and conversational continuity as well as semantic quality. The Live endpoint has audio output and a smaller context budget than general Flash in the catalog.

Evaluate representative accents, background noise, interruptions, multi-turn references, and function-call moments. These checks inform model choice; implementing voice transport and turn management belongs to `ai`.

### Transcription
> Source: https://ai.google.dev/gemini-api/docs/models.md


Check the audio conditions that matter to the workload: multiple speakers, overlap, code-switching, domain terminology, and timestamp granularity.

If the result will trigger downstream actions, validate speaker attribution and entity spelling separately. A readable transcript can still be unsafe for diarized or timestamp-sensitive use.

## Safe selection examples
> Source: https://ai.google.dev/gemini-api/docs/models.md


- A challenging multi-document code analysis with time for longer reasoning can begin with Carbon; compare Neon on the same hard examples before deciding whether the premium is needed.
- A straightforward language conversion at high volume can begin with Flash-Lite; compare its corrections and review cost against Flash.
- A spoken dialogue agent with low-latency audio output should use Gemini 4 Live as the specialist model-selection starting point.
- A batch of recordings that needs speaker labels and word timing should use Transcribe 1 as the starting point.
- A request for a locally hosted Google model belongs to Gemma, not this hosted Gemini family skill.
- A request for Google model API code belongs to the `ai` integration plugin, not this selection guide.

## Routing table
> Source: https://ai.google.dev/gemini-api/docs/models.md


| Catalog model | Reference | Use when |
|---|---|---|
| Gemini Helium (`gemini-helium`) | [version details](references/versions/gemini-helium.md) | Default for everyday coding, agentic and multimodal work. |
| Gemini 4 Carbon (`gemini-4-carbon`) | [version details](references/versions/gemini-4-carbon.md) | Hard reasoning, long decode, complex coding, multimodal multi-step work. |
| Gemini 4 Neon (`gemini-4-neon`) | [version details](references/versions/gemini-4-neon.md) | Frontier-level work with faster completion at $3/$15. |
| Gemini 4 Hydrogen (`gemini-4-hydrogen`) | [version details](references/versions/gemini-4-hydrogen.md) | Deployments already validated on it. |
| Gemini 4 Argon (`gemini-4-argon`, deprecated) | [version details](references/versions/gemini-4-argon.md) | Only to migrate an existing deployment; routed to Carbon. |
| Gemini 3.8 Flash (`gemini-3.8-flash`) | [version details](references/versions/gemini-3-8-flash.md) | Stable general multimodal, coding, and agentic tasks. |
| Gemini 3.5 Flash-Lite (`gemini-3.5-flash-lite`) | [version details](references/versions/gemini-3-5-flash-lite.md) | High-volume translation and simple data processing with cost sensitivity. |
| Gemini 4 Live (`gemini-4-live`) | [version details](references/versions/gemini-4-live.md) | Low-latency real-time voice interaction with optional deeper thinking. |
| Gemini 3.8 Live (`gemini-3.8-live`, superseded) | [version details](references/versions/gemini-3-8-live.md) | Keeping an existing 3.8 voice deployment stable. |
| Gemini Transcribe 1 (`gemini-transcribe-1`) | [version details](references/versions/gemini-transcribe-1.md) | New file transcription with diarization, timestamps, and vocabulary biasing. |
| Gemini 3.5 Transcribe (`gemini-3.5-transcribe`, predecessor) | [version details](references/versions/gemini-3-5-transcribe.md) | Existing 3.5 transcription deployments. |

## Cross-family boundaries
> Source: https://ai.google.dev/gemini-api/docs/models.md


Choose the `claude` skill for Anthropic model identities and Claude-specific reasoning, cost, and version tradeoffs. Choose `gemma` for open-weight Google models and local deployment choices.

Choose `ai` for Gemini API or Vertex AI mechanics, SDKs, tool calls, model routing, system design, deployment, and evaluation infrastructure. This skill can identify what to check, but it does not specify an API implementation.

For general comparisons spanning several providers, use the ai-models specialist or the family skills for each candidate. Do not rank providers from unlike adoption proxies or isolated benchmark results.

## Official Vendor Sources
Cite and fetch only these domains for Gemini; anything else needs owner vetting.
- Vendor: Google
- Domains: `ai.google.dev`, `cloud.google.com`, `docs.cloud.google.com`, `aistudio.google.com`, `github.com/google-gemini`, `github.com/googleapis`
- Key pages: https://ai.google.dev/gemini-api/docs/zdr, https://docs.cloud.google.com/vertex-ai/generative-ai/docs/vertex-ai-zero-data-retention, https://docs.cloud.google.com/docs/security/encryption-in-transit, https://ai.google.dev/gemini-api/docs/models.md

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Gemini is served from googleapis.com hosts (Gemini API `generativelanguage.googleapis.com`, Vertex AI `aiplatform.googleapis.com`), and Google states googleapis.com endpoints offer hybrid ML-KEM key exchange; the client decides whether it is used.

- Always confirm from the deployment host: `openssl s_client -connect generativelanguage.googleapis.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
- Always run the client SDK on a runtime that offers the hybrid group (Python linked to OpenSSL 3.5+, Node 22.20+, Go 1.24+ with go.mod `go 1.24`+); a PQ-capable server cannot negotiate a group the client never sends.
- Never conclude Gemini traffic is PQ from the server statement alone; proxies, TLS-inspecting egress gateways, and older OpenSSL in containers silently downgrade to classical.

Sources: https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent); https://docs.cloud.google.com/docs/security/encryption-in-transit (verified 2026-12-05); https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

The selected model references carry canonical catalog facts, limitations, adoption evidence, source URLs, and retrieval date. They are the starting point for changing a model choice.

- [Gemini Helium](references/versions/gemini-helium.md)
- [Gemini 4 Carbon](references/versions/gemini-4-carbon.md)
- [Gemini 4 Neon](references/versions/gemini-4-neon.md)
- [Gemini Transcribe 1](references/versions/gemini-transcribe-1.md)
- [Gemini 4 Hydrogen](references/versions/gemini-4-hydrogen.md)
- [Gemini 4 Live](references/versions/gemini-4-live.md)
- [Gemini 4 Argon](references/versions/gemini-4-argon.md)
- [Gemini 3.8 Flash](references/versions/gemini-3-8-flash.md)
- [Gemini 3.5 Flash-Lite](references/versions/gemini-3-5-flash-lite.md)
- [Gemini 3.8 Live](references/versions/gemini-3-8-live.md)
- [Gemini 3.5 Transcribe](references/versions/gemini-3-5-transcribe.md)
- [Gemini model catalog](https://ai.google.dev/gemini-api/docs/models.md) (redirects to https://aistudio.google.com/docs/models)
- [Gemini lifecycle](https://aistudio.google.com/docs/deprecations)
- [Gemini changelog](https://aistudio.google.com/docs/changelog)
- [Gemini API pricing](https://aistudio.google.com/docs/pricing)
- [Latest-model guide](https://aistudio.google.com/docs/latest-model)

Fetched: 2026-10-16
Re-verified 2026-12-14: https://aistudio.google.com/docs/models/gemini-4-carbon, https://aistudio.google.com/docs/models/gemini-4-hydrogen, https://aistudio.google.com/docs/models/gemini-4-neon, https://aistudio.google.com/docs/models/gemini-4-live, https://aistudio.google.com/docs/models/gemini-4-argon, https://aistudio.google.com/docs/models/gemini-3.8-flash, https://aistudio.google.com/docs/models/gemini-3.5-flash-lite, https://aistudio.google.com/docs/models/gemini-3.8-live, https://aistudio.google.com/docs/models/gemini-3.5-transcribe, https://aistudio.google.com/docs/changelog, https://aistudio.google.com/docs/deprecations. Also re-fetched: https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/latest-model, https://aistudio.google.com/docs/pricing (first 100K characters). Vertex AI statements come from the 2026-12-14 corpus (research/ai-refresh-2026-12/google.md), not re-fetched.
Re-verified 2026-12-25: https://aistudio.google.com/docs/latest-model, https://aistudio.google.com/docs/models/gemini-transcribe-1, https://aistudio.google.com/docs/whats-new-gemini-4-carbon (the new hosts of the ai.google.dev pages), https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb, https://github.com/google-gemini/cookbook/blob/main/README.md, https://github.com/googleapis/python-genai/blob/main/CHANGELOG.md. The models, changelog, deprecations and pricing pages returned copies dated before 2026-12-15, so lifecycle and price statements resting only on them were not re-verified.

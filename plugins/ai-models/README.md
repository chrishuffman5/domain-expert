# AI Models

**As of 2026-12-14 (every family re-verified against official sources on 2026-12-14; two ByteDance Seed rows keep their 2026-10-16 retrieval because the BytePlus pages did not render).** This is a curated, popularity-weighted catalog of 88 distinct model identities, not a claim to rank the exact global top 88. The catalog distinguishes provider-reported usage, platform traffic, downloads and weaker ecosystem proxies; missing comparable evidence stays marked unknown.

Use the family skills for model identity, capabilities, tradeoffs, versions and suitability. Use the existing `ai` plugin for API/SDK calls, agent harnesses, cloud or aggregator routing, training, and eval infrastructure. If the `ai-models` plugin is unavailable, `ai` has only its narrower Anthropic/OpenAI/Google tier references and Jev integration guidance.

## Installation and maintenance

```text
/plugin install ai-models@domain-expert
```

From the repository root, validate the catalog and its regression cases:

```bash
python plugins/ai-models/scripts/validate_catalog.py
python plugins/ai-models/scripts/test_validate_catalog.py
claude plugin validate .
claude plugin validate ./plugins/ai-models
```

Refresh model facts from the linked official sources before changing the catalog. Preserve distinct model identities, scoped adoption evidence, and explicit unknowns; update the model reference, family routing and trigger cases together. Recalculate repository skill counts from directories rather than adding model rows to the skill total.

## Catalog

Adoption evidence is explicitly classified per entry as observed usage, a proxy, or unknown. See `selection-methodology.md` for counts and limits.

Rows are grouped by family. The catalog ID is the exact identity recorded for each entry; it can be a callable provider model ID, a checkpoint repository ID, or a release name. `identity_kind` and `callable_id` distinguish the catalog identity from a universal API identifier. Providers may expose multiple deployment/profile forms, which the family reference explains. Adoption notes retain the signal scope and should not be compared across unlike counters.

### amazon-nova

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Amazon Nova 2 Lite | `us.amazon.nova-2-lite-v1:0` | general | active | Unknown | [details](skills/amazon-nova/references/versions/us-amazon-nova-2-lite-v1-0.md) |
| Amazon Nova 2 Sonic | `us.amazon.nova-2-sonic-v1:0` | multimodal | active | Unknown | [details](skills/amazon-nova/references/versions/us-amazon-nova-2-sonic-v1-0.md) |
| Amazon Ergo-1.0 | `us.amazon.ergo-1.0` | code | active | Hugging Face card: 51,784 downloads last month, 3.15k likes, 21 finetunes, 37 quantizations (two weeks after launch). | [details](skills/amazon-nova/references/versions/us-amazon-ergo-1-0.md) |

### claude

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Claude Opus 5.5 | `claude-opus-5-5` | ['frontier', 'general', 'coding', 'agentic'] | active (latest Opus tier) | Unknown; no comparable public usage/adoption metric inspected | [details](skills/claude/references/versions/claude-opus-5-5.md) |
| Claude Sonnet 5.5 | `claude-sonnet-5-5` | ['general', 'coding', 'agentic'] | active (latest Sonnet tier) | Unknown; no comparable public usage/adoption metric inspected | [details](skills/claude/references/versions/claude-sonnet-5-5.md) |
| Claude Haiku 5.5 | `claude-haiku-5-5` | ['general', 'low-latency', 'classification'] | active (latest Haiku tier) | Unknown; no comparable public usage/adoption metric inspected | [details](skills/claude/references/versions/claude-haiku-5-5.md) |
| Claude Fable 5.2 | `claude-fable-5-2` | ['reasoning', 'agentic', 'coding'] | active (latest) | Unknown; no comparable public usage/adoption metric inspected (released 2026-11-09) | [details](skills/claude/references/versions/claude-fable-5-2.md) |
| Claude Fable 5.1 | `claude-fable-5-1` | ['reasoning', 'agentic', 'coding'] | active (superseded by claude-fable-5-2 on 2026-11-09; retirement not sooner than 2027-09-01) | Unknown; no comparable public usage/adoption metric inspected | [details](skills/claude/references/versions/claude-fable-5-1.md) |

### cohere-command

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Cohere Command A+ | `command-a-plus-05-2026` | frontier | active | Hugging Face W4A4 card: 5,858 downloads last month, 253 likes. | [details](skills/cohere-command/references/versions/command-a-plus-05-2026.md) |
| Cohere Command A Reasoning | `command-a-reasoning-08-2025` | reasoning | active | Unknown | [details](skills/cohere-command/references/versions/command-a-reasoning-08-2025.md) |
| Cohere Command A Vision | `command-a-vision-07-2025` | multimodal | active | Unknown | [details](skills/cohere-command/references/versions/command-a-vision-07-2025.md) |

### deepseek

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| DeepSeek-V4.1-Flash | `deepseek-flash` | reasoning | Current hosted API model (resolves to DeepSeek-V4.1-Flash-1017); legacy deepseek-v4-flash and deepseek-v4-flash-vision-exp names route to it. No V4.2/V5 listed as of 2026-12-14. | Observed platform usage: OpenRouter ranked DeepSeek V4.1 Flash first in the displayed tokens-processed table with 40.5T tokens and +37%; usage data was through 2026-10-13. The selected current API ID aliases to this release per DeepSeek docs. | [details](skills/deepseek/references/versions/deepseek-flash.md) |
| DeepSeek-V4-Pro-0813 | `deepseek-v4-pro` | reasoning | Current hosted API model. | Official HF card showed 887 likes and 40,146 downloads last month when inspected; platform engagement/distribution proxy. No comparable hosted usage figure found. | [details](skills/deepseek/references/versions/deepseek-v4-pro.md) |
| DeepSeek-R1 | `DeepSeek-R1` | open-weight | Open weights remain downloadable and self-hostable; not in the current DeepSeek API model list (list-models shows only deepseek-flash and deepseek-v4-pro). Superseded by V4 hosted models. | Official Hugging Face card showed about 13.7k likes and roughly 2.08M downloads in the last month when inspected (the earlier snapshot recorded 14.4k likes; the figure is not directly comparable across fetch methods); platform engagement/distribution proxy, not production usage. | [details](skills/deepseek/references/versions/deepseek-r1.md) |

### gemini

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Gemini 4 Argon | `gemini-4-argon` | ['frontier', 'reasoning', 'coding', 'agentic'] | deprecated (effective 2026-12-15 requests route to gemini-4-carbon at Carbon rates; not selectable in AI Studio) | New release; public usage metric unknown | [details](skills/gemini/references/versions/gemini-4-argon.md) |
| Gemini 3.8 Flash | `gemini-3.8-flash` | ['general', 'coding', 'agentic', 'multimodal'] | stable | Provider labels stable; comparable usage/adoption metric unknown | [details](skills/gemini/references/versions/gemini-3-8-flash.md) |
| Gemini 3.5 Flash-Lite | `gemini-3.5-flash-lite` | ['low-cost', 'high-volume', 'agentic'] | stable | Unknown; no comparable public usage/adoption metric inspected | [details](skills/gemini/references/versions/gemini-3-5-flash-lite.md) |
| Gemini 3.8 Live | `gemini-3.8-live` | ['audio', 'real-time', 'voice-agent'] | stable (superseded by gemini-4-live on 2026-12-02; not marked deprecated, no shutdown date) | Unknown; no comparable public usage/adoption metric inspected | [details](skills/gemini/references/versions/gemini-3-8-live.md) |
| Gemini 3.5 Transcribe | `gemini-3.5-transcribe` | ['audio', 'speech-to-text'] | stable (superseded by gemini-transcribe-1 on 2026-12-10; not marked deprecated, no shutdown date) | Unknown; no comparable public usage/adoption metric inspected | [details](skills/gemini/references/versions/gemini-3-5-transcribe.md) |
| Gemini 4 Carbon | `gemini-4-carbon` | ['frontier', 'reasoning', 'coding', 'agentic'] | stable (GA; Google's "most capable reasoning model"; reroute target of gemini-4-argon from 2026-12-15) | New release; public usage metric unknown | [details](skills/gemini/references/versions/gemini-4-carbon.md) |
| Gemini 4 Hydrogen | `gemini-4-hydrogen` | ['general', 'coding', 'agentic', 'cost-efficient'] | stable (GA; free tier available; "start with" model on the latest-model page) | New release; public usage metric unknown | [details](skills/gemini/references/versions/gemini-4-hydrogen.md) |
| Gemini 4 Live | `gemini-4-live` | ['audio', 'real-time', 'voice-agent'] | stable (released 2026-12-02; replaces gemini-3.8-live and gemini-3.8-live-extended-thinking) | New release; public usage metric unknown | [details](skills/gemini/references/versions/gemini-4-live.md) |

### gemma

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Gemma 3 12B IT | `google/gemma-3-12b-it` | open-weight, general, multimodal, local | available; gated; usage terms apply; prior generation (Gemma 4 released 2026-03-31) | Hugging Face card showed 321,158 downloads last month and 955 likes (HF-defined window, not unique users) | [details](skills/gemma/references/versions/gemma-3-12b-it.md) |
| Gemma 4 31B IT | `google/gemma-4-31B-it` | open-weight, general, reasoning, multimodal, coding | available; largest Gemma 4 dense checkpoint (Gemma 4 12B Unified added 2026-06-03) | Hugging Face card showed 5,157,190 downloads last month and 4.49k likes (HF-defined window, not unique users) | [details](skills/gemma/references/versions/gemma-4-31b-it.md) |
| Gemma 3 27B IT | `google/gemma-3-27b-it` | open-weight, general, multimodal | available; gated; usage terms apply; prior generation (Gemma 4 released 2026-03-31) | Hugging Face card showed 200,147 downloads last month and 2.09k likes (HF-defined window, not unique users) | [details](skills/gemma/references/versions/gemma-3-27b-it.md) |
| Gemma 3n E4B IT | `google/gemma-3n-E4B-it` | open-weight, multimodal, on-device | available; gated; usage terms apply; Gemma 3n launch version (Gemma 4 E4B released 2026-03-31) | Hugging Face card showed 12,353 downloads last month, 941 likes and 100 Spaces (HF-defined window, not unique users) | [details](skills/gemma/references/versions/gemma-3n-e4b-it.md) |
| Gemma 4 12B Unified IT | `google/gemma-4-12B-it` | open-weight, multimodal, reasoning, audio | available; Gemma 4 mid-size unified (encoder-free) checkpoint | Hugging Face card showed 1,378,473 downloads last month and 1.79k likes (HF-defined window, not unique users) | [details](skills/gemma/references/versions/gemma-4-12b-it.md) |
| Gemma 4 26B A4B IT | `google/gemma-4-26B-A4B-it` | open-weight, multimodal, reasoning, MoE | available; Gemma 4 mixture-of-experts checkpoint | Hugging Face card showed 3,308,002 downloads last month and 1.92k likes (HF-defined window, not unique users) | [details](skills/gemma/references/versions/gemma-4-26b-a4b-it.md) |
| Gemma 4 E4B IT | `google/gemma-4-E4B-it` | open-weight, multimodal, on-device, audio | available; Gemma 4 small on-device checkpoint (4.5B effective) | Hugging Face card showed 3,544,841 downloads last month and 2.09k likes (HF-defined window, not unique users) | [details](skills/gemma/references/versions/gemma-4-e4b-it.md) |

### glm

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| GLM-5.3 | `glm-5.3` | code | Previous flagship, superseded by GLM-5.4 (Z.ai overview now lists GLM-5.4 as 'Latest'); still served by Z.ai API, Coding Plan and Model Studio. Open-weight repo zai-org/GLM-5.3 exists. | Hugging Face repo zai-org/GLM-5.3 showed 2.6k likes and 584,755 downloads last month when inspected; platform engagement/distribution proxy, not production usage. | [details](skills/glm/references/versions/glm-5-3.md) |
| GLM-5.3-Flash | `glm-5.3-flash` | open-weight | Current open-weight multimodal Flash model ('Latest' on Z.ai overview alongside GLM-5.4); FlashX is a speed tier, not a separate base model. | Observed platform usage: OpenRouter ranked GLM 5.3 Flash third with 12.9T tokens (+26%), data through 2026-10-13 (earlier snapshot, not re-fetched). HF card also showed about 3.32k likes and 4.67M downloads last month on 2026-12-14. | [details](skills/glm/references/versions/glm-5-3-flash.md) |
| GLM-5.4 | `glm-5.4` | code | Current Z.ai flagship ('Latest' on the Z.ai model overview) with hosted API; available to all GLM Coding Plan users. Open weights not confirmed (no GLM-5.4 repo in the zai-org Hugging Face listing inspected). | Z.ai API, Coding Plan and Model Studio availability confirmed; no usage count or downloads found in inspected official sources. | [details](skills/glm/references/versions/glm-5-4.md) |

### gpt

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| GPT-6 Astra | `gpt-6-astra` | frontier | current (superseded by gpt-6.3-astra at a lower price; no deprecation listed; no longer on the OpenAI models index) | unknown | [details](skills/gpt/references/versions/gpt-6-astra.md) |
| GPT-6.1 Terra | `gpt-6.1-terra` | general | current | unknown | [details](skills/gpt/references/versions/gpt-6-1-terra.md) |
| GPT-6 Luna | `gpt-6-luna` | general | current | Observed platform usage: OpenRouter ranked GPT-6 Luna 7th in the displayed tokens-processed table with 7.1T tokens and +10%; usage data was through 2026-10-13. | [details](skills/gpt/references/versions/gpt-6-luna.md) |
| GPT-5.6 Sol | `gpt-5.6-sol` | frontier | current/api GA (promotional $4/$20 ended 2026-11-30; no longer on the models index) | unknown | [details](skills/gpt/references/versions/gpt-5-6-sol.md) |
| GPT-5.6 Terra | `gpt-5.6-terra` | general | current/api GA | unknown | [details](skills/gpt/references/versions/gpt-5-6-terra.md) |
| GPT-5.6 Luna | `gpt-5.6-luna` | general | current/api GA | Observed platform usage: OpenRouter ranked GPT-5.6 Luna 7th in the 30-day tokens-processed table with 25T tokens and -45%; newest bucket shown was 2026-10-13. | [details](skills/gpt/references/versions/gpt-5-6-luna.md) |
| GPT-5.5 | `gpt-5.5` | frontier | current/API (listed under More models; no deprecation) | unknown | [details](skills/gpt/references/versions/gpt-5-5.md) |
| GPT-5.5 Pro | `gpt-5.5-pro` | reasoning | current/API (listed under More models; no deprecation) | unknown | [details](skills/gpt/references/versions/gpt-5-5-pro.md) |
| GPT-5.4 | `gpt-5.4` | frontier | current/API (listed under More models; no deprecation) | unknown | [details](skills/gpt/references/versions/gpt-5-4.md) |
| GPT-5.4 Pro | `gpt-5.4-pro` | reasoning | current/API (listed under More models; no deprecation) | unknown | [details](skills/gpt/references/versions/gpt-5-4-pro.md) |
| GPT-6.3 Astra | `gpt-6.3-astra` | frontier | current (flagship; "Latest" on the OpenAI models index) | unknown | [details](skills/gpt/references/versions/gpt-6-3-astra.md) |
| GPT-6.2 Sol | `gpt-6.2-sol` | frontier | current (OpenAI's default starting point per its model-selection guide) | unknown | [details](skills/gpt/references/versions/gpt-6-2-sol.md) |

### gpt-oss

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| gpt-oss-120b | `gpt-oss-120b` | open-weight | released; weights available | Hugging Face downloads last month: 1,820,930; likes: 5.51k (as displayed on the model page, 2026-12-14) | [details](skills/gpt-oss/references/versions/gpt-oss-120b.md) |
| gpt-oss-20b | `gpt-oss-20b` | open-weight | released; weights available | Hugging Face downloads last month: 5,498,491; likes: 5.33k (as displayed on the model page, 2026-12-14) | [details](skills/gpt-oss/references/versions/gpt-oss-20b.md) |

### granite

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Granite 4.0 H Small | `ibm-granite/granite-4.0-h-small` | open-weight, general, enterprise, long-context | available; prior generation (Granite 4.2 released 2026-08-25) | Hugging Face card showed 23,592 downloads last month and 313 likes (HF-defined window, not unique users) | [details](skills/granite/references/versions/granite-4-0-h-small.md) |
| Granite 4.2 30B | `ibm-granite/granite-4.2-30b` | open-weight, reasoning, tool-use, enterprise, dense | available; current Granite language model generation (instruct/reasoning checkpoint) | Hugging Face card showed 27,866 downloads last month and 158 likes (HF-defined window, not unique users) | [details](skills/granite/references/versions/granite-4-2-30b.md) |
| Granite 4.2 8B | `ibm-granite/granite-4.2-8b` | open-weight, reasoning, tool-use, enterprise, dense | available; current Granite language model generation (instruct/reasoning checkpoint) | Hugging Face card showed 65,019 downloads last month and 138 likes (HF-defined window, not unique users) | [details](skills/granite/references/versions/granite-4-2-8b.md) |

### grok

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Grok 4.7 | `grok-4.7` | frontier | active | Unknown | [details](skills/grok/references/versions/grok-4-7.md) |
| Grok 4.3 | `grok-4.3` | general | active | Unknown | [details](skills/grok/references/versions/grok-4-3.md) |

### jev

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Jev 1.14 | `jev-1.14.0` | decision | Newest and current Jev release; per docs.typesafe.ai/models.md on 2026-11-13 and re-confirmed 2026-12-14 both `jev-latest` and `jev-preview` resolve to jev-1.14.0 (alias move date undocumented). jev-1.13.0 remains available; the vendor blog promises 60 days notice before it is deprecated. | unknown for comparable public usage volume; provider publishes qualitative enterprise and case-study statements but no inspected model-level API-call, token-volume, or active-customer telemetry. | [details](skills/jev/references/versions/jev-1-14-0.md) |

### kimi

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Kimi K3 | `kimi-k3` | frontier | Superseded by kimi-k3.1-pro (docs call K3 the previous-generation flagship); still listed as current/served in the Kimi model list; hosted API and open weights. | Official Hugging Face page showed 11.7k likes and 187 community discussions when inspected; these are platform engagement proxies, not downloads or production usage. | [details](skills/kimi/references/versions/kimi-k3.md) |
| Kimi K2.7 Code | `kimi-k2.7-code` | code | Deprecated (restricted): not available to users registered after 2026-10-31 (docs say users registered before November 1 can continue); Moonshot plans to retire all K2-series models by the end of December 2026. High-speed variant kimi-k2.7-code-highspeed carries the same restriction. | Official model catalog confirms current support; no measured usage signal found. | [details](skills/kimi/references/versions/kimi-k2-7-code.md) |
| Kimi K3.1 Pro | `kimi-k3.1-pro` | frontier | Current flagship (first model of the K3.1 series); hosted API and open weights on Hugging Face. A faster serving variant `kimi-k3.1-pro-highspeed` exists and is not counted as a separate identity. | Official Hugging Face page showed 2.2k likes and 162,313 downloads last month when inspected; distribution/engagement proxy, not production usage. | [details](skills/kimi/references/versions/kimi-k3-1-pro.md) |

### llama

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Llama 4 Scout Instruct | `meta-llama/Llama-4-Scout-17B-16E-Instruct` | open-weight, general, multimodal, long-context | available; gated download; no newer Llama release found (Meta developer model list shows the Muse family and no Llama models) | Hugging Face card showed 103,505 downloads last month and 1.41k likes (HF-defined window, not unique users) | [details](skills/llama/references/versions/llama-4-scout-17b-16e-instruct.md) |
| Llama 4 Maverick Instruct | `meta-llama/Llama-4-Maverick-17B-128E-Instruct` | open-weight, general, multimodal | available; gated download; no newer Llama release found (Meta developer model list shows the Muse family and no Llama models) | Hugging Face card showed 21,604 downloads last month and 536 likes (HF-defined window, not unique users) | [details](skills/llama/references/versions/llama-4-maverick-17b-128e-instruct.md) |
| Llama 3.3 70B Instruct | `meta-llama/Llama-3.3-70B-Instruct` | open-weight, general | available; gated download; prior-generation, still widely used; no newer Llama release found | Hugging Face card showed 367,103 downloads last month and about 3.2k likes (HF-defined window, not unique users) | [details](skills/llama/references/versions/llama-3-3-70b-instruct.md) |
| Muse Spark Open 816B A42B | `meta-models/Muse-Spark-Open-816B-A42B` | open-weight, general, multimodal, reasoning, agentic | available; gated download; Meta current open-weight flagship (Muse family, not branded Llama) | Hugging Face card showed 9,425 downloads last month and 766 likes (the NVFP4 sibling repo listed 218,850 downloads via the HF API); HF-defined windows, not unique users | [details](skills/llama/references/versions/muse-spark-open-816b-a42b.md) |
| Muse Glimmer 30B | `meta-models/Muse-Glimmer-30B` | open-weight, multimodal, small-model, on-device, agentic | available; open weights (Apache 2.0), distilled from Muse Spark; self-hosted only | Hugging Face card showed 158,178 downloads last month and 2.16k likes (GGUF sibling 153,360); HF-defined window, not unique users | [details](skills/llama/references/versions/muse-glimmer-30b.md) |

### minimax

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| MiniMax-M3 | `MiniMax-M3` | frontier | Legacy: marked 'Legacy' on the MiniMax model overview, superseded by MiniMax-M4 and cheaper M3.1-Flash; hosted API and open weights still available. | Official Hugging Face page showed 1.33k likes and 395,252 downloads last month when inspected; distribution proxy, not unique users. | [details](skills/minimax/references/versions/minimax-m3.md) |
| MiniMax-M4 | `MiniMax-M4` | frontier | Current flagship of the M-series, listed as 'Current flagship' on the MiniMax model overview; hosted API. Open weights announced but not yet published as of 2026-12-14 (GitHub README: 'We will release the weights soon'; Hugging Face repo returned 401). `MiniMax-M4-Highspeed` is a serving variant, not counted separately. | No measured usage found; announcement coverage and the GitHub repo exist but no download or traffic counter was inspected. | [details](skills/minimax/references/versions/minimax-m4.md) |
| MiniMax-M3.1-Flash | `MiniMax-M3.1-Flash` | efficient | Current efficiency tier on the MiniMax model overview; hosted API and open weights on Hugging Face. | Official Hugging Face page showed 593 likes and about 135,784 downloads last month when inspected; distribution proxy, not unique users. | [details](skills/minimax/references/versions/minimax-m3-1-flash.md) |

### mistral

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Mistral Large 3 675B Instruct 2512 | `mistralai/Mistral-Large-3-675B-Instruct-2512` | open-weight, general, multimodal, frontier | deprecated on Mistral API since 2026-10-31 (replacement: Mistral Large 4); retirement 2027-04-30 per Mistral models overview; open weights remain on Hugging Face | Hugging Face card showed 3,463 downloads last month and 253 likes (HF-defined window, not unique users) | [details](skills/mistral/references/versions/mistral-large-3-675b-instruct-2512.md) |
| Ministral 3 14B Instruct 2512 | `mistralai/Ministral-3-14B-Instruct-2512` | open-weight, general, multimodal, edge-to-cloud | available (GA on Mistral API; open weights) | Official HF card shows an active community and distribution; exact download count was not exposed in inspected result | [details](skills/mistral/references/versions/ministral-3-14b-instruct-2512.md) |
| Mistral Small 4 119B A6B | `mistralai/Mistral-Small-4-119B-2603` | open-weight, general, reasoning, code, multimodal | available (GA on Mistral API); open-weight hybrid model; Mistral Large 4 is the larger current flagship | Official Mistral HF collection showed 74.9K downloads and 452 likes on the main checkpoint listing at retrieval; download window is HF-defined and not unique users | [details](skills/mistral/references/versions/mistral-small-4-119b-2603.md) |
| Mistral Large 4 1T A52B | `mistralai/Mistral-Large-4-1T-A52B` | open-weight, general, reasoning, code, multimodal, agentic, flagship | available; current Mistral flagship (GA on Mistral API as mistral-large-4, v26.10); open weights under Mistral Ecosystem Open-Weight License | Hugging Face card showed 331,422 downloads last month and 1.69k likes; HF-defined window, not unique users | [details](skills/mistral/references/versions/mistral-large-4-1t-a52b.md) |

### nemotron

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Nemotron 3 Nano 30B A3B NVFP4 | `nvidia/NVIDIA-Nemotron-3-Nano-30B-A3B-NVFP4` | open-weight, reasoning, agentic, small-MoE | available; prior-generation Nano tier (Nemotron 3.5 Lightning 30B A3B released 2026-08-11) | Hugging Face card showed 675,754 downloads last month and 181 likes (HF-defined window, not unique users) | [details](skills/nemotron/references/versions/nvidia-nemotron-3-nano-30b-a3b-nvfp4.md) |
| Nemotron 3.5 Lightning 30B A3B NVFP4 | `nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4` | open-weight, reasoning, agentic, small-MoE | available; current Nemotron 3.5 Lightning tier | Hugging Face card showed 495 likes; the HF API listed 696,204 downloads for the repo (HF-defined window, not unique users) | [details](skills/nemotron/references/versions/nvidia-nemotron-3-5-lightning-30b-a3b-nvfp4.md) |
| Nemotron 3.5 Super VL 120B A12B NVFP4 | `nvidia/NVIDIA-Nemotron-3.5-Super-VL-120B-A12B-NVFP4` | open-weight, multimodal, reasoning, agentic, MoE | available; current Nemotron 3.5 Super tier | Hugging Face card showed 334 likes; the HF API listed 105,505 downloads for the repo (HF-defined window, not unique users) | [details](skills/nemotron/references/versions/nvidia-nemotron-3-5-super-vl-120b-a12b-nvfp4.md) |

### perplexity-decider

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Perplexity Decider 27B | `pplx-decider-v1.1-27b` | decision | superseded | Observed platform usage: OpenRouter listed Decider V1.1 27B among new/trending models with 184B tokens processed; newest bucket shown was 2026-10-13. This is an early signal, not broad adoption. | [details](skills/perplexity-decider/references/versions/pplx-decider-v1-1-27b.md) |
| Perplexity Decider v1.3 (27B) | `pplx-decider-v1.3` | decision | active | Hugging Face: 5,480 downloads last month, 90 likes (2026-12-14). No OpenRouter token volume stated for this version. | [details](skills/perplexity-decider/references/versions/pplx-decider-v1-3.md) |
| Perplexity Decider Flash v1.3 (4B) | `pplx-decider-flash-v1.3` | decision | active | Hugging Face: 8,871 downloads last month, 86 likes (2026-12-14). No OpenRouter token volume stated for this version. | [details](skills/perplexity-decider/references/versions/pplx-decider-flash-v1-3.md) |

### phi

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Phi-4 | `microsoft/phi-4` | open-weight, general, reasoning, small | available | Hugging Face card showed about 225,248 downloads last month and about 2.34k likes (HF-defined window, not unique users) | [details](skills/phi/references/versions/phi-4.md) |
| Phi-4 Multimodal Instruct | `microsoft/Phi-4-multimodal-instruct` | open-weight, multimodal, small | available | Hugging Face card showed 77,729 downloads last month and 1.62k likes (HF-defined window, not unique users) | [details](skills/phi/references/versions/phi-4-multimodal-instruct.md) |
| Phi-4 Reasoning Vision 15B | `microsoft/Phi-4-reasoning-vision-15B` | open-weight, multimodal, reasoning, computer-use | available; newest Phi-branded general checkpoint found (no Phi-5 on official sources) | Hugging Face card showed 11,419 downloads last month and 182 likes (HF-defined window, not unique users) | [details](skills/phi/references/versions/phi-4-reasoning-vision-15b.md) |

### qwen

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Qwen3.8-Max | `qwen3.8-max` | frontier | Superseded by qwen4-max; still served and documented in Model Studio, listed under 'Older models' (no longer first recommendation, not marked retired). | Official API and model catalog list the exact ID; no usage telemetry found. Availability is not a popularity metric. | [details](skills/qwen/references/versions/qwen3-8-max.md) |
| Qwen3.8-Flash | `qwen3.8-flash` | general | Current Model Studio hosted model; the text-generation page recommends it as the 'Prioritize cost' tier alongside qwen4-max (quality) and qwen3.7-plus (balanced). No qwen4 Flash/Plus exists in the inspected catalog. | Official API availability confirmed; no usage count or comparative adoption statistic found. | [details](skills/qwen/references/versions/qwen3-8-flash.md) |
| Qwen3.8-27B | `Qwen/Qwen3.8-27B` | open-weight | Previous-generation open-weight release (Qwen3.8 generation); Qwen4-35B-A3B is the newer open checkpoint. Model Studio pricing still lists qwen3.8-27b; the HF card was not updated to mention Qwen4. | Official Hugging Face card showed 21.5k likes and 4,042,138 downloads in the last month when inspected; platform engagement/distribution proxy, not production usage. | [details](skills/qwen/references/versions/qwen3-8-27b.md) |
| Qwen4-Max | `qwen4-max` | frontier | Current Alibaba Cloud Model Studio flagship hosted model ('Prioritize quality' tier). qwen4-max-preview (2026-11-11) was retired 2026-11-25 and its ID now routes to qwen4-max at the standard rate. | Official API and model catalog list the exact ID; no usage telemetry found. Availability is not a popularity metric. | [details](skills/qwen/references/versions/qwen4-max.md) |
| Qwen4-35B-A3B | `Qwen/Qwen4-35B-A3B` | open-weight | Current open-weight Qwen4 release (Hugging Face, ModelScope) and hosted in Model Studio as qwen4-35b-a3b. Official FP8 variant Qwen/Qwen4-35B-A3B-FP8 exists. Model Studio describes it as the open-source version of the flagship series. | Official Hugging Face card showed 9,393 likes and 290,818 downloads in the last month when inspected (HF API); platform engagement/distribution proxy, not production usage. | [details](skills/qwen/references/versions/qwen4-35b-a3b.md) |

### seed

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| Doubao Seed 2.1 Pro | `doubao-seed-2-1-pro-260628` | general | Superseded by doubao-seed-2-1-pro-260915 in the Volcano Engine catalog (listed under 'More models'); still listed with 256K context. | Officially launched on Doubao and TRAE with API availability; distribution signal only, no usage counts published on inspected pages. | [details](skills/seed/references/versions/doubao-seed-2-1-pro-260628.md) |
| Dola Seed 2.1 Turbo (Seed2.1 Turbo) | `dola-seed-2-1-turbo-260628` | general | Current hosted Turbo tier in the Seed2.1 family. | Launch/distribution: the Seed2.1 released model family; usage/download counts not found. | [details](skills/seed/references/versions/dola-seed-2-1-turbo-260628.md) |
| Seed-OSS-36B-Instruct | `ByteDance-Seed/Seed-OSS-36B-Instruct` | open-weight | Official weights and model card remain downloadable; current hosted API status not established. | Official Hugging Face page showed 506 likes and 34 community discussions ; engagement proxy, not download or production-usage count. | [details](skills/seed/references/versions/seed-oss-36b-instruct.md) |
| Doubao Seed 2.1 Pro (260915) | `doubao-seed-2-1-pro-260915` | general | Current: listed as a recommended text model in the Volcano Engine ModelArk catalog, superseding doubao-seed-2-1-pro-260628 (now under 'More models'). | Listed as recommended in the official Volcano Engine catalog; no usage counts published. | [details](skills/seed/references/versions/doubao-seed-2-1-pro-260915.md) |

### tabicl

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| TabICLv2 | `TabICLv2` | predictive-tabular | current; v2.2.1 is the latest release (PyPI 2026-12-04); no TabICLv3 found | Official repository showed about 1.5k GitHub stars on 2026-12-14; official Hugging Face model card states downloads are not tracked | [details](skills/tabicl/references/versions/tabiclv2.md) |

### tabpfn

| Model | Catalog ID | Role | Status | Adoption evidence | Family reference |
|---|---|---|---|---|---|
| TabPFN-3.5 | `TabPFN-3.5` | predictive-tabular | superseded on the hosted API by TabPFN-4 (report 2026-11-19); still the default of the local open-weights `tabpfn` package (10.3.0) and the only published open weights | proxy: Prior Labs homepage displayed about 9K GitHub stars and about 5M downloads (per pepy.tech); GitHub repo page 8.6k stars. | [details](skills/tabpfn/references/versions/tabpfn-3-5.md) |
| TabPFN-4 | `TabPFN-4` | predictive-tabular | newest TabPFN generation and hosted-API default (report 2026-11-19); API-only at launch, open weights and private cloud announced as coming soon | proxy: Prior Labs homepage displayed about 9K GitHub stars and about 5M downloads (per pepy.tech); family-level, not TabPFN-4 specific. | [details](skills/tabpfn/references/versions/tabpfn-4.md) |

## Selection method and limits

Selection is use-first where comparable public evidence exists, then uses dated distribution/interest proxies, and finally applies current-availability and distinct-capability coverage where telemetry is unknown. The snapshot has 5 observed platform-usage entries, 19 proxy-supported entries, and 39 entries with unknown comparable public use; no global rank is claimed. Every row records its evidence class and selection rationale. Unknown-use entries were retained only for current distinct provider tiers/capabilities or explicit specialist coverage, not because their popularity was demonstrated. No single numeric score combines provider usage, router tokens, repository downloads, stars, likes, or integration counts because these have different scopes and denominators.

For each candidate, researchers inspected official model documentation/cards and recorded canonical ID, release/status, capabilities, context/output limits, pricing, availability, license, limitations, dated source URLs and retrieval date. Where a first-party or transparent platform measure was available, the record includes its unit, window and scope. Open-weight downloads and repository counters are distribution or interest proxies, not active users. Unknown means no comparable model-level signal was found in the inspected sources; it does not mean zero use.

OpenRouter publishes public token-volume rankings for traffic routed through its service only. Its tables exclude private traffic and direct-provider calls; token volume is not users, spend, task preference, quality or accuracy. Hugging Face downloads are repository distribution requests, can include automated/repeated fetches and are not unique active deployments. These measurements are useful within their own scopes only.

The 88 entries are deduplicated across aliases, API routes/profiles, quantizations and mirrors of the same weights. Distinct model releases/tiers remain separate catalog rows when the underlying identity materially differs. Decision-oriented models are not treated as general chat models: Jev returns typed semantic judgments; Perplexity Decider returns structured probabilities; TabPFN and TabICL are predictive tabular models. They answer different problem shapes.

Limitations: public model-level usage is unavailable for many vendors; API model lists and rates change quickly; availability can vary by region/account/contract; some model references contain carefully labeled unknowns; and this curation does not cover every active model. Recheck the cited provider source before selecting an ID or budget for production.

### Method sources

- [OpenRouter model rankings and scope](https://openrouter.ai/rankings?benchmark=intelligence)
- [OpenRouter daily token totals dataset API](https://openrouter.ai/docs/api/api-reference/datasets/daily-token-totals-for-top-50-models)
- [Hugging Face model download statistics](https://huggingface.co/docs/hub/models-download-stats)
- [Hugging Face publisher analytics](https://huggingface.co/docs/hub/publisher-analytics)
- Provider-specific official sources are recorded in each family reference and the machine-readable `catalog.json`.

Fetched: 2026-10-16 UTC.
Re-verified 2026-12-14: per-row sources are listed in `catalog.json` and each family reference.

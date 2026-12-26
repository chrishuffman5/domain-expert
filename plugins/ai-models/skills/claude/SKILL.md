---
name: claude
description: "Select among Anthropic Claude model identities by workload, reasoning depth, latency, token budget, lifecycle, and access. Use for Claude Fable 5.2, Opus 5.6, Sonnet 5.6, Haiku 5.5, and older 5.x model suitability, version tradeoffs, lifecycle and deprecations, limited-access Mythos models, and per-cloud Claude model IDs. Do NOT use for model APIs, SDKs, agents/harnesses, routing, training, or evaluation infrastructure; use `ai`. Do NOT use for Gemini or any other provider family; use its family skill."
license: MIT
---

# Claude model selection

Prices checked (this file, unless noted) 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

This skill covers Claude model identity and suitability. It helps choose a Claude family member, distinguish provider model IDs and versions, and reason about capability, context, cost, and lifecycle. It does not teach API implementation.

Claude is a family, not a single interchangeable endpoint. The catalog has seven selected identities. Current: Fable 5.2 (2026-11-09), Opus 5.6 and Sonnet 5.6 (both 2026-12-21), and Haiku 5.5. Superseded but still Active: Opus 5.5, Sonnet 5.5 and Fable 5.1. Limited-access models such as Mythos 5.2 have no catalog rows; see the limited-access section. Their release status, API ID, context, prices, limitations, and source links are in the linked reference files. Check a reference before relying on a volatile number.

## Do NOT use
> Source: https://platform.claude.com/docs/en/models/overview


- Do NOT use this skill for Anthropic Messages API mechanics, SDK selection, request/response schemas, authentication, streaming code, or error handling; use the `ai` plugin.
- Do NOT use it to build or configure agent harnesses, tools, MCP servers, memory, orchestration, or computer-use integrations; use the `ai` plugin.
- Do NOT use it for model-provider routing, gateways, load balancing, failover, cloud inference configuration, or deployment endpoints; use the `ai` plugin.
- Do NOT use it to design training, fine-tuning, benchmark, red-team, or evaluation infrastructure; use the `ai` plugin.
- Do NOT use it to choose Gemini, OpenAI, open-weight, or decision-model families; route to their family skill.
- Do NOT treat `ai:jev` as a generative Claude model-selection request. For typed semantic decision output, use the Jev family skill; for Jev API integration, use `ai`.

## Route by task shape
> Source: https://platform.claude.com/docs/en/models/overview


| Workload | First candidate | Compare against | Why |
|---|---|---|---|
| General knowledge work or coding | Claude Opus 5.6 | Sonnet 5.6 | Anthropic's models overview (2026-12-25) says to start with Opus 5.6 for most workloads; Sonnet trades some headroom for speed and lower token price. |
| High-throughput classification, routing, extraction | Claude Haiku 5.5 | Sonnet 5.6 | Haiku is the low-cost, latency-sensitive tier; measure quality on representative examples. |
| Long-running coding agent or knowledge workflow | Claude Opus 5.6 | Fable 5.2 | Start with Opus; move to the more expensive Fable only if evaluation at higher Opus effort falls short. |
| Demanding multistep reasoning or research | Claude Fable 5.2 | Opus 5.6 | Fable is positioned for harder reasoning and long-horizon work; compare quality gain against latency and cost. |
| Existing workload validated on Fable 5.1 | Claude Fable 5.2 | Fable 5.1 | Fable 5.2 is cheaper ($8/$40 vs $10/$50) and newer; re-run the workload because thinking-block, tool-choice and computer-use behavior changed. |
| Zero data retention, or Bedrock in the EU, Japan or Australia | Opus 5.5 or Sonnet 5.5 | Haiku 5.5 | Opus 5.6 requires 30-day retention unless eligible, and neither 5.6 model has those Bedrock profiles. |
| Budget-constrained task with quality tolerance | Haiku 5.5 | Sonnet 5.6 | Validate the failure cost; the cheapest model is unsuitable when errors have expensive consequences. |
| Multi-modal document work | Opus 5.6 or Sonnet 5.6 | Haiku 5.5 | All listed models support text/image input; compare extraction accuracy and context usage on the actual document set. |

These are starting points, not a leaderboard. The catalog contains no comparable public usage metric for these models. Provider recommendation labels describe intended fit, not independent performance evidence.

## Choosing a model deliberately
> Source: https://platform.claude.com/docs/en/models/overview


Start by describing the output and the cost of error. A quick route/classify task and a long-horizon software change have different failure modes. Do not choose by tier label alone.

1. State whether the task needs text only, image understanding, tools, long context, or extended reasoning.
2. Estimate input and output token volume using the serving platform’s tokenizer and the real prompt shape.
3. Decide the acceptable latency and the consequence of an incorrect answer.
4. Choose the least costly candidate that meets those needs in representative task checks.
5. Compare a stronger alternative on examples where the baseline failed, not only on easy cases.
6. Record the exact model ID, serving platform, status check date, and relevant price tier with the decision.
7. Revisit the choice after a model release, a material prompt change, or a change in workload mix.

Prefer a small paired evaluation over assumptions based on general benchmarks. Include routine cases, edge cases, ambiguous inputs, long inputs, and cases where the correct response is to abstain or ask for more information. Score task correctness separately from style, response time, and token consumption.

A larger model may reduce retries or downstream review, but this is workload-dependent. A smaller model may be cheaper per token while producing longer answers, requiring more tool calls, or causing additional human review. Compare total task cost, not just a single input-token rate.

When tasks vary substantially, use a clear rule for splitting them before calling a model: easy/high-volume work can use Haiku, while uncertain or high-impact cases can go to Sonnet or Opus after an application-level check. This is a selection pattern; implementing router logic belongs in `ai`.

Avoid routing based only on prompt length. A short question may require difficult reasoning. A long repetitive document may need careful extraction but not deeper reasoning. Evaluate both semantic difficulty and context size.

## Claude tier guidance
> Source: https://platform.claude.com/docs/en/models/overview


### Opus 5.6
> Source: https://platform.claude.com/docs/en/models/opus-5-6/overview

Choose Opus 5.6 (`claude-opus-5-6`, released 2026-12-21) for long-running agentic coding and knowledge work. It is Anthropic's documented first choice for most workloads: 1M context, 128K output, $4 input / $20 output per million tokens, cache read $0.20. Adaptive thinking is always on and `effort` (default `medium`) controls its depth.

Check two things before choosing it over Opus 5.5:

- **Retention:** it requires 30-day data retention unless the organization is eligible for zero data retention on this model. Unqualified requests fail.
- **Platform:** Bedrock offers only `global.` and `us.` profiles, Foundry only the Anthropic-hosted option, and fast mode exists only on Google Cloud.

Editing the system prompt, tools or earlier turns while replaying thinking blocks now returns an error by default, and its thinking blocks cannot be read by other models. See the version reference for the full list of breaking changes.

### Opus 5.5 (superseded)
> Source: https://platform.claude.com/docs/en/models/opus-5-5/overview

Opus 5.5 stays Active at the same $4/$20 with retirement not sooner than 2027-09-22. Keep it when Opus 5.6's retention rule or platform limits rule it out, when fast mode ($8/$40) is needed on the Claude API or Foundry (`claude-opus-5-5-fast`), or when batch output above 128K is needed. Do not start new work on it otherwise.

### Sonnet 5.6
> Source: https://platform.claude.com/docs/en/models/sonnet-5-6/overview

Choose Sonnet 5.6 (`claude-sonnet-5-6`, released 2026-12-21) for well-scoped coding, agent and enterprise work where speed matters. It has 1M context, 128K output, $2 input / $10 output per million tokens and cache read $0.10. Anthropic positions it as its best combination of speed and intelligence.

Thinking is always on and cannot be disabled; use `low` effort instead. The default effort is `medium`, so set `high` explicitly for workloads that relied on Sonnet 5.5's default. Compare it with Opus 5.6 on the hard tail rather than assuming the tier name predicts your result.

### Sonnet 5.5 (superseded)
> Source: https://platform.claude.com/docs/en/models/sonnet-5-5/overview

Sonnet 5.5 stays Active at the same price with retirement not sooner than 2027-09-28. Its default effort is `high`. Keep it when up-front thinking must stay off (`between_tools`), or when a Bedrock profile in the EU, Japan or Australia is required.

### Haiku 5.5
> Source: https://platform.claude.com/docs/en/models/haiku-5-5/overview


Choose Haiku 5.5 for high-volume, latency-sensitive work such as classification, extraction, routing, and subagent tasks. It is the fastest mainline Claude tier in the inspected provider comparison.

Its price is input-length dependent: the catalog records $0.10/$0.50 per million input/output tokens for prompts up to 100K, and $0.50/$2.50 for prompts over 100K. Check how the provider counts the full prompt and output before estimating batch costs.

Haiku 5.5 uses a newer tokenizer than Haiku 4.5. Equivalent text can consume roughly 30% more tokens, so carry tokenization changes into both context planning and budget estimates. It supports a 1M context and up to 128K output, but a large window does not make long prompts inexpensive.

Thinking blocks from Haiku 5.5 work only in the account that produced them or an account linked to it. Avoid assuming they can be replayed across unrelated accounts or providers.

Haiku 5.5 (released 2026-10-07) returns 400 for `budget_tokens`, sampling parameters, prefill, and `computer_20250124`, all of which Haiku 4.5 accepted. Haiku 4.5 is still Active, so migration is optional today; test these request shapes before switching.

### Fable 5.2
> Source: https://platform.claude.com/docs/en/models/fable-5-2/overview


Choose Fable 5.2 (`claude-fable-5-2`, released 2026-11-09) for demanding reasoning and long-horizon agentic work when Opus 5.6 at higher effort still misses the acceptance bar. It replaces Fable 5.1 at a lower price: $8 input / $40 output per million tokens (Fable 5.1 is $10/$50), cache read $0.20, batch 50% off, fast mode $16/$80. It is still twice Opus 5.6's token rate, so keep a measured quality gate.

Adaptive thinking is always on with default effort `high`. Fable 5.2 returns 400 for thinking enabled/disabled, forced `tool_choice`, sampling parameters, and `computer_20251124` (except on Bedrock). It enforces a thinking-block prefix check: replaying a thinking block after editing earlier system, tool, or message content fails. Opus 5.6 can read its thinking blocks; Opus 5.5 cannot, so a switch to that model drops them.

Fable 5.2 requires 30-day data retention and is not available under zero data retention unless expressly authorized; check this before choosing it for regulated workloads. Anthropic's announcement reports faster output than Fable 5.1 and benchmark gains over Opus 5.5; those figures are vendor-reported, not independent evidence.

On Amazon Bedrock it is reachable only through bedrock-runtime (`global.anthropic.claude-fable-5-2` or `us.anthropic.claude-fable-5-2`), not bedrock-mantle; on Microsoft Foundry it is Anthropic-hosted only. See the cloud ID table below.

### Fable 5.1 (superseded)
> Source: https://platform.claude.com/docs/en/about-claude/model-deprecations


Fable 5.1 (`claude-fable-5-1`, released 2026-09-01) is no longer the latest Fable. It remains Active with retirement not sooner than 2027-09-01, at $10 input / $50 output per million tokens and cache read $0.25. Do not choose it for new work: Fable 5.2 is newer and cheaper.

Keep Fable 5.1 only where a workload is validated on it and has not yet been re-evaluated, or where a platform route needs it (for example Bedrock bedrock-mantle, which carries `anthropic.claude-fable-5-1` but not Fable 5.2). Fable 5.1 drops Fable 5.2 thinking blocks, so treat a Fable 5.1 to 5.2 switch as one-way within a conversation.

## Limited-access and specialist Claude models
> Source: https://platform.claude.com/docs/en/models/mythos-5-2/overview


These models have no catalog rows because access is restricted. Mention them only when the requester can qualify.

- **Claude Mythos 5.2** (`claude-mythos-5-2`, 2026-11-09): same model, specs, and price as Fable 5.2 ($8/$40, fast mode $16/$80), status "Active (verification required)". Only organizations verified through Anthropic programs can call it (the Cyber Verification Program; the announcement also names a Life Sciences Verification Program). Fable carries stronger cyber/bio safeguards than Mythos. IDs: Claude API, Google Cloud and Foundry (Anthropic-hosted) `claude-mythos-5-2` (Foundry fast `claude-mythos-5-2-fast`); Bedrock bedrock-runtime `global.anthropic.claude-mythos-5-2` or `us.anthropic.claude-mythos-5-2`. Not available on Claude Platform on AWS.
- **Claude Mythos 5.1** (`claude-mythos-5-1`, 2026-09-01): limited companion to Fable 5.1 at $10/$50; Bedrock mantle `anthropic.claude-mythos-5-1` requires verification.
- `claude-mythos-preview` has been deprecated since 2026-06-09.

For an unverified organization, select Fable 5.2 instead. Do not plan a workload around Mythos access you do not have.

## API version 2026-10-21 and sampling parameters
> Source: https://platform.claude.com/docs/en/api/migration-2026-10-21


The `anthropic-version` header `2026-10-21` is the default for the latest SDK majors and appears in Bedrock mantle, Google managed, and Foundry examples. It changes what a model choice can rely on:

- `temperature`, `top_p`, and `top_k` return 400 even at default values. Models that still accept other values (for example Sonnet 4.6) lose the ability to lower temperature under this version, with no replacement. If a workload depends on low temperature, keep those requests on `2023-06-01` or move the control into prompt design and evaluation.
- `document` blocks directly in assistant messages and `citations` on user-message text blocks return 400.
- Bedrock models 4.6 and lower do not support `2026-10-21`; they need the older SDK major.
- Separately from the version, the 5.5 and 5.6 models and Fable 5.2 reject sampling parameters and forced `tool_choice` at the model level; Fable 5.2, Opus 5.6 and Opus 5.5 also reject thinking enabled/disabled; Sonnet 5.6 rejects both `disabled` and `between_tools`; Sonnet 5.5 rejects `disabled`; Haiku 5.5 also rejects prefill and `budget_tokens`.

Selection consequence: do not choose a current Claude model on the assumption that you can tune randomness per request. Measure output variance in evaluation instead. SDK upgrade steps belong to the `ai` plugin.

## Context, output, and cost
> Source: https://platform.claude.com/docs/en/about-claude/pricing


Context capacity is an upper bound, not a recommended prompt size. Include system instructions, history, supplied documents, tool results, and generated output in the budget. Leave headroom for the answer and for reasoning where the model uses adaptive thinking.

Claude’s listed token price excludes product-level costs outside the model’s base inference, such as downstream tools, review, and application retries. Cache writes, cache reads, batch discounts, long-context pricing, and data residency can change the effective rate.

The current research notes that Claude 4.6 and later may apply a 1.1x multiplier for US-only inference on Anthropic-operated platforms. Partner platforms set their own prices. The catalog references provide exact model rates and conditions; consult the provider page for current terms.

Do not compare a prompt under 100K with one over 100K without including the Haiku 5.5 price step. Measure at least median and high-percentile prompt length. Include output length and thinking tokens if reported.

For large document workflows, compare retrieval or staged summarization against one huge context. This is a workload design decision; validate that staged processing preserves required evidence and citations.

If a model is used for high-impact outputs, include a human review path or a separate deterministic validation step. A larger context or stronger model does not guarantee factual correctness.

## IDs, versions, and lifecycle
> Source: https://platform.claude.com/docs/en/models/overview


Use the exact canonical IDs in the table and reference files. The catalog records un-dated current aliases such as `claude-opus-5-6`; do not silently replace them with a guessed date-stamped ID.

Anthropic documents model IDs, aliases, and pinned snapshots separately. From the 4.6 generation on, the dateless ID is itself the pinned snapshot, so recording `claude-opus-5-6` is enough for reproducibility. Older models have a separate dated ID.

Status can differ between Anthropic-operated API and partner-operated platforms. Anthropic's deprecation page says lifecycle dates apply to Anthropic-operated surfaces; Bedrock and Google Cloud maintain their own schedules. Recheck the exact serving platform before migration.

Anthropic says it notifies customers with active deployments at least 60 days before retirement for publicly released models. That notice does not remove the need to plan upgrades: run the replacement against production-shaped examples before the deadline.

The catalog is a dated selection snapshot. An `active` status is not a promise of future availability. Revalidate status, ID, price, context, region, and account eligibility for any new production choice.

### Deprecations, retirements, and replacements (as of 2026-12-25)
> Source: https://platform.claude.com/docs/en/about-claude/model-deprecations


| Model or feature | Status | Date | Replacement |
|---|---|---|---|
| `claude-sonnet-4-5-20250929` | Retired on Anthropic-operated platforms | Retired 2026-11-30 (still available as deprecated on Bedrock bedrock-runtime) | `claude-sonnet-5-6` |
| Opus 4.8 fast mode (`speed: "fast"`) | Removed | Removed 2026-11-30 (requests now error); the model itself stays Active, not sooner than 2027-05-28 | Opus 5.5 fast mode |
| `claude-opus-4-1-20250805` | Retired on the Claude API | 2026-08-05 | `claude-opus-4-8` (release notes recommend Opus 5); still listed on Bedrock and Google managed |
| `claude-haiku-4-5-20251001` | Active | Not sooner than 2026-10-15 (passed; no retirement announced as of 2026-12-25) | Plan for `claude-haiku-5-5` |
| `claude-opus-4-5-20251101` (also `claude-opus-4-5`) | Deprecated 2026-11-23 | Retires 2027-01-22 on the Claude API (at least 60 days notice) | `claude-opus-5-6`, or `claude-opus-5-5` where the retention rule does not fit |
| `claude-opus-5-5` | Active, superseded 2026-12-21 | Not sooner than 2027-09-22 | `claude-opus-5-6` |
| `claude-sonnet-5-5` | Active, superseded 2026-12-21 | Not sooner than 2027-09-28 | `claude-sonnet-5-6` |
| `claude-fable-5-1` | Active, superseded | Not sooner than 2027-09-01 | `claude-fable-5-2` |

Retirement floors for the catalog models: Opus 5.6 and Sonnet 5.6 2027-12-21, Fable 5.2 2027-11-09, Haiku 5.5 2027-10-07, Sonnet 5.5 2027-09-28, Opus 5.5 2027-09-22, Fable 5.1 2027-09-01. Sonnet 5 kept its $2/$10 price: the increase to $3/$15 scheduled for 2026-09-01 was cancelled on 2026-08-10.

### Cloud model IDs
> Source: https://platform.claude.com/docs/en/build-with-claude/claude-in-amazon-bedrock


Model IDs differ by serving surface. This table is identity information for selection; endpoint configuration belongs to `ai`.

| Model | Claude API, Claude Platform on AWS, Google Cloud | Amazon Bedrock | Microsoft Foundry |
|---|---|---|---|
| Fable 5.2 | `claude-fable-5-2` (Google managed and Anthropic managed) | bedrock-runtime only: `global.anthropic.claude-fable-5-2`, `us.anthropic.claude-fable-5-2` | Anthropic-hosted only; fast `claude-fable-5-2-fast` |
| Opus 5.6 | `claude-opus-5-6` | bedrock-runtime only: `global.anthropic.claude-opus-5-6`, `us.anthropic.claude-opus-5-6` | Anthropic-hosted only |
| Sonnet 5.6 | `claude-sonnet-5-6` | bedrock-runtime only: `global.anthropic.claude-sonnet-5-6`, `us.anthropic.claude-sonnet-5-6` | Azure-hosted and Anthropic-hosted |
| Opus 5.5 | `claude-opus-5-5` | bedrock-mantle `anthropic.claude-opus-5-5` (access gated); bedrock-runtime with `global.`, `us.`, `eu.`, `jp.` or `au.` prefix | Azure-hosted and Anthropic-hosted; fast `claude-opus-5-5-fast` |
| Sonnet 5.5 | `claude-sonnet-5-5` | bedrock-mantle `anthropic.claude-sonnet-5-5` (access gated); bedrock-runtime with `global.`, `us.`, `eu.`, `jp.` or `au.` prefix | Azure-hosted and Anthropic-hosted |
| Haiku 5.5 | `claude-haiku-5-5` | bedrock-mantle `anthropic.claude-haiku-5-5` (access gated); bedrock-runtime with `global.`, `us.`, `eu.`, `jp.` or `au.` prefix | Azure-hosted and Anthropic-hosted |
| Fable 5.1 | `claude-fable-5-1` (Google managed; not in the models overview's Anthropic managed column) | bedrock-mantle `anthropic.claude-fable-5-1` (open access); bedrock-runtime `global.` or `us.` | Anthropic-hosted only |

- Bedrock has two endpoints: bedrock-mantle (Messages API) and bedrock-runtime (InvokeModel/Converse). Fable 5.2, Mythos 5.2, Opus 5.6 and Sonnet 5.6 are only on bedrock-runtime; the other cataloged models are on both. Regional endpoints cost 10% more than global.
- Google Cloud has two offerings: Google managed (formerly Vertex AI; Google sets prices and lifecycle dates) and Anthropic managed (same IDs as the Claude API; Google Cloud credentials only, no API keys; billed through Google Cloud Marketplace).
- Claude Platform on AWS uses Claude API IDs with no `anthropic.` prefix, follows Anthropic lifecycle, and offers no fast mode or Mythos models; HIPAA readiness is available with a private offer (2026-12-14 corpus of the Claude Platform on AWS page, not re-fetched).
- Foundry follows the Claude API lifecycle and has no Message Batches or Models API.

> Source: https://platform.claude.com/docs/en/build-with-claude/claude-on-amazon-bedrock-legacy
> Source: https://platform.claude.com/docs/en/build-with-claude/claude-models-on-google-cloud/google-managed
> Source: https://platform.claude.com/docs/en/build-with-claude/claude-models-on-google-cloud/anthropic-managed
> Source: https://platform.claude.com/docs/en/build-with-claude/claude-in-microsoft-foundry
> Source: https://platform.claude.com/docs/en/build-with-claude/claude-platform-on-aws

## Migration and workload checks
> Source: https://platform.claude.com/docs/en/about-claude/model-deprecations


When changing a Claude model, compare more than final answer text. Check tool selection, tool argument shape, tool refusal/error behavior, structured output, streaming progress, and multi-turn continuity.

Test prompts that contain hidden assumptions, conflicting instructions, malformed attachments, and empty or partial tool results. Strong models can still follow a mistaken premise or produce confident unsupported claims.

Confirm downstream code does not assume that all intermediate content appears in ordinary text blocks. Anthropic documents changes where between-tool text may be represented in thinking blocks, affecting applications that display progress.

Check whether a prior workflow relied on manual thinking controls, specific tool-use modes, sampling parameters, or the `computer_20251124` tool. Version upgrades and API version `2026-10-21` can invalidate these assumptions.

For long-running tasks, set a completion criterion and a reasonable time/cost limit outside the model. Retry policy, cancellation, logs, and escalation are integration concerns owned by `ai`.

A successful model migration is measured by the end-to-end task: quality, completion rate, review burden, latency, and total cost. Do not declare success from a single benchmark score.

## Tradeoff cases
> Source: https://platform.claude.com/docs/en/models/overview


### Coding work
> Source: https://platform.claude.com/docs/en/models/overview


For a small patch with clear acceptance tests, begin by comparing Sonnet 5.6 and Opus 5.6. The difference in token price is material across large call volumes, so measure whether Opus meaningfully reduces incomplete changes or review time.

For a repository-wide change with multiple interacting components, start with Opus 5.6. Compare Fable 5.2 only if Opus still fails the required reasoning or planning checks. Fable's higher cost should be justified by a repeatable quality gain, not a single impressive example.

For code review, separate defect discovery from explanation quality. A verbose review is not necessarily more accurate. Include seeded defects, clean code, and misleading comments in the evaluation set.

### Knowledge work
> Source: https://platform.claude.com/docs/en/models/overview


For synthesis across long documents, track whether the model used all relevant evidence and whether each conclusion can be traced to a source. A 1M context is a capacity feature, not a guarantee that all details receive equal attention.

For frequent short summaries, compare Haiku and Sonnet using the same source segments. Include factual omission, unsupported additions, and the cost of a human correction pass in the score.

For a high-impact recommendation, keep the decision criteria explicit and make the model expose uncertainty or missing information. A model choice cannot replace domain review or a documented policy.

### High-volume routing patterns
> Source: https://platform.claude.com/docs/en/models/overview


If a workflow uses Haiku for the first pass, define escalation conditions using observable task properties such as missing required fields, contradictory source facts, or failure of a deterministic schema check.

Do not escalate solely on the model's self-assessed confidence unless that signal has been calibrated for the workload. Compare escalation rates and false negatives against a reviewed sample.

Keep an application-level fallback for unavailable or access-limited models. Choosing which model is the fallback is selection guidance; implementing retry and provider routing belongs to `ai`.

### Cost review
> Source: https://platform.claude.com/docs/en/about-claude/pricing


Compute a cost range from actual prompt and output distributions. Use a percentile above the median because rare long requests can dominate spend.

Include cache creation and reads when repeated system prompts or reference material are reused. A cache is beneficial only when its hit rate and retention duration offset its write and storage costs.

Apply batch discounts only to work that can tolerate batch latency and has a supported request path. Do not assume a batch discount applies to synchronous interactive use.

Recheck the pricing page after a release, contract change, platform migration, or change in inference geography. The catalog rates are evidence from a dated snapshot.

## Common selection mistakes
> Source: https://platform.claude.com/docs/en/models/overview


- Choosing Fable by default because it is the highest-priced tier, without proving that the workload needs it.
- Sending every short request to Haiku even when its semantic difficulty or failure cost is high.
- Comparing only model input prices while ignoring generated tokens, thinking tokens, cache writes, retries, and human review.
- Assuming a shared 1M context means a prompt should contain every available document.
- Assuming a model can preserve tool-state or prior thinking blocks across every model switch.
- Treating an API alias as an immutable snapshot without checking the versioning documentation.
- Keeping Fable 5.1 for new work after Fable 5.2 shipped at a lower price.
- Moving to Opus 5.6 without checking its 30-day retention requirement.
- Planning on `temperature` or `top_p` control with a current Claude model or API version `2026-10-21`.
- Assuming a Claude model has the same ID, endpoint, or feature set on Bedrock, Google Cloud, and Foundry.
- Treating an unknown adoption field as no usage or as a negative recommendation.
- Treating a provider capability description as a quality guarantee for a specific task.

## Routing table
> Source: https://platform.claude.com/docs/en/models/overview


| Catalog model | Reference | Use when |
|---|---|---|
| Claude Opus 5.6 (`claude-opus-5-6`) | [version details](references/versions/claude-opus-5-6.md) | Default starting point for demanding general, coding, or long-running agentic work. |
| Claude Sonnet 5.6 (`claude-sonnet-5-6`) | [version details](references/versions/claude-sonnet-5-6.md) | Speed/intelligence balance for general and coding tasks. |
| Claude Opus 5.5 (`claude-opus-5-5`) | [version details](references/versions/claude-opus-5-5.md) | Superseded; for workloads that Opus 5.6's retention rule or platform limits exclude. |
| Claude Sonnet 5.5 (`claude-sonnet-5-5`) | [version details](references/versions/claude-sonnet-5-5.md) | Superseded; for workloads that need up-front thinking off or regional Bedrock profiles. |
| Claude Haiku 5.5 (`claude-haiku-5-5`) | [version details](references/versions/claude-haiku-5-5.md) | Latency-sensitive, high-volume classification, extraction, and routing. |
| Claude Fable 5.2 (`claude-fable-5-2`) | [version details](references/versions/claude-fable-5-2.md) | Higher-effort reasoning and long-horizon tasks that justify higher cost; newest Claude model. |
| Claude Fable 5.1 (`claude-fable-5-1`) | [version details](references/versions/claude-fable-5-1.md) | Superseded; keep only for validated existing workloads or routes without Fable 5.2. |

## Cross-family boundaries
> Source: https://platform.claude.com/docs/en/models/overview


Choose the `gemini` skill when the decision concerns a Google Gemini endpoint, especially Gemini's Live audio and transcription models. Choose the `gemma` skill for Google open-weight Gemma models.

Choose `ai` when the task is how to call Claude from code, which SDK to use, how to connect tools, or how to build a provider router. The model references are selection material, not executable integration guides.

Choose `ai` for training, fine-tuning mechanics, benchmark orchestration, or evaluation infrastructure. This skill can suggest what workload to compare, but it does not prescribe a harness implementation.

## Official Vendor Sources
Cite and fetch only these domains for Claude; anything else needs owner vetting.
- Vendor: Anthropic
- Domains: `platform.claude.com`, `docs.claude.com`, `anthropic.com`, `trust.anthropic.com`, `www.anthropic.com`
- Key pages: https://platform.claude.com/docs/en/manage-claude/cmek, https://platform.claude.com/docs/en/manage-claude/api-and-data-retention, https://platform.claude.com/docs/en/manage-claude/compliance-security-posture/overview, https://trust.anthropic.com

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, PQC for Claude traffic is decided by the access route, not the model. Anthropic's retention, CMEK and security-posture pages make no TLS or PQ statement for the Claude API [UNVERIFIED]; cloud-partner routes (Bedrock, Google Cloud, Microsoft Foundry) inherit that provider's endpoint, so take their PQ status from the `amazon-nova`, `gemini` and cloud-platforms skills.

- Always verify the route actually in use: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client), with the host taken from the SDK base URL.
- Always run the client SDK on a runtime that offers the hybrid group (Python linked to OpenSSL 3.5+, Node 22.20+, Go 1.24+ with go.mod `go 1.24`+); a PQ-capable server cannot negotiate a group the client never sends.
- Prefer a route with a documented hybrid ML-KEM endpoint for prompts whose confidentiality must outlast 2030; choosing Opus vs Sonnet vs Haiku changes nothing here.
- Never assume Windows/.NET clients are PQ: SChannel ML-KEM groups are off by default; see the os `windows-server` and `windows-client` skills.

Sources: https://platform.claude.com/docs/en/manage-claude/api-and-data-retention (fetched 2026-12-05); https://platform.claude.com/docs/en/manage-claude/cmek (fetched 2026-12-05). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

The model-specific references below carry the catalog claims, limitations, adoption evidence, official URLs, and retrieval date for each selected model. Use them as the source set for model-specific decisions.

- [Claude Opus 5.6](references/versions/claude-opus-5-6.md)
- [Claude Sonnet 5.6](references/versions/claude-sonnet-5-6.md)
- [Claude Opus 5.5](references/versions/claude-opus-5-5.md)
- [Claude Sonnet 5.5](references/versions/claude-sonnet-5-5.md)
- [Claude Haiku 5.5](references/versions/claude-haiku-5-5.md)
- [Claude Fable 5.2](references/versions/claude-fable-5-2.md)
- [Claude Fable 5.1](references/versions/claude-fable-5-1.md)
- [Anthropic model overview](https://platform.claude.com/docs/en/models/overview)
- [Anthropic model lifecycle](https://platform.claude.com/docs/en/about-claude/model-deprecations)
- [Claude Fable 5.2 overview](https://platform.claude.com/docs/en/models/fable-5-2/overview)
- [What's new in Fable 5.2](https://platform.claude.com/docs/en/models/fable-5-2/whats-new-fable-5-2)
- [Claude Mythos 5.2 overview](https://platform.claude.com/docs/en/models/mythos-5-2/overview)
- [Fable and Mythos 5.2 announcement](https://www.anthropic.com/claude-fable-and-mythos-5-2)
- [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing)
- [Anthropic release notes](https://platform.claude.com/docs/en/release-notes/overview)
- [Fast mode](https://platform.claude.com/docs/en/build-with-claude/fast-mode)
- [API version 2026-10-21 migration](https://platform.claude.com/docs/en/api/migration-2026-10-21)
- [Claude in Amazon Bedrock](https://platform.claude.com/docs/en/build-with-claude/claude-in-amazon-bedrock)
- [Claude on Amazon Bedrock (legacy runtime)](https://platform.claude.com/docs/en/build-with-claude/claude-on-amazon-bedrock-legacy)
- [Claude on Google Cloud, Google managed](https://platform.claude.com/docs/en/build-with-claude/claude-models-on-google-cloud/google-managed)
- [Claude on Google Cloud, Anthropic managed](https://platform.claude.com/docs/en/build-with-claude/claude-models-on-google-cloud/anthropic-managed)
- [Claude in Microsoft Foundry](https://platform.claude.com/docs/en/build-with-claude/claude-in-microsoft-foundry)
- [Claude Platform on AWS](https://platform.claude.com/docs/en/build-with-claude/claude-platform-on-aws)
- https://platform.claude.com/docs/en/models/opus-5-6/overview
- https://platform.claude.com/docs/en/models/opus-5-6/whats-new-opus-5-6
- https://platform.claude.com/docs/en/models/sonnet-5-6/overview
- https://platform.claude.com/docs/en/models/sonnet-5-6/whats-new-sonnet-5-6

Fetched: 2026-11-13
Re-verified 2026-12-14: https://platform.claude.com/docs/en/models/overview, https://platform.claude.com/docs/en/about-claude/pricing, https://platform.claude.com/docs/en/about-claude/model-deprecations, https://platform.claude.com/docs/en/release-notes/overview (first 100K characters). Cloud-platform statements come from the 2026-12-14 corpus (research/ai-refresh-2026-12/anthropic.md), not re-fetched. No new Claude model since 2026-11-13.
Re-verified 2026-12-25: https://platform.claude.com/docs/en/models/overview, https://platform.claude.com/docs/en/about-claude/pricing, https://platform.claude.com/docs/en/about-claude/model-deprecations, https://platform.claude.com/docs/en/release-notes/overview

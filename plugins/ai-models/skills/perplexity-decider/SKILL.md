---
name: perplexity-decider
license: MIT
description: "Select Perplexity Decider (v1.3 27B, Flash v1.3 4B, Guardian 1 Decider for cybersecurity, older v1.1/v1.2) for structured probability-bearing semantic decisions over text, JSON or images. WHEN: classification, routing, yes/no, choice, rubric scoring, locate spans, pplx-decider-latest, Decider versus Jev fit. Do NOT use for other model families, Perplexity API calls/SDKs, search or inference routing, agent harnesses, training, or eval infrastructure; use `ai-models-specialist` for alternatives and the existing `ai` plugin for operations."
---

# Perplexity Decider selection

Prices checked (this file, unless noted) 2026-12-26: https://docs.perplexity.ai/docs/getting-started/pricing

This skill covers the selected Perplexity decision model's identity, behavior and workload fit. It distinguishes a typed decision model from a text-generating chat model. API mechanics, search API usage and integration operations belong to the existing `ai` plugin where covered.

## Routing

| Request | Read |
|---|---|
| Current flagship decider: exact ID, question types incl. `locate`, limits, price | [`pplx-decider-v1.3`](references/versions/pplx-decider-v1-3.md) |
| Security detection: prompt injection, agent sessions, audit logs, phishing | [`guardian-1-decider`](references/versions/guardian-1-decider.md) |
| Cheap/fast or local 4B decider | [`pplx-decider-flash-v1.3`](references/versions/pplx-decider-flash-v1-3.md) |
| Previous version lifecycle, v1 / v1.1 alias confusion | [`pplx-decider-v1.1-27b`](references/versions/pplx-decider-v1-1-27b.md) |
| Decide between Perplexity Decider, Jev and other model families | `ai-models-specialist`, then read each candidate reference |
| Perplexity API/SDK operations or Search/Agent API configuration | Existing `ai` plugin's relevant API/integration material |
| Agent policy, human approval or tool execution | Existing `ai` plugin's agent/security skills |
| Tabular supervised prediction | `tabpfn` or `tabicl` family skill, not this family |

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/getting-started/pricing (inspected 2026-10-16)

## Selected model

| Model | Canonical ID | Output form | Best-fit task |
|---|---|---|---|
| Perplexity Decider v1.3 (27B) | `pplx-decider-v1.3` | Typed probability result; adds `locate` spans | Default for semantic classification, routing, choice, rubric scoring |
| Perplexity Decider Flash v1.3 (4B) | `pplx-decider-flash-v1.3` | Same, distilled from the 27B | Low-latency, lowest-cost ($0.01/M) or local routing |
| Guardian 1 Decider | `guardian-1-decider` | `noul`, `choice`, `score`; no `locate` | Cybersecurity decisions; released 2026-12-15, $0.02/M, 262,144 tokens |
| Perplexity Decider 27B v1.1 | `pplx-decider-v1.1-27b` | Same, no `locate` | Superseded; still served as a legacy alias of `pplx-decider-v1-27b` |

Always pin a versioned ID. `pplx-decider-latest` selects v1.3 and `pplx-decider-flash-latest` selects flash v1.3 as of 2026-12-14; the November changelog warns that moving to v1.3 requires revalidating thresholds tuned on v1.2. `pplx-decider-v1.2` is still available by name; `pplx-decider-flash-v1.2` is deprecated and sunsets on 2026-12-28, so move to `pplx-decider-flash-v1.3` and recalibrate. Neither is a separate catalog row. `guardian-decider-latest` follows the newest Guardian version; pin `guardian-1-decider`. A changelog correction says the legacy v1.1/v1 names are not aliases for v1.2.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/resources/changelog (inspected 2026-10-16)

## Version update (2026-12-25)

- Always choose v1.3 over v1.1 or v1.2 for new work: same $0.02 per 1M input tokens (output free), 256K context window, plus `locate`. Choose Flash v1.3 ($0.01 per 1M, 4M tokens/minute versus 15M) when latency or cost dominates and your labeled set shows acceptable accuracy.
- New in November 2026: `mode: "web_grounding"` (Fast Search per question at $0.001 each, up to 100 questions) and URL-as-state fetching ($0.0005 per successful fetch). Grounding adds evidence but also cost and latency; it is not a substitute for your own retrieval.
- Rate limit: 10 requests per second per organization. Image limit: up to 8 per request on v1.3, v1.2 and Guardian; Flash models accept more (number not stated). PNG, JPEG or WebP data URLs.
- Batch API (from 2026-12-16): runs `pplx-decider-v1.3` and `guardian-1-decider`, not the Flash models or previous versions.
- Hugging Face lists v1.3, flash v1.3, v1.2, flash v1.2 and v1.1 under Apache-2.0 per the model cards, while the API docs describe a hosted service. The cards say the repositories are gated and need a token; treat open-weight availability as unverified until your access works.
- Docs describe Decider for Mac (October 2026), which its October 2026 changelog entry says runs `pplx-decider-flash-v1.2` locally on Apple silicon with the API at `http://127.0.0.1:8080/v1/decisions`.

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/resources/changelog ; https://docs.perplexity.ai/docs/getting-started/pricing ; https://huggingface.co/perplexity-ai (inspected 2026-12-14)

## What makes this a decision model

A decision model takes supplied state and named questions, then returns probabilities in a typed shape. Perplexity documents yes/no (`noul`), multiple-choice (`choice`) and ordered rubric (`score`) questions. It can answer multiple questions about one state in one request. The output is structured evidence for application code; it is not a user-facing message.

This changes how you should assess fit:

- Use Decider when your software needs a label, a choice among supplied options, or a score over a defined rubric.
- Use a general chat model when you need explanation, writing, code, conversation or broad synthesis.
- Use a search/grounded answer path when the task is to retrieve and synthesize current web information.
- Use a tabular predictive model when the input is a dataset of labeled rows and the output is a prediction for new rows.

The interface may be exposed by an API product, but this skill is about model suitability, not request construction.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart (inspected 2026-10-16)

> Source: https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/decisions/guardian ; https://docs.perplexity.ai/docs/resources/changelog (inspected 2026-12-25)

## Fit against nearby families

**Jev System One** is the closest semantic decision alternative in this catalog. Jev uses declared Choice, Score and Noul primitives and returns typed answers. Decider is Perplexity's decision model and API. Compare input shape, response semantics, context and account access from each provider source before choosing. Do not infer equivalence from similar yes/no/choice/score terminology.

**TabPFN and TabICL** target predictive tabular learning from examples/rows, not natural-language state-to-question decisions. If the user has a labeled dataset and wants classification/regression on new records, inspect those families. Do not recommend a semantic decision model as a substitute for a tabular model without evaluating the actual input and task.

**General chat models** can sometimes be prompted to output labels or JSON, but their native purpose is generated language. Compare parsing burden, probability calibration, latency and model cost against Decider with a representative test set. Decider does not provide prose explanations, so choose a chat model or a separate explanation stage when human-readable rationale is required.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/getting-started/pricing (inspected 2026-10-16)

## Price, limits and unknowns

The inspected Perplexity price table lists $0.02 per million input tokens, free output and no per-request fee for the versioned Decider ID. The same table lists the older v1 ID. The Decisions docs now state a 256K-token context for both latest models (the 2026-10-16 snapshot had none); the v1.3 Hugging Face card says training used sequences up to 30,720 tokens and inputs are never truncated, so validate long inputs on your task.

The official documentation does not establish a downloadable license. This is a hosted proprietary API model. The model-level usage total for Perplexity's own API was not disclosed. A scoped OpenRouter usage signal is recorded in the version reference and should remain clearly labeled as router-only traffic.

Do not import Sonar token rates, search invocation fees, Agent API tool charges or a third-party model's limits into Decider's pricing. Check the product route because Perplexity's APIs meter services differently.

> Source: https://docs.perplexity.ai/docs/getting-started/pricing ; https://docs.perplexity.ai/docs/decisions/quickstart ; https://openrouter.ai/rankings?benchmark=intelligence (inspected 2026-10-16)

## Confidence and application policy

Treat the probabilities as estimates to validate, not as guaranteed calibrated confidence. Build a labeled dataset from the target population, measure correctness and calibration, and tune action-specific thresholds. Use an explicit undecided/other option when the choice set may be incomplete, or design a separate no-match check. Handle contradictory or low-confidence results through review or clarification.

Keep deterministic and policy checks outside the model. Code should enforce schemas, thresholds, authorization and side-effect rules. The model's probability that an action is appropriate is not an authorization grant. For payments, account changes, or other consequential actions, independently verify facts and retain a human approval path as appropriate.

Minimize state to relevant information. Unrelated documents can raise cost and influence the answer. Use separate questions for separate dimensions rather than a compound question whose outputs cannot be independently acted upon.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/cookbook/examples/decisions-api-ticket-triage/README (inspected 2026-10-16)

## Adoption and lifecycle

The selected catalog entry has a 2026-10-13 OpenRouter public token-volume observation, retrieved on 2026-10-16. This is only traffic routed through OpenRouter; it excludes private and direct provider calls and is not unique users or quality evidence. The Perplexity docs describe example applications but do not publish an aggregate first-party model usage total.

Perplexity's October changelog said v1.1 replaced v1, and the 2026-12-14 docs say v1.2 and v1.3 followed; the pricing and models pages now treat `pplx-decider-v1.1-27b` as a legacy alias of `pplx-decider-v1-27b`. `pplx-decider-flash-v1.2` sunsets 2026-12-28; no retirement date was found for the other older IDs. Check the exact model list and price table before pinning or migrating. Avoid floating aliases when you need reproducible behavior.

> Source: https://openrouter.ai/rankings?benchmark=intelligence ; https://docs.perplexity.ai/docs/resources/changelog (inspected 2026-10-16)

## Selection checklist

1. Does the task need a typed decision result, or a generated explanation?
2. Is the state text/JSON/image content that can be represented within current request limits?
3. Are the answer options and rubric complete and unambiguous?
4. Has the threshold been calibrated on representative labeled examples?
5. What should happen when confidence is low or the result is inconsistent?
6. Are deterministic validation and action authorization enforced outside the model?
7. Which API product and pricing route will be used, and are current limits confirmed?

For Jev-versus-Decider or cross-provider comparison, use the `ai-models-specialist`. For SDK, API, Search API and operational questions, route to the existing `ai` plugin's integration guidance.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/getting-started/pricing (inspected 2026-10-16)

## Decision-shape worksheet

Before choosing Decider, write down the required output in terms of software behavior:

| Need | Question design | Output consumer |
|---|---|---|
| Does a condition hold? | One narrow yes/no question | Boolean threshold plus review policy |
| Which intent/category applies? | Choice among complete named options plus `other`/none when needed | Router with fallback for low confidence |
| How severe is a case? | Ordered rubric with concrete, distinct levels | Escalation threshold and audit trail |
| Explain a conclusion in natural language | Not a Decider task by itself | Chat/research model or separately generated rationale |
| Predict a value from rows and labels | Tabular prediction, not semantic decision | TabPFN/TabICL family workflow |

Question text and criteria are part of the model's behavior. Keep each question focused on one condition or dimension. Avoid mixing urgency, sentiment and refund intent into one overloaded label if separate downstream actions depend on them.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart (inspected 2026-10-16)

## Designing a controlled decision workflow

1. Keep the source record as the state; avoid paraphrasing away material evidence.
2. Limit the state to relevant facts to avoid distraction and unnecessary input cost.
3. Define all valid output choices before calling the model.
4. Include an explicit no-match or human-review route when the taxonomy can be incomplete.
5. Ask independent questions separately so each result can have its own threshold.
6. Validate that the returned answer schema matches the intended question type.
7. Use a calibrated threshold; record when the system abstains or escalates.
8. Store the model ID, state version, question wording, options and returned probabilities for audit.
9. Let deterministic code enforce business rules and final actions.
10. Test with examples from both common cases and rare, high-consequence cases.

The official quickstart describes multiple questions per state. That feature saves repeated context, but it does not guarantee consistency among answers. If downstream invariants matter, check them in application code.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/cookbook/examples/decisions-api-ticket-triage/README (inspected 2026-10-16)

## Threshold and abstention policy

Do not choose thresholds from a convenient round number or the model's token price. Estimate the cost of false positives, false negatives and human review. Tune thresholds on a representative labeled set and compare expected loss. Check calibration separately across relevant categories or populations if error costs differ.

A practical policy has at least three paths:

- **Automate:** probability and calibrated risk satisfy the action-specific threshold.
- **Review:** evidence is mixed or the possible harm is meaningful.
- **Abstain/escalate:** probabilities are diffuse, the input is out of scope, or the taxonomy has no suitable option.

Set higher thresholds for irreversible or high-impact actions. The model can inform a recommendation, but ordinary code must enforce the permitted action, account limits, identity checks, approval rules and rollback path.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/cookbook/examples/decisions-api-action-gate/README (inspected 2026-10-16)

## Failure cases to include in validation

- No listed option fits the input.
- The state contains contradictory facts.
- A negation or exception reverses a default label.
- The evidence is incomplete or ambiguous.
- The same record can plausibly satisfy two intents.
- A visual state includes tiny or overlapping text.
- The request includes an adversarial instruction embedded in user content.
- The model returns low/diffuse probabilities.
- Several question answers violate an application invariant.
- A rare class is highly consequential despite low frequency.

Use these cases to decide whether to ask more questions, create a review route, change the taxonomy or use a different model family. Do not blindly retry the same question until a preferred answer appears.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/cookbook/examples/decisions-api-ticket-triage/README (inspected 2026-10-16)

## Decide between model classes

- **Decider vs Jev:** both are semantic decision-model families, but model identity, API behavior, pricing, context and confidence handling differ. Compare official references and access constraints before choosing.
- **Decider vs chat generation:** choose Decider for typed probabilities; choose a general chat model when prose, explanation, coding or flexible conversation is required.
- **Decider vs retrieval/search:** if the state lacks current external evidence, retrieve first. A decision model is not itself a substitute for web search.
- **Decider vs tabular prediction:** choose TabPFN or TabICL for structured labeled rows and predictive learning, not for natural-language rules over arbitrary state.
- **One-stage vs two-stage:** a decision model can route an input to a more expensive generative/research model only when the router has been tested for the cost of misses.

The OpenRouter signal in the catalog supports only a limited platform-traffic observation. It cannot decide which of these model classes is best for a user's actual workload.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://openrouter.ai/rankings?benchmark=intelligence (inspected 2026-10-16)

## What to report in a selection answer

When recommending Decider, make the reasoning inspectable:

- Identify the concrete decision shape and matching primitive.
- Quote the versioned model ID, not an unverified alias.
- Explain that the response is structured probabilities, not prose.
- State input price and that output is free in the inspected price table.
- Mark context limit unknown where the source does not publish one.
- Distinguish the model's own API access from other Perplexity APIs and router traffic.
- Describe the OpenRouter adoption signal only as scoped platform traffic.
- Recommend calibration, thresholding and an explicit abstention path.
- Keep policy and authorization in application code.
- Name a nearby alternative if the user actually wants chat, search synthesis or tabular prediction.

Do not promise that the model's probabilities are calibrated for the user's data until that has been tested. State what evidence and metric would change the selection.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/getting-started/pricing ; https://openrouter.ai/rankings?benchmark=intelligence (inspected 2026-10-16)

## Calibration evidence to collect

Keep a held-out set that reflects the real class balance and decision costs. Report performance by question type and important slices, not only one aggregate score. Useful measures include precision/recall at the chosen threshold, false-positive and false-negative rates, calibration error and the percentage sent to review.

If the taxonomy changes, version the question text, options and rubric with the dataset. Re-run the evaluation when adding a new choice, changing a definition or changing how missing evidence is handled. A probability from one prompt design should not be treated as transferable to a different rubric.

Record abstention and human override outcomes. These show whether the model is usefully uncertain, whether reviewers add signal, and whether automation thresholds should change. Do not tune on the final evaluation set.

> Source: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/cookbook/examples/decisions-api-ticket-triage/README (inspected 2026-10-16)

## Official Vendor Sources
Cite and fetch only these domains for Perplexity Decider; anything else needs owner vetting.
- Vendor: Perplexity
- Domains: `docs.perplexity.ai`, `www.perplexity.ai`, `huggingface.co/perplexity-ai`
- Key pages: https://docs.perplexity.ai/docs/decisions/quickstart, https://docs.perplexity.ai/docs/getting-started/pricing, https://docs.perplexity.ai/docs/resources/privacy-security

## Post-Quantum Cryptography (PQC)

As of 2026-12, Perplexity has published no PQC statement for its API [UNVERIFIED]; Decider is hosted-only, so PQC is decided by the Perplexity endpoint TLS and your client runtime.

- Always test the API host: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
- Always run the client SDK on a runtime that offers the hybrid group (Python linked to OpenSSL 3.5+, Node 22.20.0+/24.9.0+, Go 1.24+ with go.mod `go 1.24`+); a PQ-capable server cannot negotiate a group the client never sends.
- Never send long-lived-sensitive text or images to Decider over a classical session when a redacted input yields the same decision.

Sources: https://docs.perplexity.ai/docs/resources/privacy-security (fetched 2026-12-05); https://nodejs.org/en/blog/release/v22.20.0 and https://nodejs.org/en/blog/release/v24.9.0 (verified 2026-12-05); https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

- https://docs.perplexity.ai/docs/decisions/quickstart
- https://docs.perplexity.ai/docs/getting-started/pricing
- https://docs.perplexity.ai/docs/resources/changelog
- https://openrouter.ai/rankings?benchmark=intelligence
- https://docs.perplexity.ai/docs/decisions/decisions
- https://huggingface.co/perplexity-ai
- https://huggingface.co/perplexity-ai/pplx-decider-v1.3
- https://huggingface.co/perplexity-ai/pplx-decider-flash-v1.3
- https://openrouter.ai/perplexity

Fetched: 2026-10-16
Re-verified 2026-12-14: https://docs.perplexity.ai/docs/decisions/quickstart ; https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/getting-started/pricing ; https://docs.perplexity.ai/docs/resources/changelog ; https://huggingface.co/perplexity-ai ; https://huggingface.co/perplexity-ai/pplx-decider-v1.3 ; https://huggingface.co/perplexity-ai/pplx-decider-flash-v1.3 ; https://openrouter.ai/perplexity
Re-verified 2026-12-25: https://docs.perplexity.ai/docs/resources/changelog ; https://docs.perplexity.ai/docs/getting-started/pricing ; https://docs.perplexity.ai/docs/decisions/decisions ; https://docs.perplexity.ai/docs/decisions/guardian ; https://www.perplexity.ai/hub/blog/perplexity-guardian-1-decider-for-cybersecurity

---
name: grok
license: MIT
description: "Select and compare xAI Grok model identities, capabilities, costs, context and lifecycle. WHEN: Grok 4.7 vs Grok 4.3, xAI model IDs, Grok Build / grok-build-0.1 retirement, grok-code-fast aliases, coding/general Grok fit, current limits or costs. Do NOT use for other model families, xAI API/SDK mechanics, agent harness/tool implementation, cloud or router setup, training, or evaluation infrastructure; use the relevant family skill or existing `ai` plugin."
---

# xAI Grok model selection

Prices checked (this file, unless noted) 2026-12-25: https://docs.x.ai/developers/pricing

This family skill identifies which selected Grok model fits a workload and what its documented tradeoffs are. It owns model identity, model-level capabilities, selection, price/limit caveats and lifecycle checks. It does not explain how to call the xAI API or wire an agent harness.

Docs host note: xAI's developer docs now live at `docs.grok.com`; `docs.x.ai` URLs 301-redirect there. xAI/SpaceX also operates the "Grok Build" coding product (CLI/agent). The Grok Build docs section states that Grok Build's coding model is `grok-4.7`; there is no separate current `grok-build-*` model ID on the API.

## Routing

| Question | Read |
|---|---|
| xAI flagship, coding agents, image input, configurable reasoning, batch | [`grok-4.7`](references/versions/grok-4-7.md) |
| 1M-token context or lower per-token price than the flagship | [`grok-4.3`](references/versions/grok-4-3.md) |
| `grok-build-0.1`, `grok-code-fast-1` and aliases | Retired. See "Retired identities" below; migrate to `grok-4.7` |
| Current xAI API payloads, auth, SDKs, streaming or function-call execution | Existing `ai` plugin's API/integration guidance and current xAI API docs |
| Agent harness and permissions | Existing `ai` plugin's harness or agent-SDK skill |
| Compare Grok with unrelated model families | `ai-models-specialist` agent, then read each competing family skill |

> Source: https://docs.x.ai/developers/models ; https://docs.x.ai/developers/release-notes (inspected 2026-12-14)

## Selected model identities

| Canonical identity | Alias | Main fit | Key figures |
|---|---|---|---|
| `grok-4.7` | `grok-4.7-latest` | Flagship: coding, agentic work, knowledge work | 500K context; $2.00 / $0.50 cached / $6.00 per 1M; batch -20% |
| `grok-4.3` | `grok-4.3-latest` | Long context and lower cost | 1M context; $1.25 / $0.20 cached / $2.50 per 1M; batch -20% |

Both accept text and images, return text, and support function calling, structured outputs and reasoning. Above 200K prompt tokens the higher rate applies to every token in the request ($4.00/$1.00/$12.00 for 4.7; $2.50/$0.40/$5.00 for 4.3).

On 2026-12-14 the catalog page also listed other text models that are not selected rows (the 2026-12-25 read surfaced only `grok-4.7`, though the `grok-4.3` model page is still live; no retirement notice for the others was found): `grok-4.6`, `grok-4.5` (500K context, priced like 4.7 aside from cached input) and the `grok-4.20-0309` reasoning, non-reasoning and multi-agent models (1M context, 4.3 pricing). Treat them as older generations of the same tiers; select 4.7 or 4.3 unless a user is pinned to one. Image, video and voice models (`grok-imagine-*`, `grok-voice-3.0`) are separate modalities outside this family selection.

> Source: https://docs.x.ai/developers/models ; https://docs.x.ai/developers/models/grok-4.7 ; https://docs.x.ai/developers/models/grok-4.3 (inspected 2026-12-14)

## Retired identities

- Always treat `grok-build-0.1` as retired. xAI's release notes state it reached end of life on 2026-11-19 and is no longer served on the API; the page names no replacement model. It was released in early access in May 2026.
- Never recommend `grok-code-fast-1`, `grok-code-fast` or `grok-code-fast-1-0825`. They were aliases of `grok-build-0.1` per the 2026-10-16 catalog snapshot, and the `grok-code-fast-1` model page now returns 404. Whether requests using these aliases are redirected is not stated; do not assume it.
- Migrate coding workloads to `grok-4.7` (the model the Grok Build docs name as its coding model) and re-run the workload evaluation. Expect a higher per-token price ($2.00/$6.00 versus the retired $1.00/$2.00).
- `grok-4.7 Fast` exists only inside Grok Build (same model at 2x token rates, 1.5x long-context, billed through the plan). It is not an API model ID.

> Source: https://docs.x.ai/developers/release-notes ; https://docs.x.ai/ ; https://docs.x.ai/developers/models (inspected 2026-12-14)

## Choose by task

- Start with Grok 4.7 for coding, agentic tool loops, image understanding, or whenever quality matters more than price. It defaults to high reasoning effort and supports low, medium, high and xhigh.
- Start with Grok 4.3 when a prompt may exceed 500K tokens, or when budget dominates and a prior-generation model passes your evaluation. It defaults to low reasoning effort and also accepts `none`.
- Use Grok 4.7 over 4.3 when you need the higher rate limit (150 requests/second and 50M tokens/minute versus 37 and 10M).
- Do not choose from model naming alone. "Fast" and "build" describe positioning, not guaranteed latency or a distinct API model.

| Workload condition | First candidate | Check before committing |
|---|---|---|
| Coding agent, repository work | Grok 4.7 | Tool-call success, tests passing, cost per solved task |
| Prompt between 500K and 1M tokens | Grok 4.3 | Long-context rate applies beyond 200K |
| Broad assistant with images and tools | Grok 4.7 | 200K pricing threshold |
| Offline bulk jobs | Either with Batch API | Batch gives 20% off standard rates on both |
| Verified current web facts | Neither by default | Add Web Search / X Search tools or retrieval |
| Image output or video generation | Neither selected identity | Select a modality-specific model |

> Source: https://docs.x.ai/developers/models ; https://docs.x.ai/developers/models/grok-4.7 ; https://docs.x.ai/developers/models/grok-4.3 (inspected 2026-12-14)

## Reasoning, tools and output

Grok 4.7 supports low, medium, high and xhigh effort; Grok 4.3 supports none through xhigh. Pick effort by task difficulty and risk, then measure latency, cost and success on real examples. More effort is not proof of correctness. Reasoning models on the Responses API always return `reasoning.encrypted_content`; keep it in `include` for multi-turn continuity. `logprobs` and `top_logprobs` are silently ignored on grok-4.20 and newer models.

Function-call support does not grant permission to act. The application must validate tool arguments, authorize each operation and handle untrusted repository or web content. Without Web Search or X Search tools enabled, models have no knowledge past training data (Grok 4.7's cutoff: May 2026).

Image input limits (chat models): 25 MiB per image, JPEG/PNG/WebP/ICO, https URLs publicly reachable and downloadable within 5 seconds, minimum 8 px per side.

> Source: https://docs.x.ai/developers/models (inspected 2026-12-14)

## Pricing and context

Quoted rates are per 1M tokens in the fetched model pages (2026-12-14):

| Model | Input | Cached input | Output | >=200K prompt (in/cached/out) |
|---|---|---|---|---|
| `grok-4.7` | $2.00 | $0.50 | $6.00 | $4.00 / $1.00 / $12.00 |
| `grok-4.3` | $1.25 | $0.20 | $2.50 | $2.50 / $0.40 / $5.00 |

Estimate uncached input, cached input and output separately, then multiply by the number of model turns per task. Count tool calls and any separately metered services. Batch requests are 20% cheaper, but batch support varies by model; check each model page. Regions differ: 4.7 lists us-east-1, us-west-2 and us-central-1; 4.3 lists us-east-1, eu-west-1 and us-west-2.

Do not compare 4.3's lower list price with 4.7's while ignoring task success rate. A cheaper model that needs many more turns can cost more per completed task.

> Source: https://docs.x.ai/developers/models/grok-4.7 ; https://docs.x.ai/developers/models/grok-4.3 (inspected 2026-12-14)

## Selection checklist

Before recommending a Grok tier, establish:

1. Whether the task is general, coding, or needs more than 500K tokens of context.
2. Whether any request crosses the 200K pricing boundary.
3. Whether image input, tool use, structured outputs or configurable reasoning are needed.
4. Region and account availability, not just the base model ID.
5. Effective cost for uncached input, cached input, output and repeated agent turns, with or without batch.
6. Whether web or X sources or another freshness mechanism are required.
7. A workload-specific evaluation and a human review path for consequential code or tool actions.

If the user asks how to make an API call, configure a key, stream a response or execute a function call, hand off to the existing `ai` plugin's API/integration material. This skill answers which model and why, not how to operate the endpoint.

> Source: https://docs.x.ai/developers/models (inspected 2026-12-14)

## Alias and lifecycle discipline

- Aliases follow xAI's documented pattern: `<model>` points to the latest stable version, `<model>-latest` to the newest, `<model>-<date>` to a fixed release. The models page lists no specific mappings, so log both the requested alias and the canonical ID.
- Pin the canonical ID when reproducibility matters. xAI retires models with release-note notice only (`grok-build-0.1` EOL 2026-11-19; `grok-voice-transcribe-1.0` EOL 2026-10-02; `grok-imagine-image-quality` retired 2026-11-02). Subscribe to the release notes for any production dependency.
- Release dates: the model pages state none. The release notes date Grok 4.5 to 2026-07-08, Grok 4.6 to 2026-08-12 and Grok 4.7 to 2026-09-21; they never mention Grok 4.3, so its date is unknown. Do not promote a page-update date to a launch date.
- Adoption: xAI publishes no model-level usage or download figures. Do not substitute X audience size.

> Source: https://docs.x.ai/developers/models ; https://docs.x.ai/developers/release-notes (inspected 2026-12-14)

## Operational risk questions

- Could repository context cross the 200K pricing boundary unexpectedly?
- What untrusted instructions can arrive inside repository files, logs, images or web results?
- Which model outputs can trigger tool calls, file edits, deployments or external messages?
- What validation runs before model-proposed code is applied, and which actions need approval?
- Can the application detect tool loops, invalid arguments and repeated failures?
- Does the product have a fallback if a model ID is retired on short notice?

Model selection does not remove injection, authorization or software-quality risks. The existing `ai` plugin owns the detailed harness and security controls.

> Source: https://docs.x.ai/developers/release-notes (inspected 2026-12-14)

## What a recommendation should include

- State the canonical ID and any alias relationship.
- Name the task conditions that favor the chosen tier, phrased conditionally ("for coding, start with 4.7; for 700K-token inputs, test 4.3").
- Give context, price and rate-limit figures only with source and retrieval date, and call out the 200K boundary.
- State that the older coding identity (`grok-build-0.1`) is retired, if the user mentions it.
- Mark release date and adoption unknown where the official source is silent.
- Identify one evaluation that could overturn the recommendation.

## Facts to recheck before use

Re-open the model page and release notes for: exact alias mapping, region availability, rate limits, cached and uncached rates, batch support, reasoning effort options, and any retirement notice. Remember the docs host moved to `docs.grok.com`.

> Source: https://docs.x.ai/developers/models ; https://docs.x.ai/developers/release-notes (inspected 2026-12-14)

## Official Vendor Sources
Cite and fetch only these domains for Grok; anything else needs owner vetting.
- Vendor: xAI
- Domains: `docs.x.ai`, `x.ai`
- Key pages: https://x.ai/security, https://docs.x.ai/developers/models, https://docs.x.ai/developers/advanced-api-usage/mtls
- Note: on 2026-12-05 `docs.x.ai` 302-redirects to `docs.grok.com` (ownership unconfirmed; pending owner vetting).

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, xAI has published no PQC statement for its API [UNVERIFIED]; its security page says only that the enterprise API uses TLS, with no versions named. Grok traffic is protected by whatever that endpoint and your client runtime negotiate.

- Always test the xAI host from the SDK base URL: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
- Always run the client SDK on a runtime that offers the hybrid group (Python linked to OpenSSL 3.5+, Node 22.20+/24.9+, Go 1.24+ with go.mod `go 1.24`+); a PQ-capable server cannot negotiate a group the client never sends.
- Never route Grok through a TLS-inspecting egress proxy without checking that proxy's groups too; it re-terminates TLS and decides the key exchange.

Sources: https://x.ai/security (fetched 2026-12-05). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

- https://docs.x.ai/developers/models
- https://docs.x.ai/developers/models/grok-4.7
- https://docs.x.ai/developers/models
- https://docs.x.ai/developers/models/grok-4.7
- https://docs.x.ai/developers/models/grok-4.3
- https://docs.x.ai/developers/release-notes
- https://docs.x.ai/

Fetched: 2026-10-16
Re-verified 2026-12-14: https://docs.x.ai/developers/models ; https://docs.x.ai/developers/models/grok-4.7 ; https://docs.x.ai/developers/models/grok-4.3 ; https://docs.x.ai/developers/release-notes ; https://docs.x.ai/ ; https://docs.x.ai/build
Re-verified 2026-12-25: https://docs.x.ai/developers/models ; https://docs.x.ai/developers/models/grok-4.3 ; https://docs.x.ai/developers/release-notes

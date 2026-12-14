# Hosted Tuning: OpenAI and Vertex AI

Read when evaluating managed fine-tuning instead of self-hosted Unsloth, or when writing against the OpenAI fine-tuning API or Vertex AI Gemini supervised tuning. Facts as of 2026-08-05. Gaps are listed at the bottom and must not be filled from memory.

## OpenAI fine-tuning API

> Source: https://platform.openai.com/docs/guides/supervised-fine-tuning

**Platform status (re-verified 2026-12-14):** OpenAI's fine-tuning platform is being wound down. It is "no longer accessible to new users"; the guide now gives a date: eligible existing customers can create training jobs "until December 15, 2026, unless the base model shuts down earlier" (the pricing page still says "for the coming months"). Fine-tuned models remain available for inference until their base model shuts down: gpt-4.1-nano-2025-04-14 and its tuned versions on 2026-10-23 (past), gpt-4.1-2025-04-14 / gpt-4.1-mini-2025-04-14 on 2027-01-14. State this before recommending it for a new project. The guide lists gpt-4.1 and gpt-4.1-mini as the supported SFT models, describes only supervised fine-tuning, keeps only the last three epoch checkpoints, and evaluates completed models across 13 safety categories (failing models are blocked from deployment).

`platform.openai.com/docs/guides/supervised-fine-tuning` and `platform.openai.com/docs/pricing` now 301-redirect to `developers.openai.com/api/docs/...` — same publisher and content, cited here under the original `platform.openai.com` paths.

### JSONL training-data schema

Upload a JSONL file where each line is one training example in chat format:

```json
{
  "messages": [
    { "role": "user", "content": "..." },
    { "role": "assistant", "content": "..." }
  ],
  "tools": [ ],
  "parallel_tool_calls": false
}
```

- One complete JSON object per line.
- Minimum 10 lines (the dashboard/API hard floor). Best-practices guidance separately recommends 50+ examples as a realistic starting point for meaningful results.
- Supports the full chat-completions structure: optional `tools` definitions and function/tool calls embedded in the conversation, not just plain user/assistant text.

### API workflow

1. Upload the dataset file — `POST https://api.openai.com/v1/files` with `purpose="fine-tune"` and the JSONL attached.
2. Create the job — `POST https://api.openai.com/v1/fine_tuning/jobs`. Required parameters:
   - `training_file` — the file ID from step 1.
   - `model` — base model ID to tune (e.g. `gpt-4.1-nano-2025-04-14`).
   - `method` — defaults to supervised fine-tuning (SFT); other methods (e.g. reinforcement/preference-based) are configured through this same field.
3. Poll status — `GET https://api.openai.com/v1/fine_tuning/jobs/{job_id}`.
4. List checkpoints produced during training — `GET https://api.openai.com/v1/fine_tuning/jobs/{job_id}/checkpoints`.
5. On completion, read `fine_tuned_model` off the job object and call it via Chat Completions or the Responses API like any other model ID.

### Hyperparameters

Illustrative standard configuration referenced in the guide:

- `n_epochs`: 10
- `batch_size`: 1
- `learning_rate_multiplier`: 1.0

These are illustrative walkthrough values, not universal minimums. OpenAI auto-selects hyperparameters per job unless overridden. Best-practices guidance: raise epochs if the model isn't matching the training data closely; lower epochs if output diversity collapses; raise the LR multiplier if the run isn't converging.

### Pricing (per 1M tokens)

> Source: https://platform.openai.com/docs/pricing

| Model | Training | Input (standard) | Cached input | Output (standard) |
|---|---|---|---|---|
| gpt-4.1-2025-04-14 | $25.00 | $3.00 | $0.75 | $12.00 |
| gpt-4.1-mini-2025-04-14 | $5.00 | $0.80 | $0.20 | $3.20 |
| gpt-4.1-nano-2025-04-14 | $1.50 | $0.20 | $0.05 | $0.80 (row from 2026-08-05; not on the 2026-12-14 pricing page — base model shut down 2026-10-23) |
| gpt-4o-2024-08-06 | $25.00 | $3.75 | $1.875 | $15.00 |
| gpt-4o-mini-2024-07-18 | $3.00 | $0.30 | $0.15 | $1.20 |

- The 2026-08-05 o4-mini rows ($100/hour training; data-sharing discount) are **gone** from the 2026-12-14 pricing page, which lists only gpt-4.1, gpt-4.1-mini, gpt-4o, gpt-4o-mini, all per-token (standard table above; the page also adds a Batch table: gpt-4.1 $25.00 train / $1.50 in / $0.50 cached / $6.00 out; gpt-4.1-mini $5.00 / $0.40 / $0.10 / $1.60; gpt-4o $25.00 / $2.225 / $0.90 / $12.50; gpt-4o-mini $3.00 / $0.15 / $0.075 / $0.60).
- The RFT grading-token billing note from 2026-08-05 was not re-confirmed (the fine-tuning guide no longer mentions RFT/DPO) — UNVERIFIED.

## Vertex AI supervised tuning for Gemini

> Source: https://cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-supervised-tuning

Google's Vertex AI generative-AI docs 301-redirect from `cloud.google.com/vertex-ai/generative-ai/docs/...` to `docs.cloud.google.com/vertex-ai/generative-ai/docs/...` — same publisher and content, cited here under the original `cloud.google.com` paths.

- Supervised fine-tuning (SFT) adapts Gemini model behavior with a labeled dataset, for tasks such as classification, summarization, and chat/instruction-following.
- Tuning-data modalities go beyond plain text: text, document, image, audio, video, and function-calling tuning each have separate modality guides.
- Three surfaces: the Vertex AI Studio / Agent Platform console UI, the Python GenAI Client SDK, and the REST API (`projects.locations.tuningJobs` resource, with `create`, `get`, `list`, `cancel`, `rebaseTunedModel` methods).

### Training data format

> Source: https://cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-use-supervised-tuning

JSONL, one training example per line, using a Gemini-style `messages`/`role` schema. Role values are `user` and `model` — not OpenAI's `assistant`:

```json
{
  "messages": [
    { "role": "user", "content": "input text or prompt" },
    { "role": "model", "content": "expected model response" }
  ]
}
```

Both Gemini 1.5- and 2.0-generation models were confirmed to share this JSONL structure.

### Hyperparameters

> Source: https://cloud.google.com/vertex-ai/generative-ai/docs/model-reference/tuning

Tuning-job configuration (`supervisedTuningSpec.hyperParameters`, re-verified 2026-12-14): `epochCount` (optional; unset = default adjusted to dataset size, no numeric default), `learningRateMultiplier` (optional float; console default 1), and `adapterSize` (enum `ADAPTER_SIZE_ONE/TWO/FOUR/EIGHT/SIXTEEN`; the SFT page lists 1, 2, 4, 8, 16 for Gemini 3.8 Flash, 3.5 Flash, 3.5 Flash-Lite, 3.1 Flash-Lite, 2.5 Flash, 2.5 Flash-Lite and 1, 2, 4, 8 for 2.5 Pro; no default stated; larger needs more data and time — Vertex's equivalent of LoRA rank). REST: `POST https://aiplatform.<region>.rep.googleapis.com/v1/projects/<p>/locations/<r>/tuningJobs`, plus list/get/`:cancel` (the 2026-08-05 text also listed `rebaseTunedModel`; not on the re-fetched reference page). Also `trainingDatasetUri`, optional `validationDatasetUri`.

**Supported models and limits (2026-12-14):** Gemini 3.8 Flash, 3.5 Flash, 3.5 Flash-Lite, 3.1 Flash-Lite, 2.5 Pro, 2.5 Flash, 2.5 Flash-Lite (display names; exact IDs are on the model pages). Max 131,072 tokens per example; training file ≤ 1 GB JSONL; ≤ 10M text-only or 300K multimodal examples; validation ≤ 5,000 examples (or 30% of training when >1,000 validation examples). "At least 100 to 500 examples" recommended. Set thinking budget 0 (2.5 and earlier), thinking level LOW (3.8 Flash) or MINIMAL (other Gemini 3) for tuning. Tuning for Gemini 3.8/3.5/3.1 runs only on the `us` and `eu` multi-region endpoints; 2.5 and earlier use `us-central1`. Console only supports Gemini 2.5 and earlier; newer models via `google-genai` `client.tunings.tune(base_model="gemini-3.5-flash", ...)`. Concurrent jobs limited by a global quota (request "Global concurrent tuning jobs").

### Pricing

> Source: https://cloud.google.com/vertex-ai/generative-ai/pricing

- Training tokens are computed as `(total tokens in the training dataset) × (number of epochs)`, billed per 1M training tokens processed rather than per wall-clock hour.
- Example per-1M-training-token rates from the docs: Gemini 2.0 Flash — $3.00; Gemini 2.0 Flash Lite — $1.00.
- Inference pricing for a tuned model endpoint is identical to the base model's: "Tuned model endpoint has the same prediction price as the base model." There is no inference premium for calling a fine-tuned Gemini endpoint.

## Gaps — unverified, check live before relying on these

- **Vertex adapterSize default** and numeric epoch/LR defaults — still not stated (2026-12-14).
- **Vertex JSONL role names/schema** — neither SFT page restates them on 2026-12-14 (they point to per-modality dataset pages); the `user`/`model` text above is from 2026-08-05 and unverified now.
- **Vertex pricing** — the pricing page returned only its title on 2026-12-14; the $3.00 / $1.00 per-1M figures for Gemini 2.0 Flash/Flash-Lite above are 2026-08-05 data for models that are not in the current SFT supported list. UNVERIFIED for any current model. The "same price as base" tuned-endpoint statement was also not re-confirmed.

## Sources

- https://platform.openai.com/docs/guides/supervised-fine-tuning
- https://platform.openai.com/docs/pricing
- https://cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-supervised-tuning
- https://cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-use-supervised-tuning
- https://cloud.google.com/vertex-ai/generative-ai/docs/model-reference/tuning
- https://cloud.google.com/vertex-ai/generative-ai/pricing

Fetched: 2026-08-05
Re-verified 2026-12-14: https://developers.openai.com/api/docs/guides/supervised-fine-tuning, https://developers.openai.com/api/docs/pricing, https://docs.cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-supervised-tuning, https://docs.cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-use-supervised-tuning, https://docs.cloud.google.com/vertex-ai/generative-ai/docs/model-reference/tuning, https://cloud.google.com/vertex-ai/generative-ai/pricing (title only)

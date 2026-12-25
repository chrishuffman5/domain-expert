# Hosted Tuning: Vertex AI (and the OpenAI shutdown)

Read when evaluating managed fine-tuning instead of self-hosted Unsloth, when writing against Vertex AI Gemini supervised tuning, or when migrating off OpenAI fine-tuning. Gaps are listed at the bottom and must not be filled from memory.

## OpenAI fine-tuning: shut down

> Source: https://developers.openai.com/api/docs/deprecations (read 2026-12-25)

- The self-serve fine-tuning API and the dashboard Fine-tuning tab shut down on 2026-12-15. `/v1/fine_tuning` endpoints, including `/jobs`, `/model_limits` and grader run/validate, return HTTP 410. No new jobs.
- Existing fine-tuned models serve inference until their base model shuts down; listing accessible models still works.
- Base shutdowns: gpt-4.1-nano and gpt-4o-2024-05-13 on 2026-10-23 (past); gpt-4.1, gpt-4.1-mini, gpt-4o and gpt-4o-mini snapshots on 2027-01-14, with `gpt-6-luna` named as replacement.
- Migration: move inference to a current model with prompting and retrieval, or tune an open-weight model with Unsloth or TRL. Keep your training JSONL; it converts directly to TRL conversational rows (see `training-datasets`).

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
- **Vertex facts on this page** — last read 2026-12-14 (role names and pricing earlier); not re-read 2026-12-25.
- **Vertex JSONL role names/schema** — neither SFT page restates them on 2026-12-14 (they point to per-modality dataset pages); the `user`/`model` text above is from 2026-08-05 and unverified now.
- **Vertex pricing** — the pricing page returned only its title on 2026-12-14; the $3.00 / $1.00 per-1M figures for Gemini 2.0 Flash/Flash-Lite above are 2026-08-05 data for models that are not in the current SFT supported list. UNVERIFIED for any current model. The "same price as base" tuned-endpoint statement was also not re-confirmed.

## Sources

- https://developers.openai.com/api/docs/deprecations
- https://cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-supervised-tuning
- https://cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-use-supervised-tuning
- https://cloud.google.com/vertex-ai/generative-ai/docs/model-reference/tuning
- https://cloud.google.com/vertex-ai/generative-ai/pricing

Fetched: 2026-08-05
Re-verified 2026-12-25: https://developers.openai.com/api/docs/deprecations

Re-verified 2026-12-14: https://docs.cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-supervised-tuning, https://docs.cloud.google.com/vertex-ai/generative-ai/docs/models/gemini-use-supervised-tuning, https://docs.cloud.google.com/vertex-ai/generative-ai/docs/model-reference/tuning, https://cloud.google.com/vertex-ai/generative-ai/pricing (title only)

# Google: Gemini tuning availability and the Content/Part row schema

Read when building supervised-tuning JSONL for a Gemini model on Vertex AI, or when asked whether Gemini API fine-tuning is available.

## Gemini API fine-tuning status (as of 2026-08-05; re-confirmed 2026-12-14)

> Source: https://ai.google.dev/gemini-api/docs/model-tuning (now 301-redirects to https://aistudio.google.com/docs/model-tuning; the page adds that the team has no near-term plans to bring Gemini API tuning back)

Fine-tuning is **no longer available directly through the Gemini API or Google AI Studio**. The docs state: "With the deprecation of Gemini 1.5 Flash-001 in May 2025, we no longer have a model available which supports fine-tuning in the Gemini API or AI Studio."

Fine-tuning of Gemini models is instead supported through the **Gemini Enterprise Agent Platform** / Vertex AI generative AI tuning surface on `cloud.google.com`, not the consumer Gemini API.

## Content/Part JSON schema — the building block of tuning rows

> Source: https://ai.google.dev/api/generate-content
> Source: https://ai.google.dev/api/caching

Every Gemini API request/response — and by extension every supervised-tuning training row — is built from `Content` objects:

- `Content.role`: `"user"`, `"model"`, or (for the top-level `systemInstruction` field) `"system"`.
- `Content.parts[]`: array of `Part` objects. A `Part` may carry `text` (plain string), `inlineData` (`{"mimeType": ..., "data": <base64>}`), `fileData` (`{"mimeType": ..., "file_uri": ...}`), `functionCall`, or `executionResult`.
- `systemInstruction`: optional top-level field, itself a `Content` object, currently **text-only**.

Example request shape combining these:
```json
{
  "contents": [{
    "role": "user",
    "parts": [
      {"text": "Describe this image"},
      {"fileData": {"mimeType": "image/jpeg", "file_uri": "files/..."}}
    ]
  }],
  "systemInstruction": {
    "parts": {"text": "You are an expert analyst."}
  }
}
```

Google's supervised-tuning JSONL format for Gemini models follows this same `contents` / `role` / `parts` convention — one JSON object per line, each with a `contents` array of alternating `user` / `model` turns plus an optional `systemInstruction`. It is the same schema used for ordinary `generateContent` calls, not a separate tuning-specific format.

## Vertex AI supervised fine-tuning: launching a job

> Source: https://docs.cloud.google.com/vertex-ai/generative-ai/docs/samples/generativeaionvertexai-tuning-basic

Training data is a JSONL file referenced by a `gs://` Cloud Storage URI. Launch flow with the Google Gen AI SDK (`google-genai`, checked against 3.12.0):

> Source: https://github.com/googleapis/python-genai (README, "Tunings")

```python
import time
from google import genai
from google.genai import types

client = genai.Client(enterprise=True, project="your-project-id", location="us-central1")

job = client.tunings.tune(
    base_model="SUPPORTED_GEMINI_MODEL_ID",   # must be on the current supervised-tuning list
    training_dataset=types.TuningDataset(gcs_uri="gs://your-bucket/sft_train_data.jsonl"),
    config=types.CreateTuningJobConfig(tuned_model_display_name="my-tuned-model"),
)

while not job.has_ended:
    time.sleep(60)
    job = client.tunings.get(name=job.name)

print(job.state, job.tuned_model)
```

- Never use `gemini-2.0-flash-001` as the base model: it is shut down, although older Google samples built on `vertexai.tuning.sft` still name it. The supported list is in the `fine-tuning` skill's `references/hosted-tuning.md`.
- Always check `job.state` after the loop: `has_ended` is also true for failed and cancelled jobs.

## Unverified

The corpus behind this reference does not contain vendor-documented minimum/maximum example counts, per-row token limits, or validation-dataset requirements for Vertex AI supervised tuning. Do not state such numbers from memory — check the Vertex AI tuning documentation directly.

## Sources

- https://ai.google.dev/gemini-api/docs/model-tuning
- https://ai.google.dev/api/generate-content
- https://ai.google.dev/api/caching
- https://docs.cloud.google.com/vertex-ai/generative-ai/docs/samples/generativeaionvertexai-tuning-basic
- https://github.com/googleapis/python-genai

Fetched: 2026-08-05
Re-verified 2026-12-14: https://aistudio.google.com/docs/model-tuning. Not re-fetched: https://ai.google.dev/api/generate-content, https://ai.google.dev/api/caching and the Vertex sample page (Content/Part schema below is from 2026-08-05; the 2026-12-14 Vertex SFT pages do not restate roles/schema — role names user/model UNVERIFIED now).

# Library version gates affecting dataset shapes

Read when a documented column, kwarg, or dataset shape fails on an installed library version, or when pinning versions for a data-prep environment. Every entry below is a behavior that changes with the library or platform revision — nothing here is a general format rule.

## Unsloth version caps

> Source: https://github.com/unslothai/unsloth

`unsloth` 2026.12.16 declares `datasets<5.0.0`, `trl<=1.20.0` and `transformers<=5.18.0`.

## `datasets` >= 4.7.0 — mixed-type tool arguments

> Source: https://huggingface.co/docs/trl/en/dataset_formats

Tool-calling rows carry arbitrary JSON in `function.arguments`, which breaks Arrow's type inference when building a `Dataset` from Python objects.

- On `datasets >= 4.7.0`: `Dataset.from_list(data, on_mixed_types="use_json")`.
- On older versions: store the `tools` column as a JSON string via `json.dumps([...])`.

## `transformers` >= 4.57.0 — mixing text-only and vision rows

> Source: https://huggingface.co/docs/trl/en/dataset_formats

Mixing text-only and vision-language rows within one dataset requires `transformers>=4.57.0`. Below that, keep text-only and image-bearing rows in separate datasets.

## TRL truncation mode — `keep_end` deprecated

> Source: https://huggingface.co/docs/trl/en/sft_trainer
> Source: https://huggingface.co/docs/trl/en/dpo_trainer

`truncation_mode="keep_start"` is the only supported value for both `SFTTrainer` and `DPOTrainer` configs; `"keep_end"` is deprecated and, per the TRL v1.20.0 docs, will be removed in v2.0.0. Datasets whose important content sits at the end of the sequence must be restructured or chunked rather than relying on end-preserving truncation.

## `transformers` >= 5.18.0 — assistant-only loss on vision datasets (added 2026-12-14)

> Source: https://huggingface.co/docs/trl/en/sft_trainer

With a vision dataset, `assistant_only_loss` requires `transformers>=5.18.0` and a conversational language-modeling dataset. The TRL docs now served at `/docs/trl/en/` are v1.20.0 (transformers v5.27, datasets v5.2 links); the 4.7.0 / 4.57.0 gates above are unchanged on the re-fetched dataset_formats page.

## Chat-template Jinja keywords for assistant-only loss

> Source: https://huggingface.co/docs/trl/en/sft_trainer

`assistant_only_loss=True` requires the model's chat template to contain `{% generation %}` / `{% endgeneration %}` keywords. TRL auto-patches known model families (Qwen3 named in the docs); custom or older templates must add the keywords manually or the option has no valid effect.

## Tokenizer/EOS mismatch on base models

> Source: https://huggingface.co/docs/trl/en/sft_trainer

A base model can ship a chat template whose end-of-turn token differs from the tokenizer's EOS. In `trl` 1.20.0, `SFTTrainer` adds the template's end-of-turn token to the generation config's stop tokens (documented for Qwen), and `eos_token` overrides the end token if needed. A tuned model that never stops generating points here.

## Gemini API / AI Studio fine-tuning removed (May 2025; still true 2026-12-14)

> Source: https://ai.google.dev/gemini-api/docs/model-tuning (redirects to https://aistudio.google.com/docs/model-tuning)

With the deprecation of Gemini 1.5 Flash-001 in May 2025, no model supporting fine-tuning remains in the Gemini API or AI Studio. Gemini tuning moved to the Gemini Enterprise Agent Platform / Vertex AI tuning surface. Any older guide describing `tunedModels` creation through the Gemini API no longer applies.

## Documentation URL redirects (as of 2026-08-05)

> Source: https://developers.openai.com/api/docs/guides/supervised-fine-tuning
> Source: https://unsloth.ai/docs/get-started/fine-tuning-llms-guide/datasets-guide

- OpenAI self-serve fine-tuning shut down on 2026-12-15 (see `../formats-openai.md`).
- `platform.openai.com/docs/guides/*` 301-redirects to `developers.openai.com/api/docs/guides/*`.
- `docs.unsloth.ai/*` 301-redirects to the equivalent path under `unsloth.ai/docs/*`.

Both redirect targets are the vendors' own current canonical locations; cite either form.

## Sources

- https://huggingface.co/docs/trl/en/dataset_formats
- https://huggingface.co/docs/trl/en/sft_trainer
- https://huggingface.co/docs/trl/en/dpo_trainer
- https://ai.google.dev/gemini-api/docs/model-tuning
- https://developers.openai.com/api/docs/guides/supervised-fine-tuning
- https://platform.openai.com/docs/guides/supervised-fine-tuning
- https://unsloth.ai/docs/get-started/fine-tuning-llms-guide/datasets-guide
- https://docs.unsloth.ai/basics/datasets-guide

Fetched: 2026-08-05
Re-verified 2026-12-25: https://developers.openai.com/api/docs/deprecations, https://github.com/huggingface/trl/tree/main/docs/source, https://github.com/unslothai/unsloth (package metadata)

Re-verified 2026-12-14: https://huggingface.co/docs/trl/en/dataset_formats, https://huggingface.co/docs/trl/en/sft_trainer, https://huggingface.co/docs/trl/en/dpo_trainer, https://aistudio.google.com/docs/model-tuning, https://developers.openai.com/api/docs/guides/supervised-fine-tuning, https://unsloth.ai/docs/get-started/fine-tuning-llms-guide/datasets-guide

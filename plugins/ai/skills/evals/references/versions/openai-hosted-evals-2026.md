# OpenAI hosted Evals platform — 2026 lifecycle

Read before recommending or building on the OpenAI hosted Evals product.

## Status: shut down

> Source: https://developers.openai.com/api/docs/guides/evals (titled "Migrate from OpenAI Evals")
> Source: https://developers.openai.com/api/docs/deprecations.md (entry dated 2026-06-03, "Evals platform")

- The OpenAI Evals API and dashboard shut down on 2026-11-30.
- Scope per the notice: "Evals API and dashboard, Datasets, prompt optimizer, and graders for eval workflows." Agent Builder and reusable prompt objects (`/v1/prompts`) shut down the same day. Trace grading is not named (unverified whether it survives).
- Replacement named by OpenAI: **Promptfoo**. Migration: gather exported datasets, prompts, grader definitions and results; put the prompt in `prompts` and the model in `providers` of `promptfooconfig.yaml`; turn cases into `tests` with `vars`; turn each grader into an `assert` (exact match becomes `equals`); compare a small run with saved results before using it in CI.
- Commands: `npx promptfoo@latest init --example getting-started`, `npx promptfoo@latest eval`, `npx promptfoo@latest view`. Promptfoo 0.128.0 requires Node `^22.22.2 || ^24.15.0 || >=26`; a Python wrapper installs with `pip install promptfoo`.
- Standalone fine-tuning graders (`/alpha/graders/run`, `/alpha/graders/validate`) went with self-serve fine-tuning on 2026-12-15 and return HTTP 410.

## Scope of the deprecation

The open-source `openai/evals` framework is a separate repository. No page read states that the hosted shutdown affects it; that it is unaffected is an inference from separateness.

## Sources

- https://developers.openai.com/api/docs/guides/evals
- https://developers.openai.com/api/docs/deprecations.md
- https://github.com/openai/evals

Re-verified 2026-12-25: https://developers.openai.com/api/docs/guides/evals, https://developers.openai.com/api/docs/deprecations.md

# OpenAI hosted Evals platform — 2026 lifecycle

Read before recommending or building on the OpenAI hosted Evals product.

## Status as of 2026-12-14: shut down

> Source: https://developers.openai.com/api/docs/guides/evals (now titled "Migrate from OpenAI Evals")
> Source: https://developers.openai.com/api/docs/deprecations.md (entry dated 2026-06-03, "Evals platform")
> Source: https://developers.openai.com/api/docs/guides/evaluation-getting-started
> Source: https://developers.openai.com/api/docs/guides/promptfoo-codex.md

- "The OpenAI Evals API and dashboard shut down on November 30, 2026." That date has passed; treat the hosted Evals API as gone.
- Deprecation scope per the notice: "Evals API and dashboard, Datasets, prompt optimizer, and graders for eval workflows." The getting-started page says "The Datasets interface shut down on November 30, 2026." Trace grading is not named in the notice (UNVERIFIED whether it survives).
- Replacement named by OpenAI: **Promptfoo** ("Promptfoo is part of OpenAI"). The migration guide: recover exported datasets/prompts/graders/results, put the prompt in `prompts` and the model in `providers` of `promptfooconfig.yaml`, turn cases into `tests` with `vars`, turn each grader into an `assert` (for example an exact-match grader becomes `equals`), check a few hand-scored cases before using it in CI. Quickstart: `npx promptfoo@latest init --example getting-started`, `npx promptfoo@latest eval`, `npx promptfoo@latest view` (Node.js 22.22.0+); Python wrapper `pip install promptfoo` (Python 3.10+).
- Standalone fine-tuning graders (`/alpha/graders/run`, `/alpha/graders/validate`) follow the fine-tuning shutdown instead: self-serve fine-tuning stops accepting new jobs 2026-12-15.
- The 2026-12-14 pages do not mention a read-only phase or the 2026-10-31 date below (UNVERIFIED; it was stated on 2026-08-05 and the pages have since been rewritten).

## Sunset dates (as stated 2026-08-05; now historical)

> Source: https://developers.openai.com/api/docs/guides/evals
> Source: https://developers.openai.com/api/docs/guides/evaluation-best-practices
> Source: https://developers.openai.com/api/docs/guides/evaluation-getting-started

The three OpenAI API guide pages above state, verbatim and identically:

- "Evals will become read-only for existing users on **October 31, 2026**."
- The platform "is scheduled to shut down on **November 30, 2026**."

The `developers.openai.com/learn/evals` overview page does **not** carry the notice — only the three technical guide pages do. Treat the dates as authoritative because they appear consistently across those guides.

## What this meant in practice (written 2026-08-05; the guidance to avoid new hosted-Evals work is now moot)

- **Do not start new work on the hosted Evals API** if the project will still be running past 2026-11-30. The `evaluation-getting-started` guidance explicitly recommends **Datasets** as the entry point for new evaluation work, with Evals positioned for scaling once a workflow is proven. It does not say Datasets fully replaces Evals — only that Datasets is the recommended starting point given the shutdown timeline.
- **Existing hosted evals need an exit plan before 2026-10-31**, since read-only mode blocks creating or updating eval configurations after that date.
- **Portable alternatives**: the open-source `openai/evals` GitHub framework (JSONL data + registry YAML + `oaieval`), or a self-hosted harness of the kind described in `../agent-and-trajectory-evals.md` and `../skill-evals.md` — a loop that runs the system, records the trace, and applies code and rubric graders.

## Scope of the deprecation

The open-source `openai/evals` framework and registry is a **separate project** from the hosted platform and API. Its README was fetched on 2026-08-05 and makes no mention of the hosted-platform sunset either way; nothing fetched states that the OSS framework is affected. Treat "the OSS framework is unaffected" as *inferred from separateness, not explicitly documented* — re-verify against the repo before betting a migration on it.

## Sources

- https://developers.openai.com/api/docs/guides/evals
- https://developers.openai.com/api/docs/guides/evaluation-best-practices
- https://developers.openai.com/api/docs/guides/evaluation-getting-started
- https://developers.openai.com/learn/evals
- https://github.com/openai/evals
- https://developers.openai.com/api/docs/deprecations.md
- https://developers.openai.com/api/docs/guides/promptfoo-codex.md

Fetched: 2026-08-05
Re-verified 2026-12-14: https://developers.openai.com/api/docs/guides/evals, https://developers.openai.com/api/docs/guides/evaluation-getting-started, https://developers.openai.com/api/docs/guides/evaluation-best-practices, https://developers.openai.com/api/docs/deprecations.md, https://developers.openai.com/api/docs/guides/promptfoo-codex.md, https://github.com/openai/evals

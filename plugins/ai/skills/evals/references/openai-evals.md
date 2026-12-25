# OpenAI evals: hosted shutdown and the `openai/evals` framework

Read when migrating off OpenAI's hosted Evals, or when using the open-source `openai/evals` framework.

**Hosted Evals API, dashboard and Datasets shut down on 2026-11-30.** Do not write code against `/v1/evals`. See `versions/openai-hosted-evals-2026.md` for scope and Promptfoo migration steps.

Mapping hosted graders to portable equivalents: string check → `equals` / `contains` assertion; text similarity → `similar`; score or label model grader → `llm-rubric`; Python grader → `python` assertion.

## `openai/evals` open-source framework

> Source: https://github.com/openai/evals
> Source: https://github.com/openai/evals/blob/main/README.md

"Evals is a framework for evaluating large language models (LLMs) or systems built using LLMs." It ships a registry of pre-built benchmarks (distributed via Git-LFS) plus tooling for building custom evals. MIT licensed. Private evals against your own data are supported without public exposure; results can integrate with Weights & Biases.

### Setup

```bash
pip install evals              # to run evals
pip install -e .               # development install, for creating evals
pip install -e .[formatters]   # optional formatting/linting
pre-commit install
```

- Python 3.9 minimum. PyPI latest is `evals` 3.0.1.post1; the repository's last commit is from April 2026, so treat it as low-activity.
- `OPENAI_API_KEY` environment variable.
- Git-LFS to pull registry data. Optional Snowflake credentials (`SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_DATABASE`, `SNOWFLAKE_USERNAME`, `SNOWFLAKE_PASSWORD`) for logging.

```bash
cd evals
git lfs fetch --all && git lfs pull
# or, for one eval:
git lfs fetch --include=evals/registry/data/${your_eval} && git lfs pull
```

Directory layout: `/evals` (framework code), `/evals/registry/data` (Git-LFS benchmark data), `/docs`, `/examples`, `/scripts`, `/tests/unit/evals`.

**Contribution constraint, stated explicitly:** "we are currently not accepting evals with custom code!" Public-registry contributions must be model-graded evals defined via YAML, or evals following the existing templates.

### Data format

> Source: https://github.com/openai/evals/blob/main/docs/build-eval.md

JSONL, one data point per line:

- `"input"` — the prompt, preferably in chat format (list of role/content messages).
- `"ideal"` — for basic template evals (Match/Includes/FuzzyMatch), a string or list of correct reference answers.
- Additional keys as needed; model-graded evals require extra fields to fill prompt variables not covered by the template's `args`.

Registry filenames seen: `match.jsonl` (basic templates), `samples.jsonl` (model-graded).

### Registry YAML

```yaml
<eval_name>:
  id: <eval_name>.<split>.<version>
  description: <description>
  metrics: [accuracy]

<eval_name>.<split>.<version>:
  class: evals.elsuite.basic.match:Match
  args:
    samples_jsonl: <eval_name>/samples.jsonl
```

Naming: `eval_name` groups comparable scores, `split` is the data partition (dev/test/val), `version` is a free-form descriptive identifier.

Model-graded workflow: create or customize a YAML in `evals/registry/modelgraded/` → build the dataset and register the eval with an `eval_type` → execute → (recommended) add a meta-eval with choice labels to validate the grader's own quality.

Contribution bar for a strong eval: thematic consistency across related prompts; appropriate difficulty (challenging but achievable); clear signal via quality reference answers or rubrics; careful engineering with prompt optimization and spot-checked results.

### Built-in templates

> Source: https://github.com/openai/evals/blob/main/docs/eval-templates.md

| Template | Logic |
|---|---|
| `Match` | completion **starts with** any reference answer — `any([a.startswith(b) for b in B])` |
| `Includes` | any reference answer **appears within** the completion — `any([(b in a) for b in B])` |
| `FuzzyMatch` | bidirectional substring match — `any([(a in b or b in a) for b in B])` |
| `JsonMatch` | JSON structural/value equality, ignoring key order and whitespace |

**`ModelBasedClassify`** is the LLM-as-judge template: it obtains the completion, wraps it in an evaluation prompt, and parses the grader's response into a metric. Parameters:

- `prompt` — evaluation instruction with `{key}` placeholders filled from the data row.
- `input_outputs` — mapping of inputs to the completions being evaluated.
- `choice_strings` — allowed response options, e.g. `"ABCDE"` or `["Yes", "No"]`.
- `choice_scores` *(optional)* — numeric score per choice for metric aggregation.
- `eval_type` *(optional)* — `"cot_classify"` (reasoning then answer, **recommended**), `"classify_cot"` (answer then reasoning), `"classify"` (answer only).
- `output_template` *(optional)* — formatting spec for the model's output.

Pre-built configs referenced: `fact.yaml` (factual consistency), `closedqa.yaml` (relevance/conciseness/correctness for QA), `battle.yaml` (head-to-head comparison).

### Running evals — `oaieval`

> Source: https://github.com/openai/evals/blob/main/docs/run-evals.md

```
oaieval [model] [eval_name]
oaieval <current-model-id> test-match
```

The repository docs still show `gpt-3.5-turbo`, which is shut down; substitute a current model ID.

- `--no-local-run` — log to a Snowflake database instead of local storage.
- `--record_path` — custom log directory (default `tmp/evallogs`).
- `oaieval --help` — full flag list.

The model argument accepts any OpenAI-API model name or a custom `CompletionFn` registered under `evals/registry/completion_fns`. Events are recorded to local JSONL logs by default.

### Completion functions — pointing the harness at an agent

> Source: https://github.com/openai/evals/blob/main/docs/completion-fns.md

A Completion Function generalizes "get a completion" beyond a raw model call: it can wrap browsing, tool use, or any other operation before producing final text. Contract: input is a text string or chat-format conversation; output is a list of text strings. This is how you evaluate an **agent or harness** rather than a bare model through the same eval runner.

```yaml
langchain/llm/flan-t5-xl:
  class: evals.completion_fns.langchain_llm:LangChainLLMCompletionFn
  args:
    llm: HuggingFaceHub
    llm_kwargs:
      repo_id: google/flan-t5-xl
```

For external or private completion functions, pass `--registry_path` to `oaieval` instead of modifying the core codebase.

### Fully custom evals

> Source: https://github.com/openai/evals/blob/main/docs/custom-eval.md

Subclass `evals.Eval` and override two methods:

- **`run()`** — CLI entry point. Load datasets with `evals.get_jsonl()`, call `self.eval_all_samples(recorder, test_samples)`, then aggregate and return metrics, e.g. `{"accuracy": evals.metrics.get_accuracy(...)}`.
- **`eval_sample()`** — processes one test case: build a prompt with the task statement, few-shot examples, and the test question; call `self.completion_fn(prompt=..., temperature=0.0, max_tokens=1)`; check correctness via `evals.record_and_check_match()`. Receives an `rng` for reproducibility. Do not pass the recorder manually — `eval_all_samples` sets it as the default.

Register the custom eval the same way as a basic one (YAML `class:` path + `args:` matching the `__init__` signature), then `oaieval <current-model-id> arithmetic`.

Key modules: `evals/api.py` (sampling utilities), `evals/record.py` (result logging), `evals/metrics.py` (aggregation, e.g. `get_accuracy`).

## Sources

- https://developers.openai.com/api/docs/guides/evals
- https://developers.openai.com/api/docs/deprecations.md
- https://github.com/openai/evals
- https://github.com/openai/evals/blob/main/README.md
- https://github.com/openai/evals/blob/main/docs/build-eval.md
- https://github.com/openai/evals/blob/main/docs/eval-templates.md
- https://github.com/openai/evals/blob/main/docs/run-evals.md
- https://github.com/openai/evals/blob/main/docs/custom-eval.md
- https://github.com/openai/evals/blob/main/docs/completion-fns.md

Fetched: 2026-08-05
Re-verified 2026-12-25: https://developers.openai.com/api/docs/guides/evals, https://developers.openai.com/api/docs/deprecations.md, https://github.com/openai/evals (README, run-evals.md, pyproject.toml)

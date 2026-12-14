# Models, effort, Orchestrator, quota observation

Load this to pick a model ID for `--model`, set effort, configure Orchestrator, explain "model not available", or read quota state. For cross-vendor model choice or Gemini pricing, use `model-selection`.

## Model IDs and availability
> Source: https://antigravity.google/docs/models
> Source: https://antigravity.google/docs/enterprise

| Model | ID | Free/Plus | Pro | Ultra | Enterprise |
|---|---|---|---|---|---|
| Gemini 4 Neon | `gemini-4-neon` | no | paid, or eligible-device trial | yes | yes |
| Gemini 4 Carbon | `gemini-4-carbon` | no | paid, or eligible-device trial | yes | yes |
| Gemini 4 Hydrogen | `gemini-4-hydrogen` | yes | yes | yes | yes |
| Orchestrator | `gemini-pro-orchestrator` (+ labels) | no | paid, or eligible-device trial | yes | Carbon+Hydrogen only |
| Gemini 4 Argon | `gemini-4-argon` | no | no | no | yes |
| Gemini 3.8 / 3.7 / 3.6 Flash | `gemini-3.8-flash`, `gemini-3.7-flash`, `gemini-3.6-flash` | no | no | no | yes |
| Gemini 3.1 Pro | `gemini-3.1-pro-preview` | no | no | no | yes |
| Claude Sonnet 5.5 (thinking) | `claude-sonnet-5-5-<level>` | no | non-trial only | yes | admin opt-in |
| Claude Opus 5.5 (thinking) | `claude-opus-5-5-<level>` | no | non-trial only | yes | admin opt-in |

- Always run `agy models` to see the exact IDs for the signed-in account; output includes effort-suffixed IDs such as `gemini-4-neon-xhigh`, `gemini-4-carbon-high`, `gemini-4-hydrogen-low`, `gemini-pro-orchestrator-neon` ("Orchestrator (Neon)"), `gemini-pro-orchestrator` ("Orchestrator (Carbon)"), `gemini-4-argon-high`, `gemini-3.8-flash-high`, `gemini-3.1-pro-high`.
- `--model` also accepts display names: `--model "Orchestrator (Neon)"`, `--model="Gemini 4 Hydrogen"`.
- Context window: Neon up to 512K tokens. Other windows: docs do not state them.
- Third-party models: the models table lists only Claude. CONFLICT: the `/usage` panel describes a "Claude and GPT models" quota group and the App BYOK page mentions "Claude and OpenAI models"; the terms page mentions "Anthropic Fable 5 and 5.1". Do not tell users GPT or Fable models are selectable.
- With ADC, models older than Gemini 3 Flash are unsupported.
- Claude in Gemini Enterprise is billed per token and needs admin opt-in; first-party Gemini draws from pooled seat credits ($10/month Standard, $15/month Plus). A "hybrid execution" note says lightweight Gemini models still run in the background for summaries and context management, consuming first-party tokens.

## Which model is the default
> Source: https://antigravity.google/docs/models
> Source: https://antigravity.google/docs/sdk/models

- There is no single default. Neon is the default for new conversations on plans that include it (Pro/Ultra/Enterprise) unless you already chose a model.
- Hydrogen is the default for Free, Google AI Plus and standard Pro-trial accounts, and is the Python SDK's `DEFAULT_MODEL`.
- Enterprise/ADC Orchestrator is fixed to Carbon (High) planner + Hydrogen (High) executor.
- Changing the model mid-turn takes effect after the current turn.

## Effort (thinking level)
> Source: https://antigravity.google/docs/cli/commands/effort
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

- Levels: `low`, `medium` (usual default), `high`, `xhigh` (Neon and Hydrogen; shown as "Extra" in the App), `max` (Claude levels are low/medium/high/max).
- Ways to set: `--effort <level>` (this run only), an ID suffix (`gemini-4-neon-xhigh`), `/effort <level>` (persists as default; v1.2.11+), `/effort` interactive gauge.
- Since 1.3.4 a base ID without effort picks the server default (else medium, else lowest).
- Headless: `agy -p "/effort"` inspects (add `--output-format json`); `-p "/effort low"` fails with `/effort takes no arguments`.
- Validation messages: `Invalid effort "turbo" (valid: low, medium, high, xhigh, max)`; `<model> has no "max" effort (available: low, medium, high)`.
- `/model <model> <prompt>` runs a single prompt on another model.

## Orchestrator
> Source: https://antigravity.google/docs/models

- One conversation, two models: a planner explores, plans and reviews; an executor searches, edits, builds and tests; control returns to the planner on friction (e.g. a verification failing twice). It is not a prompt router.
- Planner: Neon (default), Carbon, Claude Opus 5.5. Executor: Hydrogen (default), Neon, Claude Sonnet 5.5. Same model at the same level for both runs that model directly.
- CLI: `/model` > Orchestrator row, Left/Right picks the Planner, Tab (v1.5.14+) picks the Executor and efforts; persists. Or `agy --model "Orchestrator (Neon)"`. Settings keys `orchestrator.planner` / `orchestrator.executor`.
- `--effort` and `/effort` do not apply (`Effort isn't adjustable for Orchestrator (Carbon).`). Since 1.5.15 the default planner/executor effort is `high`.
- Enterprise/ADC: only `gemini-pro-orchestrator` (Carbon High + Hydrogen High); no custom planner, no Orchestrator Settings, no `--effort`.
- A vendor-blog claim of lower quota use versus running the planner alone is marketing, not a guarantee.

## Other model tiers
> Source: https://antigravity.google/docs/subagents
> Source: https://antigravity.google/docs/dynamic-workflows

- Subagent and workflow `model` values: `inherit` (default), `flash`, `pro`, and for workflows `flash_lite`. An unavailable tier fails with the list of valid choices.
- The browser subagent runs on Flash. Image generation uses Nano Banana 2 (not configurable).

## Reading quota
> Source: https://antigravity.google/docs/cli/commands/usage
> Source: https://antigravity.google/docs/cli/statusline

- `/usage` (`/quota`) opens Models & Quota with a live refresh; groups share a weekly and a five-hour limit.
- `agy usage` (v1.5.22+), `agy usage --json`, `--output-format text|json|stream-json`, or `agy -p "/usage"`. Unavailable in Gemini API key mode (exit 2 for `-p "/usage"`).
- Status line: `"usageIndicators": ["context","quota","reset"]`; custom scripts get `quota.<bucket>.remaining_fraction` and `reset_in_seconds`.
- Auto-compaction threshold override: `AGY_CLI_AUTO_COMPACT_OVERRIDE` (changelog 1.5.15/1.5.30). Accepted value format (`800K`, `0.5M` shorthand) comes from community reports and release notes summaries; verify before relying on it.

## Sources
- https://antigravity.google/docs/models
- https://antigravity.google/docs/enterprise
- https://antigravity.google/docs/sdk/models
- https://antigravity.google/docs/cli/commands/effort
- https://antigravity.google/docs/cli/commands/usage
- https://antigravity.google/docs/cli/statusline
- https://antigravity.google/docs/subagents
- https://antigravity.google/docs/dynamic-workflows
- https://antigravity.google/docs/plans
- https://antigravity.google/terms
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14

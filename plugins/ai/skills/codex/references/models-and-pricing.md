# Codex models, reasoning effort, plans, and credits

Read when choosing a model or effort level for Codex, or when explaining rate limits and overage. **Everything here is time-sensitive** — model IDs, retirement dates, plan prices, and credit rates change; re-verify against the live pages before quoting figures. Facts as of 2026-08-05. For cross-vendor model comparison, use the `model-selection` sibling skill.

## Model IDs

> Source: https://learn.chatgpt.com/docs/models (re-fetched 2026-12-14)

| Model ID | Summary | Default Codex context |
|---|---|---|
| `gpt-6.3-astra` | Hardest end-to-end work: code, apps, research | 272,000 |
| `gpt-6.2-sol` | Everyday coding, writing, multi-source work | 500,000 |
| `gpt-6.2-astra` | Earlier Astra model for complex coding and research | 272,000 |
| `gpt-6-astra` | Reasoning combined with computer use | not listed |
| `gpt-6.1-sol` | Earlier Sol model | 500,000 |
| `gpt-6.1-terra` | Fast, efficient writing, visual understanding, computer use; requires Codex CLI 0.159.0+ | not listed |
| `gpt-6-luna` | Most efficient; focused, high-volume tasks | not listed |

The page also names `gpt-6-sol` (as the `gpt-5.4` replacement) but does not list it in the table. Launch with `codex -m <id>`. Release 0.177.3 (2026-12-11) made GPT-6.3 Astra the default in the bundled catalog.

### Retirements

- `gpt-5.6-sol`, `gpt-5.6-terra`: removed from the model picker for most users 2026-12-02; from 2026-12-23 affected threads auto-switch on the next message (to `gpt-6.2-sol` / `gpt-6.1-terra`).
- `gpt-5.5`: retired from Codex with ChatGPT sign-in 2026-10-14 12:00 PDT; API-key sessions unaffected. Replacements: `gpt-6.2-sol` (Plus/Pro/Business/Enterprise/Edu), `gpt-6-luna` (Free/Go).
- `gpt-5.3-codex-spark`: retired 2026-09-14.
- `gpt-5.4` retired 2026-08-31 (replace with `gpt-6-sol`); `gpt-5.4-mini` same date (replace with `gpt-6-luna`).
- `gpt-5.2`, `gpt-5.3-codex`: deprecated for ChatGPT sign-in, no date given.

Raise any pinned retired ID proactively when it appears in `config.toml` or CI.

## Reasoning effort

> Source: https://learn.chatgpt.com/docs/models

Set with `model_reasoning_effort`. Levels: Light (`low` in config, "Low" in the CLI), Medium, High, Extra High, Max (more time on one task; check app settings if absent), and **Ultra** (splits work across subagents in parallel; not supported by `gpt-6-luna`; enable "Ultra in model picker slider" under Settings > Configuration). Ultra depends on the multi-agent capability (`[features].multi_agent`).

Order of levers when too slow or costly: drop effort, then model tier. When quality is short: raise effort first, then tier.

## Switching models

| Where | How |
|---|---|
| CLI, interactive | `/model` |
| CLI, flags | `codex -m gpt-6.2-sol`, `codex exec -m gpt-6.2-sol "task"` |
| Config | `model = "gpt-6.2-sol"`; `model_context_window` up to 872,000 for `gpt-6.3-astra` / `gpt-6.2-sol` |
| GUI | Model/reasoning control under the composer (Advanced under the Power slider in the desktop app) |

`review_model` for `/review` is described in `ide-and-review.md`, but the key is not on the 2026-12-14 config pages (unverified).

## Plans

> Source: https://learn.chatgpt.com/docs/pricing (re-fetched 2026-12-14)

| Plan | Price | Notes |
|---|---|---|
| Free | $0/month | Quick coding tasks |
| Go | $8/month | Lightweight coding tasks |
| Plus | $20/month | Credits available |
| Pro | from $100/month | Tiers at $100, $200, $500/month; currently no five-hour limit |
| Business | $20/user/month annual (2+ users); $25/user/month monthly | |
| Enterprise / Edu | Contact sales | Flexible pricing, no fixed rate limits |
| API key | Standard API pricing | Not covered by ChatGPT allowance |

## Usage limits

Estimated local messages per rolling 5-hour window, Plus and Standard Business (weekly limits may also apply): GPT-6.3 Astra 18-150; GPT-6.2 Astra 6-50; GPT-6.2 Sol 17-180; GPT-6 Astra 5-45; GPT-6.1 Sol 15-160; GPT-6.1 Terra 35-285; GPT-6 Sol 15-150; GPT-6 Luna 350-3,000. Enterprise/Edu without flexible pricing match Plus per seat for most features. The ranges are the docs' own; do not quote a single number as a guarantee.

## API-key billing

Pay per token at API pricing. Cloud features (GitHub reviews, Slack) are not included; anyone relying on `@codex review` needs ChatGPT sign-in.

## Credits (overage)

Credits per 1M tokens, Standard speed (input / cached input / output): GPT-6.3 Astra 200 / 10 / 1,000; GPT-6.2 Astra 200 / 10 / 1,000; GPT-6 Astra 250 / 25 / 1,250; GPT-6.2 Sol 50 / 2.5 / 250; GPT-6.1 Sol 50 / 2.5 / 250; GPT-6.1 Terra 25 / 1.25 / 125; GPT-6 Sol 50 / 5 / 250; GPT-6 Luna 2.5 / 0.25 / 12.5; legacy GPT-5.6 Sol 125 / 12.5 / 750, GPT-5.6 Terra 50 / 5 / 300, GPT-5.6 Luna 5 / 0.5 / 30. A typical GPT-6.2 Sol Codex task uses roughly 2-15 credits.

Speed multipliers: Fast mode is 2x credits for the 6.2/6.3 models; Ultrafast (GPT-6.2 Astra/Sol, GPT-6 Astra, GPT-6.1 Sol) up to 6x credits. Dated promotions on the page: Fast mode on Business billed at Standard through 2026-12-31; GPT-6.2 Astra/Sol eligible overages at 3x Standard until 2027-02-28, then 6x from 2027-03-01 (Pacific).

The **USD-to-credit conversion rate is not stated** on the page; do not compute a dollar estimate.

## Sources

- https://learn.chatgpt.com/docs/models
- https://learn.chatgpt.com/docs/pricing
- https://learn.chatgpt.com/docs/config-file/config-basic

Fetched: 2026-08-05
Re-verified 2026-12-14: https://learn.chatgpt.com/docs/models, https://learn.chatgpt.com/docs/pricing, https://learn.chatgpt.com/docs/config-file/config-basic, https://github.com/openai/codex/releases

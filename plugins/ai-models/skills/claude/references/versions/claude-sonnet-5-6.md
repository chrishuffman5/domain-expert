# Claude Sonnet 5.6

Canonical model ID: `claude-sonnet-5-6`

## Identity and status

- Provider: Anthropic.
- Family: `claude`.
- Catalog role: general, coding, agentic.
- Status: active (latest Sonnet tier).
- Release: 2026-12-21. Retirement not sooner than 2027-12-21.
- License/serving model: proprietary API model.

> Source: https://platform.claude.com/docs/en/models/sonnet-5-6/overview
> Source: https://platform.claude.com/docs/en/about-claude/model-deprecations

## Context and capabilities

- 1M-token context; 128K maximum output.
- Text and image input, text output, tool use, multilingual.
- Adaptive thinking is always on. Default effort is `medium`.
- Comparative latency: Fast. Reliable knowledge cutoff: October 2026.

> Source: https://platform.claude.com/docs/en/models/sonnet-5-6/overview

## Price and billing conditions

- $2 input / $10 output per million tokens; cache writes $2.50 (5 minutes) / $4 (1 hour); cache read $0.10; Batch 50% off. Same rates as Sonnet 5.5.
- No fast mode is listed for Sonnet.

Prices checked 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

> Source: https://platform.claude.com/docs/en/about-claude/pricing
> Source: https://platform.claude.com/docs/en/build-with-claude/fast-mode

## Platform IDs

| Platform | Model ID |
|---|---|
| Claude API, Claude Platform on AWS, Google Cloud (Google managed and Anthropic managed) | `claude-sonnet-5-6` |
| Amazon Bedrock (bedrock-runtime only) | `global.anthropic.claude-sonnet-5-6` or `us.anthropic.claude-sonnet-5-6`; no EU, Japan or Australia profile |
| Microsoft Foundry | `claude-sonnet-5-6`, Azure-hosted and Anthropic-hosted |

Every Claude ID from the 4.6 generation on is a pinned snapshot, even without a date in the name.

> Source: https://platform.claude.com/docs/en/build-with-claude/claude-on-amazon-bedrock-legacy
> Source: https://platform.claude.com/docs/en/build-with-claude/claude-in-microsoft-foundry
> Source: https://platform.claude.com/docs/en/models/overview

## What changes from the 5.5 model

- Thinking cannot be turned off: `between_tools`, which Sonnet 5.5 accepts, returns a 400 error. Use `low` effort instead, and expect responses to start with thinking blocks that count toward the output limit.
- Default effort drops from `high` to `medium`. Set `high` explicitly if a workload relied on it.
- Editing the system prompt, tools or earlier messages while replaying thinking blocks returns a 400 error by default.
- A structured output or strict tool call that misses its schema can stop with `schema_enforcement_failed` (Bedrock returns an error instead), and most nonstandard schema keywords such as `nullable` return a 400 error.
- `computer_20251124` is rejected on every platform, Bedrock included; use `computer_toolset_20260801`.
- The 300K extended batch output header has no effect, so batch output is capped at the standard limit.
- Thinking summaries arrive after the reasoning ends instead of streaming during it.
- A request can carry 256 strict tools, up from 20.
- Its thinking blocks carry over only to Opus 5.6.
- The advisor tool no longer accepts Sonnet 5.5 as advisor.
- Anthropic says it can decline more biology and cryptography research requests than Sonnet 5.5.

> Source: https://platform.claude.com/docs/en/models/sonnet-5-6/whats-new-sonnet-5-6

## Selection tradeoffs

Anthropic positions it as its best combination of speed and intelligence for well-scoped coding, agent and enterprise work: bug fixes, targeted code generation, data analysis and tool use. Compare Opus 5.6 on the hard tail and Haiku 5.5 on simple high-volume work.

Stay on Sonnet 5.5 when an EU, Japan or Australia Bedrock profile, 300K batch output or turning up-front thinking off is a requirement. Unlike Opus 5.6, Anthropic's Sonnet 5.6 pages state no 30-day retention requirement.

### Limitations and unknowns

- Sampling parameters, forced tool use and prefill can return a 400 error.
- Behavior claims above are vendor-reported.
- Adoption evidence: Unknown; no comparable public usage metric for this model was inspected. Unknown is not zero.
- Partner platforms set their own prices and lifecycle dates. Integration steps belong to the `ai` plugin.

> Source: https://platform.claude.com/docs/en/models/sonnet-5-6/overview

## Sources

- https://platform.claude.com/docs/en/models/sonnet-5-6/overview
- https://platform.claude.com/docs/en/models/sonnet-5-6/whats-new-sonnet-5-6
- https://platform.claude.com/docs/en/models/overview
- https://platform.claude.com/docs/en/about-claude/pricing
- https://platform.claude.com/docs/en/about-claude/model-deprecations
- https://platform.claude.com/docs/en/release-notes/overview
- https://platform.claude.com/docs/en/build-with-claude/fast-mode
- https://platform.claude.com/docs/en/build-with-claude/claude-on-amazon-bedrock-legacy
- https://platform.claude.com/docs/en/build-with-claude/claude-in-microsoft-foundry

Fetched: 2026-12-25

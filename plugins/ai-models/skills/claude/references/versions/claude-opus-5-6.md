# Claude Opus 5.6

Canonical model ID: `claude-opus-5-6`

## Identity and status

- Provider: Anthropic.
- Family: `claude`.
- Catalog role: frontier, general, coding, agentic.
- Status: active (latest Opus tier).
- Release: 2026-12-21. Retirement not sooner than 2027-12-21.
- License/serving model: proprietary API model.

> Source: https://platform.claude.com/docs/en/models/opus-5-6/overview
> Source: https://platform.claude.com/docs/en/about-claude/model-deprecations

## Context and capabilities

- 1M-token context; 128K maximum output.
- Text and image input, text output, tool use, multilingual.
- Adaptive thinking is always on. Default effort is `medium`.
- Comparative latency: Moderate. Reliable knowledge cutoff: October 2026.

> Source: https://platform.claude.com/docs/en/models/opus-5-6/overview

## Price and billing conditions

- $4 input / $20 output per million tokens; cache writes $5 (5 minutes) / $8 (1 hour); cache read $0.20; Batch 50% off. Same rates as Opus 5.5.
- Fast mode is offered only on Google Cloud (Anthropic managed at $8/$40; Google managed at Google's price). On other platforms `speed: "fast"` returns an error; Opus 5.5 keeps fast mode there.

Prices checked 2026-12-26: https://platform.claude.com/docs/en/about-claude/pricing

> Source: https://platform.claude.com/docs/en/about-claude/pricing
> Source: https://platform.claude.com/docs/en/build-with-claude/fast-mode

## Platform IDs

| Platform | Model ID |
|---|---|
| Claude API, Claude Platform on AWS, Google Cloud (Google managed and Anthropic managed) | `claude-opus-5-6` |
| Amazon Bedrock (bedrock-runtime only) | `global.anthropic.claude-opus-5-6` or `us.anthropic.claude-opus-5-6`; no EU, Japan or Australia profile |
| Microsoft Foundry | `claude-opus-5-6`, hosted on Anthropic only (no Azure-hosted option) |

Every Claude ID from the 4.6 generation on is a pinned snapshot, even without a date in the name.

> Source: https://platform.claude.com/docs/en/build-with-claude/claude-on-amazon-bedrock-legacy
> Source: https://platform.claude.com/docs/en/build-with-claude/claude-in-microsoft-foundry
> Source: https://platform.claude.com/docs/en/models/overview

## What changes from the 5.5 model

- **Data retention:** 30-day retention is required unless the organization is eligible to use the model with zero data retention. Requests that do not qualify fail (400 on the Claude API). Opus 5.5 has no such requirement.
- Editing the system prompt, tools or earlier messages while replaying thinking blocks returns a 400 error by default.
- A structured output or strict tool call that misses its schema can stop with `schema_enforcement_failed` (Bedrock returns an error instead), and most nonstandard schema keywords such as `nullable` return a 400 error.
- `computer_20251124` is rejected on every platform, Bedrock included; use `computer_toolset_20260801`.
- The 300K extended batch output header has no effect, so batch output is capped at the standard limit.
- Thinking summaries arrive after the reasoning ends instead of streaming during it.
- A request can carry 256 strict tools, up from 20.
- Its thinking blocks are not readable by other models and are tied to the producing account or a linked one.
- Anthropic says it may decline some biology, frontier LLM development and cryptography or math research requests that Opus 5.5 answers.

> Source: https://platform.claude.com/docs/en/models/opus-5-6/whats-new-opus-5-6

## Selection tradeoffs

Anthropic's models overview says to start here for most workloads. Choose it for long-running coding agents, large refactors, vision-heavy work and computer use. Compare Fable 5.2 only when Opus at higher effort still misses the bar, and Sonnet 5.6 when tasks are well scoped.

Stay on Opus 5.5 when zero data retention, Azure hosting on Foundry, an EU, Japan or Australia Bedrock profile, fast mode outside Google Cloud, or 300K batch output is a requirement.

### Limitations and unknowns

- Sampling parameters, forced tool use and prefill can return a 400 error.
- Behavior claims above are vendor-reported.
- Adoption evidence: Unknown; no comparable public usage metric for this model was inspected. Unknown is not zero.
- Partner platforms set their own prices and lifecycle dates. Integration steps belong to the `ai` plugin.

> Source: https://platform.claude.com/docs/en/models/opus-5-6/overview

## Sources

- https://platform.claude.com/docs/en/models/opus-5-6/overview
- https://platform.claude.com/docs/en/models/opus-5-6/whats-new-opus-5-6
- https://platform.claude.com/docs/en/models/overview
- https://platform.claude.com/docs/en/about-claude/pricing
- https://platform.claude.com/docs/en/about-claude/model-deprecations
- https://platform.claude.com/docs/en/release-notes/overview
- https://platform.claude.com/docs/en/build-with-claude/fast-mode
- https://platform.claude.com/docs/en/build-with-claude/claude-on-amazon-bedrock-legacy
- https://platform.claude.com/docs/en/build-with-claude/claude-in-microsoft-foundry

Fetched: 2026-12-25

# Cursor / Grok Build models, plans, and cost mechanics

Read this when explaining usage pools, choosing an Auto mode, deciding whether Max Mode applies, estimating third-party model cost, or mapping a feature to a plan tier.

Figures are as fetched on 2026-12-14 (replacing the 2026-08-05 snapshot) and are the kind of thing that changes — restate them as "as of 2026-12-14" and point users at `grok.com/pricing` (`cursor.com/pricing` redirects there) for current numbers. Cursor was acquired by SpaceX in August 2026; the docs now brand the product **Grok Build**, sold as part of **The X Subscription**.

For cross-vendor model capability comparison and tier selection independent of Cursor, use the `model-selection` sibling skill.

## Plans

> Source: https://docs.grok.com/build/agents-window/models-and-pricing
> Source: https://grok.com/pricing

| Plan | Price (monthly, personal) | Included usage | Third-party models |
|---|---|---|---|
| Free | $0 | Limited Agent and Chat | Not available |
| Plus | $8 | Base pool; Grok 4.7/4.6/4.5 and Composer 2.5 at fixed settings (Fast off, medium effort, Grok 4.7 at 256k); no Auto, Cloud Agents, Automations, Bugbot, Origin | Not available |
| Premium | $30 | 4x Plus; adds Cloud Agents, Automations, Origin code hosting, Bugbot, Grok Bot | API list price from prepaid credit |
| Super | $100 | 15x Plus, priority access at peak | API list price from prepaid credit |
| Ultra | $200 | 50x Plus, earliest access to new models | API list price from prepaid credit |
| Teams | per seat, matches the seat tier | | API list price plus the Grok Build Token Rate on eligible models |
| Enterprise | custom, pooled | | API list price plus the Grok Build Token Rate on eligible models |

Paid plans share **one weekly-refreshing pool** across the editor Agent, the Grok Build TUI, Cloud Agents, Grok Bot, and the Grok apps; remaining usage shows in editor settings and at grok.com/dashboard.

**Legacy plans** (Pro $20, Pro+, Ultra, Start, Teams Standard/Premium) "keep working as they are, with two monthly usage pools and on-demand usage"; Max Mode applies only to them. The August figures for those plans (Pro $20 with $20 third-party usage, Pro Plus $60/$70, Ultra $200/$400, Teams $40/$120) were not re-listed on the current page and are unconfirmed.

## Included models and third-party list prices

> Source: https://docs.grok.com/build/agents-window/models-and-pricing

**Included pool**: Composer 2.5 (SpaceXSI; $0.50 in / $2.50 out per 1M), Grok 4.5 ($2 / $6), Grok 4.6 ($2 / $6), Grok 4.7 ($2 / $6; 500k-context variant $4 / $12; long context above 256k input bills at 2x; Fast mode 2x). Each has a Fast variant at higher rates. Grok 4.7 launched 2026-09-21.

**Third-party list prices (per 1M tokens, input / output)**: Claude Fable 5.2 $8 / $40, Claude Opus 5.5 $4 / $20, Claude Sonnet 5.5 $2 / $10, Claude Haiku 5.5 $0.10 / $0.50 (5x above 100k input), GPT-6 Astra $10 / $50, GPT-6 Sol $2 / $10, GPT-6 Luna $0.10 / $0.50, GPT-6.1 Sol $2 / $10, GPT-6.1 Terra $1 / $5, GPT-6.2 Astra $8 / $40, GPT-6.2 Sol $2 / $10, GPT-6.3 Astra $8 / $40, Gemini 3.8 Flash $0.75 / $3.75, Gemini 4 Argon/Carbon $4 / $20, Gemini 4 Hydrogen $1.50 / $7.50, Gemini 4 Neon $3 / $15, Gemini 3.1 Pro $2 / $12, Muse Wonder (Meta) $4 / $20, Muse Ember 1.1 (Meta) free through 2026-12-15 4:00 PM PST then $0.07 / $0.35. OpenAI long context above 272k input bills 2x input and 1.5x output; Opus 5.5 and Sonnet 5.5 support up to 1M tokens at the same rates. Regional/US-only endpoints are +10%.

**Older models** (Claude 4.x, Fable 5/5.1, Opus 4.8/5, Gemini 3.x, DeepSeek V4.1 Flash, GLM 5.2, ...) no longer appear in the list but some are still pickable at the listed rates. Per-model context-window sizes beyond those stated above remain unverified.

## Max Mode

> Source: https://docs.grok.com/build/agents-window/models-and-pricing

"Max Mode" applies only to **legacy request-based plans**, billed at the model's API rate **plus 20%** (carried over from the August docs; the +20% figure was not re-stated on the current page). On those plans most current frontier models (Fable 5.2, Opus 5.5, Sonnet 5.5, GPT-6.x, Opus 5.5 fast) **require** Max Mode. If a user on a current plan asks, it does not apply; the equivalent is the Token Rate on Teams/Enterprise.

## Auto and Router

> Source: https://cursor.com/changelog (2026-07-22 "Cursor Router")

Select **Auto**, then choose how the router optimizes: **Cost, Balance, or Intelligence**; per-request classification by task type and complexity; routed model can be shown or hidden (hidden by default); soft and hard enforcement for standardizing a team on Auto. Docs now say "Grok Build Router" picks among included and third-party models on Teams/Enterprise. The older names (Auto Cost / Auto Balance / Auto Intelligence) and the Cost mode's flat-rate/Token-Rate exemption were not re-confirmed.

## Additional cost factors

- **Grok Build Token Rate** (Teams/Enterprise) — surcharge on eligible third-party models; the August figure of $0.25 per million tokens was not re-confirmed.
- **Regional data residency** — **10% uplift** on eligible models (US-only residency).
- **Cloud Agents** — billed at the selected model's rates; set a spend limit on first activation (August docs; not re-confirmed).

## Unverified

- Exact Teams seat prices on the new plan structure (grok.com/pricing Teams tab not captured).
- Whether the Token Rate is still $0.25/M tokens.
- Whether Cloud Agent spend-limit wording is unchanged.

## Sources

- https://docs.grok.com/build/agents-window/models-and-pricing
- https://grok.com/pricing
- https://cursor.com/changelog
- https://cursor.com/blog/joining-spacex

Fetched: 2026-08-05

Re-verified 2026-12-14: https://docs.grok.com/build/agents-window/models-and-pricing (cursor.com/docs/models and /models-and-pricing.md redirect here), https://grok.com/pricing (cursor.com/pricing redirects here), https://cursor.com/changelog, https://cursor.com/blog/joining-spacex

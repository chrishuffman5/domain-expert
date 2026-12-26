# Cursor / Grok Build models, plans, and cost mechanics

Read this when explaining usage pools, choosing an Auto mode, deciding whether Max Mode applies, estimating third-party model cost, or mapping a feature to a plan tier.

Figures are as of 2026-12-25 and change often; restate them with that date and point users at `grok.com/pricing` (`cursor.com/pricing` redirects there) for current numbers. Cursor was acquired by SpaceX in August 2026; the docs brand the product **Grok Build**, sold as part of **The X Subscription**.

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

Prices checked 2026-12-02: https://grok.com/pricing

Paid plans share **one weekly-refreshing pool** across the editor Agent, the Grok Build TUI, Cloud Agents, Grok Bot, and the Grok apps; remaining usage shows in editor settings and at grok.com/dashboard.

**Legacy plans** (Pro $20, Pro+, Ultra, Start, Teams Standard/Premium) "keep working as they are, with two monthly usage pools and on-demand usage"; Max Mode applies only to them. The August figures for those plans (Pro $20 with $20 third-party usage, Pro Plus $60/$70, Ultra $200/$400, Teams $40/$120) were not re-listed on the current page and are unconfirmed.

## Included models and third-party list prices

> Source: https://docs.grok.com/build/agents-window/models-and-pricing

**Included pool**: Composer 2.5 (SpaceXSI; $0.50 in / $2.50 out per 1M), Grok 4.5 ($2 / $6), Grok 4.6 ($2 / $6), Grok 4.7 ($2 / $6; 500k-context variant $4 / $12; long context above 256k input bills at 2x; Fast mode 2x). Each has a Fast variant at higher rates. Grok 4.7 launched 2026-09-21.

**Third-party list prices (per 1M tokens, input / output)**: Claude Fable 5.2 $8 / $40, Claude Opus 5.6 $4 / $20, Claude Opus 5.5 $4 / $20, Claude Sonnet 5.6 $2 / $10, Claude Sonnet 5.5 $2 / $10, Claude Haiku 5.5 $0.10 / $0.50 (5x above 100k input), GPT-6 Astra $10 / $50, GPT-6 Sol $2 / $10, GPT-6 Luna $0.10 / $0.50, GPT-6.1 Sol $2 / $10, GPT-6.1 Terra $1 / $5, GPT-6.2 Astra $8 / $40, GPT-6.2 Sol $2 / $10, GPT-6.3 Astra $8 / $40, Gemini Helium $1.50 / $7.50, Gemini 3.8 Flash $0.75 / $3.75, Gemini 4 Argon/Carbon $4 / $20, Gemini 4 Hydrogen $1.50 / $7.50, Gemini 4 Neon $3 / $15, Gemini 3.1 Pro $2 / $12, Muse Wonder (Meta) $4 / $20, Muse Ember 1.1 (Meta) $0.07 / $0.35 (its free period ended 2026-12-15; the table may still say Free). Fast mode costs 2x on Claude Opus 5.6 and GPT-6.x. OpenAI long context above about 272k input bills 2x input and 1.5x output. Claude Opus 5.6 defaults to 300k context, up to 1M in Max Mode, 128k max output; Sonnet 5.6 reaches 1M with no surcharge. Regional/US-only endpoints are +10%.

Prices checked 2026-12-25: https://docs.grok.com/build/agents-window/models-and-pricing

**Older models** (Claude 4.x, Fable 5/5.1, Opus 4.8/5, Gemini 3.x, Kimi K2.7 Code, Kimi K3, DeepSeek, GLM, ...) are listed separately or dropped; some are still pickable. Per-model context-window sizes beyond those stated above remain unverified.

## Max Mode

> Source: https://docs.grok.com/build/agents-window/models-and-pricing

"Max Mode" applies only to **legacy request-based plans**, billed at the model's API rate **plus 20%**. On those plans some capabilities (Fast mode and 1M context on Claude Opus 5.6, for example) require it. It does not apply to current plans; the equivalent surcharge is the Token Rate on Teams/Enterprise.

## Auto and Router

> Source: https://cursor.com/changelog (2026-07-22 "Cursor Router")

Select **Auto**, then choose how the router optimizes: **Cost, Balance, or Intelligence**; per-request classification by task type and complexity; routed model can be shown or hidden (hidden by default); soft and hard enforcement for standardizing a team on Auto. Docs now say "Grok Build Router" picks among included and third-party models on Teams/Enterprise. The older names (Auto Cost / Auto Balance / Auto Intelligence) and the Cost mode's flat-rate/Token-Rate exemption were not re-confirmed.

## Additional cost factors

- **Grok Build Token Rate** (Teams/Enterprise) — $0.25 per million tokens on eligible third-party requests; it does not apply to included models or Cost mode, and models with cache reads under $0.10 per million are exempt.
- **Regional data residency** — **10% uplift** on eligible models (US-only residency).
- **Cloud Agents** — billed at the selected model's rates; set a spend limit on first activation (August docs; not re-confirmed).

Prices checked 2026-12-25: https://docs.grok.com/build/agents-window/models-and-pricing

## Unverified

- Exact Teams seat prices on the new plan structure (grok.com/pricing Teams tab not captured).
- Whether Cloud Agent spend-limit wording is unchanged.

## Sources

- https://docs.grok.com/build/agents-window/models-and-pricing
- https://grok.com/pricing
- https://cursor.com/changelog
- https://cursor.com/blog/joining-spacex

Fetched: 2026-08-05

Re-verified 2026-12-14: https://docs.grok.com/build/agents-window/models-and-pricing (cursor.com/docs/models and /models-and-pricing.md redirect here), https://grok.com/pricing (cursor.com/pricing redirects here), https://cursor.com/changelog, https://cursor.com/blog/joining-spacex

Re-verified 2026-12-25: https://docs.grok.com/build/agents-window/models-and-pricing, https://docs.grok.com/build/agents-window/models/claude-opus-5-6, https://grok.com/pricing (plan names and prices).

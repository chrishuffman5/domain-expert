# Jev 1.16 (newest release)

Read this when you are pinning `jev-1.16.0`, migrating from 1.14 or 1.13, pricing a job around the introductory rate, or choosing between the global and US-only endpoints. SDK release tables are in `jev-1.14.md`.

## Model

> Source: https://docs.typesafe.ai/models
> Source: https://docs.typesafe.ai/changelog
> Source: https://typesafe.ai/blog/jev-1-16 (vendor blog)

As of 2026-12-25, `jev-1.16.0` (released 2026-12-16) is the newest Jev release.

| | Value |
|---|---|
| Model id | `jev-1.16.0` |
| Aliases | `jev-preview` points to it; `jev-latest`, the SDK default, still points to `jev-1.14.0` |
| Support | first **LTSafe** model: guaranteed through at least 2028-12-16, at least 12 months' notice before retirement |
| Price | standard $0.042 per 1M input, output free. Introductory $0.021 through 2026-12-31 (UTC); standard from 2027-01-01 |
| Context | 64k per request, 32k per question; 262k with `TypeSafe-Danger-Zone-Long-Context: true` |
| Input | text, PNG/JPEG images; no audio or video |
| Question types | Choice, Score, Noul, Box |

Prices checked 2026-12-26: https://docs.typesafe.ai/models

Vendor-stated changes: better numerical verification (unit conversions, date formats, expiry checks), stronger separation of instructions from untrusted text and more resistance to prompt injection, better tracking of details in long lists and logs, less reliance on keyword triggers, better visual fidelity including counting objects.

- **Ask for it by versioned id.** The SDK default and `jev-latest` do not reach it.
- **Re-tune thresholds before moving.** TypeSafe calls 1.16 a strict improvement for almost all uses, except systems with thresholds tuned to older models.
- The improvements are vendor claims with no published benchmarks. Keep computing arithmetic and date comparisons in code, and keep jev out of the sole-security-gate role.
- Images and long context remain "Danger-Zone" features.
- No 1.16-specific jaggedness page exists; the unversioned `/model-jaggedness` page applies.

## Lifecycle of older models

> Source: https://typesafe.ai/blog/jev-1-16 (vendor blog)

- Deprecation notices for 1.13 and 1.14 are expected within a month of 2026-12-16, barring surprises. No dates are set.
- 1.15.0 was internal and never released.

## Endpoints and processing region

> Source: https://typesafe.ai/blog/jev-1-16 (vendor blog)
> Source: https://docs.typesafe.ai/models

- `api.us.typesafe.ai` processes in the US only and costs 1.1 times the model's token rate.
- **`api.typesafe.ai` starts processing in the EU and APAC as well as the US in mid-January 2027**, no earlier than 2027-01-16. If requests must stay in the US, set the SDK base URL (or `TYPESAFE_BASE_URL`) to `https://api.us.typesafe.ai` before then.

## Gateways

> Source: https://vercel.com/changelog/typesafe-ais-jev-1-16-now-available-on-ai-gateway
> Source: https://www.netlify.com/changelog/typesafe-jev-1-16-0-ai-gateway/
> Source: https://docs.databricks.com/aws/en/release-notes/unity-gateway/

- Vercel AI Gateway: `typesafe-ai/jev-1.16.0`, $0.021 during the introductory period.
- Netlify AI Gateway: `jev-1.16.0`, half price through 2026-12-31.
- Databricks Unity Gateway: TypeSafe AI Jev 1.16.0 since 2026-12-16, behind the "TypeSafe AI Models" preview.
- Other routes: see `../purchase-routes.md`; check each for 1.16 before pinning it.

Prices checked 2026-12-18: https://vercel.com/ai-gateway/models

Fetched: 2026-12-25

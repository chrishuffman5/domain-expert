# TabPFN-4

## Identity and status

Prior Labs' technical reports page lists "TabPFN-4: The next step for predictive intelligence" dated 19 Nov 2026, saying the model has finished training; the homepage banner says TabPFN-4 is live. The docs changelog says "Today, we're releasing TabPFN-4" without a date. The hosted API default is TabPFN-4, selected with `model_path="v4_default"` (REST), `create_default_for_version("v4")` (Python client) or by leaving the path unset; `model_version="v4"` is used with `estimate_cost()`. Thinking is a mode on TabPFN-4 (`thinking_mode=True`, client >= 0.11.2), not a separate checkpoint. The models page lists "TabPFN-4 Base / Plus" and "TabPFN-4-Thinking" as variants; the pricing page names TabPFN-4, TabPFN-4-Thinking and TabPFN-4-Plus. The changelog page does not mention a Plus variant (sources differ on naming). Docs inconsistency: the November 2026 changelog page does not mention TabPFN-4 and still names TabPFN-3.5-Thinking as the newest.

> Source: https://priorlabs.ai/technical-reports
> Source: https://docs.priorlabs.ai/changelog/tabpfn-4.md
> Source: https://docs.priorlabs.ai/models/selecting-model-version.md
> Source: https://priorlabs.ai/pricing

## Task and scale

Supervised classification and regression. Limits per the models page: TabPFN-4 Base/Plus up to 10,000,000 training rows and 23,000 columns; TabPFN-4-Thinking up to 1,100,000 rows. The changelog states a 20.48 billion cell cap (2,048 columns at 10M rows), KV-cache fits (`fit_mode="fit_with_cache"`) up to 4 million rows, 160 classes, up to 100x faster prediction than TabPFN-3.5 on large tables (vendor claim). New: `sample_weight` and `label_reliability` in `fit()`, `zero_inflated` regression preset, `group_col` with a `grouped` preset, Thinking quantile predictions (regressors fit after 2026-11-01), `cross_val_predict()`. Vendor benchmark claims (99% win rate over classic ML with Thinking, #1 on BeyondArena) are unverified marketing figures.

> Source: https://docs.priorlabs.ai/changelog/tabpfn-4.md
> Source: https://docs.priorlabs.ai/models.md
> Source: https://priorlabs.ai/

## License, availability and cost

API-exclusive at launch: open weights and VPC/private cloud are "coming soon" (not released). The only published open weights are TabPFN-3.5 (non-commercial). The license for TabPFN-4 is not stated; the API is governed by Prior Labs Terms of Service, and the pricing page says the free API tier (includes TabPFN-4-Plus with Thinking) allows commercial use within the Terms, subject to daily and monthly limits. Metering is in tokens, not dollars: default pools 5,000,000 tokens/day and 5,000,000/month (20,000,000 for the first 14 days on a new standard account); minimum 10,000 tokens per billable operation, with 12,000 announced for standard TabPFN-4 predictions and cache builds. No per-token dollar price is published; Pro and Max are contact-sales. Migration: `pip install --upgrade "tabpfn-client>=0.11.2"`; pin `model_path="v3.5_default"` to stay on 3.5; refit saved regressors from `tabpfn` 9.x or earlier.

> Source: https://docs.priorlabs.ai/changelog/tabpfn-4.md
> Source: https://docs.priorlabs.ai/api/metering.md
> Source: https://priorlabs.ai/pricing
> Source: https://docs.priorlabs.ai/models.md

## Adoption evidence and limits

Prior Labs' homepage showed about 9K GitHub stars and about 5M downloads (per pepy.tech) on 2026-12-14; these are family-level, undated-window proxies, not TabPFN-4 usage.

> Source: https://priorlabs.ai/

## Sources

- https://priorlabs.ai/
- https://priorlabs.ai/technical-reports
- https://priorlabs.ai/pricing
- https://docs.priorlabs.ai/changelog/tabpfn-4.md
- https://docs.priorlabs.ai/models.md
- https://docs.priorlabs.ai/models/selecting-model-version.md
- https://docs.priorlabs.ai/api/metering.md
- https://github.com/PriorLabs/TabPFN

Fetched: 2026-12-14
Re-verified 2026-12-25: https://docs.priorlabs.ai/models.md (TabPFN-4 still the API default; no TabPFN-4 weights or license listed), https://github.com/PriorLabs/TabPFN (local default still TabPFN-3.5). tabpfn-client latest is 0.11.6 (https://pypi.org/pypi/tabpfn-client/json).

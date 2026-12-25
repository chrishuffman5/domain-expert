# TabICLv2

## Identity and status

The official Soda/Inria repository identifies itself as the implementation for TabICLv2 and TabICL. It describes TabICLv2 as a tabular model for classification and regression. TabICLv2 code was first released as v2.0.0 on 2026-02-12 (PyPI upload date; checkpoints `tabicl-classifier-v2-20260212.ckpt` and `tabicl-regressor-v2-20260212.ckpt`). The latest package release is v2.2.1, uploaded to PyPI on 2026-12-04 (bug fixes, faster fitting on wide tables); v2.2.0 was 2026-09-02, v2.1.0 2026-04-21 added SHAP explanations, v2.1.1 added fine-tuning, v2.0.2 added TabICLForecaster. No TabICLv3 or newer model was found. The GitHub releases page shows no year, so years come from PyPI.

> Source: https://github.com/soda-inria/tabicl
> Source: https://github.com/soda-inria/tabicl/releases
> Source: https://pypi.org/pypi/tabicl/json

## Task and scale

The repository documents supervised classification and regression, pip installation, scikit-learn-compatible estimators, and a fit/predict path using a pretrained transformer. It reports benchmark results across 300 to 100,000 training samples and up to 2,000 features. Larger datasets such as 500K samples may use CPU/disk offloading, with possible accuracy degradation. These are project-reported ranges, not universal performance guarantees.

> Source: https://github.com/soda-inria/tabicl

## License, availability, and price

The repository LICENSE file is BSD 3-Clause; `src/tabicl/forecast` is Apache-2.0 (derived from TabPFN-TS). Separate checkpoint terms were not checked. The code and weights are publicly available for local Python use. The inspected model card says the checkpoint is not deployed by any Inference Provider [UNVERIFIED]. No public hosted inference price was found in inspected pages.

> Source: https://github.com/soda-inria/tabicl
> Source: https://github.com/soda-inria/tabicl/blob/main/LICENSE

## Adoption evidence and unknowns

The official repository displayed 1.4k stars on 2026-10-16 and about 1.5k on 2026-12-14. Stars indicate cumulative project interest, not active deployments or prediction volume. The Hugging Face card states downloads are not tracked and no inference provider deploys the model [UNVERIFIED]. No direct usage telemetry was identified.

> Source: https://github.com/soda-inria/tabicl

## Sources

- https://pypi.org/pypi/tabicl/json
- https://github.com/soda-inria/tabicl
- https://github.com/soda-inria/tabicl/releases
- https://github.com/soda-inria/tabicl/blob/main/LICENSE
- https://arxiv.org/abs/2602.11139

Fetched: 2026-10-16
Re-verified 2026-12-14: https://github.com/soda-inria/tabicl, https://github.com/soda-inria/tabicl/releases, https://pypi.org/pypi/tabicl/json (release year 2026-02-12, latest v2.2.1 on 2026-12-04, license BSD-3-Clause for the main package; src/tabicl/forecast is Apache-2.0 derived from TabPFN-TS). Hugging Face card and arXiv paper not re-fetched.
Re-verified 2026-12-25: https://github.com/soda-inria/tabicl, https://github.com/soda-inria/tabicl/blob/main/LICENSE, https://pypi.org/pypi/tabicl/json (latest still v2.2.1)

# Changelog

## 1.3.1 — 2026-12-26

- Every price now carries the date it was checked and the vendor page it came from. Priced catalog rows gain `pricing_checked` and `pricing_source`, and `validate_catalog.py` rejects a price without them.
- Corrected: `gpt-5.6-sol` reference back to the $5/$0.50/$30 list price; Batch, Flex and Priority rates added for `gemini-helium` and `gemini-4-neon`; the unconfirmed Contributor tier removed from `gemini-4-hydrogen`.

## 1.3.0 — 2026-12-25

- Fold the unreleased 1.2.0 refresh below into main's encryption work, and check every family again for newer releases. The catalog goes from 88 to 103 model identities (16 added, 1 removed); evidence split is 5 observed / 45 proxy / 53 unknown.
- Added: `claude-opus-5-6`, `claude-sonnet-5-6`, `gemini-helium`, `gemini-4-neon`, `gemini-transcribe-1`, `mistral-5-nano`, `mistralai/NemoChonk-Flash-422B-A24B-Preview` (API `mistral-5-flash`), `muse-wonder-1.0`, `muse-spark-1.3`, `muse-ember-1.1`, `meta-models/Muse-Glimmer-1.5-30B`, `amazon.nova-2-5-sonic`, `kimi-k3.2-flash`, `jev-1.16.0`, `nvidia/NVIDIA-Nemotron-3.5-Decision-8B-BF16` and `guardian-1-decider`.
- Removed: `gemini-4-argon`, which Google now routes to `gemini-4-carbon`. Its version file stays as a lifecycle note.
- Status and fact changes: Opus 5.5 and Sonnet 5.5 are superseded; `deepseek-flash` now serves V4.1-Flash-1214; GLM-5.4 weights are published; the December 11 OpenAI shutdowns and the fine-tuning API shutdown are recorded as done; Phi-4 and Phi-4 Multimodal leave Foundry hosting on 2027-01-17.
- Vendor forum links and a personal Hugging Face account from the 1.2.0 refresh are left out. Kimi and Grok pages keep the vetted `platform.moonshot.ai` and `docs.x.ai` hosts, which redirect to the vendors' new hosts.
- Generate the README catalog tables from `catalog.json`, fixing role cells that printed as Python lists.

## 1.2.0 — 2026-12-14

- Re-verify all 23 families against official sources and raise the catalog from 63 to 88 model identities (28 added, 3 removed). `validate_catalog.py` and its regression test now expect 88 rows; evidence split is 5 observed / 41 proxy / 42 unknown. Catalog `as_of` is 2026-12-14.
- Added: `qwen4-max`, `Qwen/Qwen4-35B-A3B`, `glm-5.4`, `kimi-k3.1-pro`, `MiniMax-M4`, `MiniMax-M3.1-Flash`, `doubao-seed-2-1-pro-260915`, `gpt-6.3-astra`, `gpt-6.2-sol`, `gemini-4-carbon`, `gemini-4-hydrogen`, `gemini-4-live`, `grok-4.3`, `us.amazon.ergo-1.0`, `pplx-decider-v1.3`, `pplx-decider-flash-v1.3`, `TabPFN-4`, `mistralai/Mistral-Large-4-1T-A52B`, `meta-models/Muse-Spark-Open-816B-A42B`, `meta-models/Muse-Glimmer-30B`, `microsoft/Phi-4-reasoning-vision-15B`, `ibm-granite/granite-4.2-30b`, `ibm-granite/granite-4.2-8b`, two NVIDIA Nemotron 3.5 checkpoints and three more Gemma 4 sizes. Each has a version reference.
- Removed: `grok-build-0.1` (end of life 2026-11-19) and the redundant `gpt-6-sol` and `gpt-6.1-sol` rows (still served, superseded by `gpt-6.2-sol` at the same price).
- Status changes on existing rows: `qwen3.8-max`, `glm-5.3`, `kimi-k3`, `MiniMax-M3`, `gpt-6-astra`, `pplx-decider-v1.1-27b`, `TabPFN-3.5` (hosted default) and `doubao-seed-2-1-pro-260628` are superseded; `gemini-4-argon` is deprecated and reroutes to `gemini-4-carbon` from 2026-12-15; `kimi-k2.7-code` is deprecated; Mistral Large 3 is deprecated on the API. The `gpt-5.6-sol` promotion ended ($5/$30 again) and `gemini-3.8-flash` is $0.75/$3.75 through 2026-12-31.
- No newer model found for Claude, DeepSeek, Cohere Command, Jev, TabICL or gpt-oss; those rows were re-verified only.
- Family skills updated for the new tiers; five trigger-eval prompts now name current models.
- Two Seed rows (`dola-seed-2-1-turbo-260628`, `ByteDance-Seed/Seed-OSS-36B-Instruct`) keep their 2026-10-16 retrieval date.

## 1.1.1 — 2026-11-13

- Rename the `jev-system-one` skill to `jev` (invoke as `/ai-models:jev`). Its catalog `family`, version-reference path, trigger evals, specialist knowledge map, README section and the tabpfn/tabicl boundary clauses follow the rename. API/SDK integration still routes to `ai:jev`.

## 1.1.0 — 2026-11-13

- Raise the catalog from 60 to 63 model identities: add `claude-fable-5-2` (released 2026-11-09, $8/$40), `gpt-6.1-terra` (2026-10-26, $1/$5) and `gpt-6-sol` (2026-09-22, missing from the 1.0.0 snapshot). `validate_catalog.py` and its regression test now expect 63 rows; evidence split is 5 observed / 19 proxy / 39 unknown.
- Re-verify every Claude, GPT and gpt-oss row against first-party docs and cloud catalogs (`retrieved` 2026-11-13). Fable 5.1 is now superseded but still Active; Sonnet 5.5 cache read is $0.10 and its release date is 2026-09-28; Haiku 5.5's release date is 2026-10-07; Opus 5.5 fast mode is GA. GPT rows now carry current pricing-page rates, including the gpt-5.6-sol $4/$20 promotion through 2026-11-30 (the changelog said "at least through November 21") and the Ultrafast tier. The gpt-6-astra release date conflict (OpenAI 2026-09-29 vs Azure 2026-09-03) is kept visible.
- Add version references `claude-fable-5-2.md`, `gpt-6-sol.md` and `gpt-6-1-terra.md`, and regenerate the other Claude, GPT and gpt-oss references with platform IDs, lifecycle dates and per-section sources.
- `claude` skill: Fable 5.2 guidance, limited-access Mythos 5.2/5.1 notes, API version `2026-10-21` sampling-parameter removal, a deprecation/replacement table (Sonnet 4.5 retires 2026-11-30, Opus 4.8 fast mode removed 2026-11-30) and per-cloud model IDs. `gpt` skill: GPT-6.1 Terra and GPT-6 Sol routing, Decisions API, specialist/limited-access models (cyber, Rosalind, image 2.5/2.6, live/realtime/transcribe) without catalog rows, the shutdown table with current replacements, and cloud availability. `gpt-oss` skill: no new gpt-oss release; Bedrock/Foundry routes noted.
- Update the `claude` positive trigger eval for Fable 5.2.

## 1.0.1 — 2026-11-13

- Refresh the Jev catalog identity from `jev-1.13.0` to `jev-1.14.0`: `jev-latest` and `jev-preview` both resolve to 1.14.0 per the official models page; add Box (beta) and image inputs, keep default 64k/32k context with the opt-in 262k header.
- Replace the `jev-1-13-0.md` version reference with `jev-1-14-0.md` (1.13 differences are in its changelog section); update `jev-system-one` lifecycle guidance to pin versions rather than rely on aliases.
- Move catalog `as_of` to 2026-11-13 (only the Jev row was re-retrieved; other rows keep 2026-10-16).

## 1.0.0 — 2026-10-16

- Add a source-traced, popularity-weighted catalog of 60 model identities, grouped into model-family skills with individual model references.
- Include frontier, reasoning, coding, open-weight and specialist decision-model coverage, including TypeSafe Jev.
- Add a specialist agent, trigger-eval cases, selection methodology and deterministic catalog validation.

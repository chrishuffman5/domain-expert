# Authentication, plans, quotas, terms

Load this for sign-in failures, choosing an auth mode (OAuth, Google Cloud project, WIF, Pay As You Go, Gemini API key, ADC), keyring errors, Workspace accounts, quota questions and Terms of Service limits.

## Auth modes at a glance
> Source: https://antigravity.google/docs/install
> Source: https://antigravity.google/docs/enterprise
> Source: https://antigravity.google/docs/pay-as-you-go
> Source: https://antigravity.google/docs/business/authentication

| Mode | How to enable | Quota / billing | Notes |
|---|---|---|---|
| Google OAuth (personal) | `agy` or `agy login`, choose **Google OAuth** | Plan quota (Free, Plus, Pro, Ultra) | Tokens in OS keyring |
| Google Cloud project, Subscription | **Use a Google Cloud project** > **Continue with Google Cloud** > **Subscriptions** | Gemini Enterprise Standard/Plus seat, or Gemini Enterprise Pay-as-you-go license | Project + location saved under `gcp` in settings.json |
| Google Cloud project, Pay As You Go | same, then **Pay As You Go** | Per token on your Cloud project | Needs CLI 1.4.11+ (App 2.31.0+) |
| WIF / BYOID | **Use a Google Cloud project** > **Use advanced SSO config**, paste provider at `SSO Endpoint:` | License-based | Never pick **Continue with Google Cloud** for WIF: it can route to the wrong tenant or give `PERMISSION_DENIED` |
| Gemini API key | `"modelProvider": "gemini"` in settings.json AND `export GEMINI_API_KEY=...` | Gemini Developer API billing | CLI only; see below |
| ADC | `gcloud auth application-default login --project {GCP_PROJECT}` then `export AGY_ADC_AUTH=true` | Cloud project | Headless/enterprise; see below |

- Unified auth: one auth layer across App, CLI and IDE. The CLI stores tokens in the OS keyring (Keychain, Secret Service/D-Bus, Windows Credential Manager); a file-backed fallback is used when the keyring is unavailable, over SSH, or for `agy remote-control` daemons.
- Menu labels change between versions; the current business authentication page also shows **Use a Google Cloud project ID** and **Use Advanced SSO** (`SSO Endpoint`). Follow what the installed CLI shows.
- After a prior sign-in, choose **Other sign-in options** first to reach the Cloud-project path. Switch accounts with `/logout`, then sign in again.

## Shell-level sign-in commands
> Source: https://antigravity.google/docs/cli/reference
> Source: https://antigravity.google/docs/install

- `agy login` signs in; `agy login --no-browser` prints a URL and accepts a pasted authorization code (use over SSH or headless).
- `agy login --status` exits 0 if signed in, 1 otherwise. `--no-browser` and `--status` cannot be combined.
- `agy logout` (same as `/logout`) clears keyring profiles.
- Over SSH the CLI detects the session and runs a URL/code loop automatically.
- Headless/CI with no cached credentials exits with `authentication required` instead of hanging. The exit code for that case: docs do not state it.

## Gemini API key mode (CLI only)
> Source: https://antigravity.google/docs/install
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

```json
{ "modelProvider": "gemini" }
```
in `~/.gemini/antigravity-cli/settings.json`, plus `export GEMINI_API_KEY=...`.

- Always set both. The env var alone has no effect. `modelProvider` accepts only `gemini`; other values are silently ignored.
- If `modelProvider` is `gemini` and `GEMINI_API_KEY` is unset, the CLI exits at startup.
- `GOOGLE_API_KEY` and `.env` files are NOT read.
- A bad key is only detected at the first conversation ("Requests fail mid-session with a generic model error").
- `/logout` does nothing in this mode. `agy usage` is unavailable; check usage at https://aistudio.google.com/usage. `-p "/usage"`, `/quota`, `/credits` exit 2 with a key (1.5.11). `--remote-control`/`--remote-agent` exit 2 with a key (1.5.12).
- Custom endpoint: `GOOGLE_GEMINI_BASE_URL` (CLI only; the App has no custom endpoint).
- Custom models: `customModelsConfig.customModels[]` entries with `modelName: "gemini-api://<base_url>/models/<model>"` and optional `label`.
- Revert to plan auth by removing `modelProvider`.
- Version history: introduced 1.1.13; Hydrogen and Carbon with a key since 1.5.8; Neon since 1.5.12; default Flash-Lite became `gemini-3.1-flash-lite` in 1.5.29 (the retired preview ID caused HTTP 404 on web search, titles, commit messages).
- Not supported for Workspace, Gemini Enterprise or managed enterprise accounts.
- The App's own BYOK key (Settings > Models > API Keys, App v2.38.0+, keychain service `antigravity.byok` or Linux `~/.config/antigravity/byok-secrets.json`) is App-only; the docs point CLI users to `modelProvider` + `GEMINI_API_KEY` instead.

## Application Default Credentials (ADC)
> Source: https://antigravity.google/docs/enterprise

```bash
gcloud auth application-default login --project {GCP_PROJECT}
export AGY_ADC_AUTH=true            # sign out: unset AGY_ADC_AUTH and restart
export GOOGLE_CLOUD_QUOTA_PROJECT=... # optional, CLI only
export GOOGLE_CLOUD_LOCATION=us     # optional; global (default), us, eu
```

- Credentials follow the standard ADC search order. Project resolves from (1) `quota_project_id` in the ADC file, (2) `GOOGLE_CLOUD_QUOTA_PROJECT`, (3) the metadata server.
- Models older than Gemini 3 Flash are unsupported; no image generation in `us`/`eu`.
- Since 1.5.30 ADC and Pay As You Go sessions fetch the live model catalog by default (fall back to the built-in list per project if the service is disabled).
- `--remote-control` does not support ADC (1.3.3).
- App/IDE equivalent: launch with `AGY_ADC_AUTH=true` or set `{"userSettings":{"enableAdc":true}}` in `~/.gemini/config/config.json`.
- Whether the CLI honours `GOOGLE_GENAI_USE_VERTEXAI`, `GOOGLE_GENAI_USE_ENTERPRISE` or `GOOGLE_CLOUD_PROJECT`: docs do not state it; those are documented for the Python SDK only.

## Pay As You Go errors
> Source: https://antigravity.google/docs/pay-as-you-go

- Requires billing, `aiplatform.googleapis.com` enabled, and `roles/aiplatform.user` on the project.
- `Permission aiplatform.endpoints.predict denied` -> grant `roles/aiplatform.user`, enable billing and the API.
- `Selected model is not supported in the selected location` -> sign out and in with another region (`global`, `us`, `eu`) or model.
- Claude models missing -> enable them in Model Garden for the project.

## Keyring errors
> Source: https://antigravity.google/docs/cli/troubleshooting

- Symptom: `Error: failed to retrieve token: secret keyring is locked` (or hangs, D-Bus warnings).
- macOS: Keychain Access > item `Antigravity CLI` > Access Control must allow `agy`. Headless SSH: `security set-keychain-settings -l -u -t 300 ~/Library/Keychains/login.keychain-db`, then `security unlock-keychain ~/Library/Keychains/login.keychain-db`.
- Linux: unlock GNOME Keyring/KWallet; headless needs a D-Bus session, e.g. `export $(dbus-launch)`.

## Plans and quotas
> Source: https://antigravity.google/docs/plans
> Source: https://antigravity.google/pricing
> Source: https://antigravity.google/docs/cli/commands/usage

| Plan | Refresh | Models |
|---|---|---|
| Free, Google AI Plus | Weekly baseline quota | Gemini Helium and Hydrogen |
| Google AI Pro trial | Lower quota, limited models | Helium default, Hydrogen; Neon/Carbon only on eligible-device trials; no Claude |
| Google AI Pro (paid) | 5-hour refresh up to a weekly limit | Neon, Carbon, Helium, Hydrogen, Orchestrator, Claude Sonnet/Opus 5.5 |
| Google AI Ultra | Highest 5-hour and weekly limits | All consumer models |
| Gemini Enterprise / PAYG | Seat credits or per token | Adds Argon, 3.x Flash, 3.1 Pro |

- Limits track the amount of agent work, not prompt count, and are "subject to modification". Per-model numeric quotas: docs do not state them.
- Pricing page: individual plan $0; Google AI Pro $19.99/month; Google AI Ultra from $99.99/month; Gemini Team Standard from $20 and Premium from $100 per seat per month billed annually ($25 and $125 monthly); Gemini Enterprise from $30 per seat per month billed annually; PAYG has a $0 seat fee. AI credits are consumed at Gemini Enterprise consumption pricing.
- `/upgrade` and a `PLAN` section in `/usage` exist for consumer accounts (1.6.0+).
- Observe quota: `/usage` (alias `/quota`) opens the Models & Quota panel; `agy usage` (v1.5.22+) prints one row per limit, `--json` or `--output-format text|json|stream-json`, same as `agy -p "/usage"`. Status line: `usageIndicators: ["quota","reset"]`.
- AI credits (Pro/Ultra): `"useG1Credits": true` or `/config` > **Use AI Credits**; `/credits` opens the panel. Not for business accounts.
- Quota-exhaustion error text: docs do not state it.
- CONFLICT: the `/usage` page groups "Claude and GPT models"; the models table lists only Claude. Do not claim GPT models are selectable.

Prices checked 2026-12-25: https://antigravity.google/pricing

## Workspace (business) accounts
> Source: https://antigravity.google/docs/workspace

- A Workspace account signing in with Google OAuth gets a limited **Antigravity Starter Quota** (or is shown as ineligible if the admin disabled individual access). Workspace plans do not include Antigravity plans, higher limits or AI credits.
- Options: use a personal Google Account (only path to Pro/Ultra), connect a Cloud project with Pay As You Go (telemetry always off), or Gemini Enterprise.
- The standalone Antigravity IDE does not support business accounts.

## Eligibility and Terms of Service
> Source: https://antigravity.google/docs/faq
> Source: https://antigravity.google/terms

- Personal accounts must be 18+ and in a supported Terms-of-Service country.
- Permitted: running the unmodified CLI headless (`agy -p`), including as a tool or subagent from another harness; ACP wrappers.
- Not permitted: using Antigravity OAuth tokens in third-party software, using the harness as a raw model proxy for an external agent loop, sharing/pooling/reselling entitlements. Never put one subscriber's login on a shared CI runner used by others.
- The terms page wording about third-party models ("Anthropic Fable 5 and 5.1") does not match the models table (Claude Sonnet/Opus 5.5); treat it as stale.

## Sources
- https://antigravity.google/docs/install
- https://antigravity.google/docs/enterprise
- https://antigravity.google/docs/pay-as-you-go
- https://antigravity.google/docs/cli/reference
- https://antigravity.google/docs/cli/troubleshooting
- https://antigravity.google/docs/plans
- https://antigravity.google/pricing
- https://antigravity.google/docs/cli/commands/usage
- https://antigravity.google/docs/workspace
- https://antigravity.google/docs/models
- https://antigravity.google/docs/faq
- https://antigravity.google/terms
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14. Re-verified 2026-12-25 against: plans and business/authentication pages (other pages not re-read).

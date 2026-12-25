# pi: Configuration, Environment, and Providers

Read this when a setting isn't applying, when wiring a custom or local model endpoint, or when auditing what pi reads from the environment.

## Settings files and precedence

> Source: https://pi.dev/docs/latest/settings

| Location | Scope |
|---|---|
| `~/.pi/agent/settings.json` | Global (all projects) |
| `.pi/settings.json` | Project (current directory) |

Project overrides global. Nested objects are **deep-merged**, not replaced — a project file that sets one key inside `compaction` keeps the global values for the others:

```json
// Global
{ "theme": "dark", "compaction": { "enabled": true, "reserveTokens": 16384 } }
// Project
{ "compaction": { "reserveTokens": 8192 } }
// Result
{ "theme": "dark", "compaction": { "enabled": true, "reserveTokens": 8192 } }
```

Note the project file only loads for a **trusted** project (see `security-and-exclusions.md`).

Common top-level properties:

```json
{
  "defaultProvider": "anthropic",
  "defaultModel": "claude-haiku-5-5",
  "defaultThinkingLevel": "medium",
  "theme": "dark",
  "compaction": {
    "enabled": true,
    "reserveTokens": 16384,
    "keepRecentTokens": 20000
  },
  "retry": {
    "enabled": true,
    "maxRetries": 3,
    "baseDelayMs": 2000,
    "provider": {
      "timeoutMs": 3600000,
      "maxRetries": 0,
      "maxRetryDelayMs": 60000
    }
  }
}
```

Other documented arrays that live in the same file: `extensions`, `packages`, `prompts`, `themes` (see `extensions.md` and `resources-and-packages.md`).

`retry.provider.timeoutMs` defaults to `httpIdleTimeoutMs` (the value above is an example); `retry.maxAgentDelayMs` (default 60000) caps the agent-level retry delay.

Edit the file directly, or use `/settings` in interactive mode for common options.

## models.json — custom models and providers

> Source: https://pi.dev/docs/latest/models
> Source: https://pi.dev/docs/latest/custom-provider

Location: `~/.pi/agent/models.json`. Provider-keyed structure:

```json
{
  "providers": {
    "provider-name": {
      "baseUrl": "API endpoint",
      "api": "API type",
      "apiKey": "authentication",
      "models": []
    }
  }
}
```

Supported `api` values:

| Value | Use for |
|---|---|
| `openai-completions` | Most compatible; the default choice for Ollama, LM Studio, vLLM, and OpenAI-compatible gateways |
| `openai-responses` | OpenAI Responses-style endpoints |
| `anthropic-messages` | Anthropic Messages-shaped endpoints |
| `google-generative-ai` | Google Generative AI-shaped endpoints |
| `bedrock-converse-stream` | Amazon Bedrock Converse |
| `mistral-conversations` | Mistral Conversations |

Decision and image models (1.11.0) are declared with `"type": "classifier"` or `"type": "image"` and their own `api`; adjust built-in ones with `classifierModelOverrides` / `imageModelOverrides`.

Model identity: the configured `id` field drives `/model` listings, `--model` pattern matching, and status displays. `name` is a human-readable secondary label only.

Thinking levels: models supporting extended thinking define a `thinkingLevelMap` covering pi's seven levels (`off`, `minimal`, `low`, `medium`, `high`, `xhigh`, `max`). Each level maps to a provider-specific string, is omitted (provider default), or is set `null` to hide an unsupported level from the UI. A model supporting only off/high/max sets `minimal`, `low`, and `medium` to `null`.

Composition order, quoted: "Pi composes `models.json` overrides above registered native providers" — so a `models.json` entry takes precedence over a provider registered natively or via an extension's `pi.registerProvider()`.

Since 1.4.0 (2026-10-21) the field-by-field reference lives at `https://docs.pi.dev/latest/models-configuration` (providers, models, `modelOverrides`, input limits, per-API `compat`) and a `$schema` (`https://pi.dev/schemas/models.schema.json`) is published; `samplingParamsByThinkingLevel` (1.0.2) sets sampling per thinking level. Use that reference for required vs optional fields. The provider ID `azure-openai-responses` was renamed `azure` in 1.0.3 (update `auth.json`, `models.json`, `settings.json` keys).

## Environment variables

> Source: https://pi.dev/docs/latest/environment-variables

**Injected into commands run by pi's bash tool** — useful for scripts and hooks that need to know their own session:

| Var | Purpose |
|---|---|
| `PI_SESSION_ID` | Current session ID |
| `PI_SESSION_FILE` | Absolute path to the session JSONL file; **unset for ephemeral sessions** |
| `PI_PROVIDER` | Currently selected provider |
| `PI_MODEL` | Currently selected model ID |
| `PI_REASONING_LEVEL` | Effective reasoning level (off … max) |

**Read by pi at startup:**

| Var | Purpose |
|---|---|
| `PI_CODING_AGENT_DIR` | Override config directory (default `~/.pi/agent`) |
| `PI_CODING_AGENT_SESSION_DIR` | Override session storage location |
| `PI_PACKAGE_DIR` | Override the package directory |
| `PI_OFFLINE` | Disable startup network operations, including update checks |
| `PI_SKIP_VERSION_CHECK` | Disable version-check requests |
| `PI_SELF_UPDATE_COMMAND` | Custom self-update command (also `selfUpdateCommand` setting) |
| `PI_CACHE_RETENTION` | `long` enables extended provider prompt caching |
| `PI_SHARE_VIEWER_URL` | Override the base URL used by `/share` |
| `PI_CODEMODE_MAX_WORKERS` | Concurrent codemode workers per process (default 2) |
| `PI_RADIUS_GATEWAY` | Override the Radius gateway origin |
| `PI_HARDWARE_CURSOR` | `1` shows the hardware cursor |
| `VISUAL`, `EDITOR` | External editor fallback when the `externalEditor` setting is unset |
| `HTTP_PROXY`, `HTTPS_PROXY` | Proxy outbound requests |

**Process marker:** `PI_CODING_AGENT` is set to `true` by the CLI/RPC so a script can detect it is running inside pi.

For restricted networks, combine `HTTPS_PROXY` with `PI_OFFLINE`. `PI_TELEMETRY` and the `enableInstallTelemetry` setting were **removed** in 1.7.0 (2026-11-27) together with install telemetry reporting; the environment-variables page does not list them.

## Providers

> Source: https://pi.dev/docs/latest/providers

The providers page lists, with API-key variables: Anthropic, Ant Ling, OpenAI, DeepSeek, NVIDIA NIM, Google Gemini, GitHub Copilot (`COPILOT_GITHUB_TOKEN`), Mistral, Groq, Cerebras, xAI, OpenRouter, Vercel AI Gateway (`AI_GATEWAY_API_KEY`), ZAI Coding Plan, OpenCode Zen/Go, Radius (`RADIUS_API_KEY`), TypeSafe (`TYPESAFE_API_KEY`, decision models), Hugging Face (`HF_TOKEN`), Fireworks, Together AI, Baseten, Kimi For Coding, Meta (`META_API_KEY`), MiniMax, Moonshot AI, Qwen Token Plan, Xiaomi MiMo; plus Provider Specific Config sections for Radius, OpenRouter, Azure OpenAI, Amazon Bedrock, Cloudflare AI Gateway/Workers AI and Google Vertex AI. pi.dev says "40+ model providers"; prefer the doc table when answering "is X supported".

Documented API-key environment variables:

| Provider | Env var |
|---|---|
| Anthropic | `ANTHROPIC_API_KEY` |
| OpenAI | `OPENAI_API_KEY` |
| Azure OpenAI (provider ID `azure`) | `AZURE_OPENAI_API_KEY` plus `AZURE_OPENAI_BASE_URL` or resource name |
| DeepSeek | `DEEPSEEK_API_KEY` |
| Google Gemini | `GEMINI_API_KEY` |
| Amazon Bedrock | `AWS_BEARER_TOKEN_BEDROCK` |
| Groq | `GROQ_API_KEY` |
| OpenRouter | `OPENROUTER_API_KEY` |
| xAI | `XAI_API_KEY` |

For every other provider, read the API-key table in `docs/providers.md` or `pi --help` rather than guessing the name.

Subscription logins (the Subscriptions page lists ChatGPT plan, GitHub Copilot, Google AI Ultra, Kimi Code, Meta Muse, SuperGrok/X Premium, OpenCode Go, Z.AI GLM, Qwen, Xiaomi; no Claude entry, although the `anthropic` provider still registers a Claude Pro/Max OAuth login) go through `/login` and are stored in `~/.pi/agent/auth.json`.

## Adding a custom provider

> Source: https://pi.dev/docs/latest/providers

Two methods:

1. **`models.json`** — "Add Ollama, LM Studio, vLLM, or any provider that speaks a supported API (OpenAI Completions, OpenAI Responses, Anthropic Messages, Google Generative AI)."
2. **Extension** — for providers needing custom API implementations or OAuth flows, register programmatically with `pi.registerProvider(name, config)` (see `extensions.md`).

Use method 1 whenever the endpoint is API-compatible; it is declarative and requires no executable code. Method 2 means shipping code that runs with full user privileges.

## Switching models

> Source: https://pi.dev/docs/latest/providers

| Surface | Mechanism |
|---|---|
| TUI | `/model`, `/login <provider>`, `/logout` |
| CLI | `--provider`, `--model <provider/id:thinking>`, `--thinking`, `--models` (Ctrl+P cycle set) |
| RPC | `{"type":"set_model","provider":"anthropic","modelId":"claude-haiku-5-5"}` |
| SDK | `session.setModel()`, `session.cycleModel()` |

Model switches are recorded in the session file as a `ModelChangeEntry`, so a transcript shows exactly which model produced which turn.

## Sources

- https://pi.dev/docs/latest/settings
- https://pi.dev/docs/latest/environment-variables
- https://pi.dev/docs/latest/models
- https://pi.dev/docs/latest/custom-provider
- https://pi.dev/docs/latest/providers
- https://pi.dev/docs/latest/quickstart
- https://pi.dev/docs/latest/session-format
- https://docs.pi.dev/latest/models-configuration
- https://docs.pi.dev/latest/subscriptions
- https://docs.pi.dev/latest/providers

Fetched: 2026-08-05
Re-verified 2026-12-25: docs/settings.md, docs/providers.md, docs/subscriptions.md, docs/environment-variables.md, docs/models-configuration.md in github.com/earendil-works/pi
Re-verified 2026-12-14: https://docs.pi.dev/latest/settings (defaults for compaction/retry/defaultThinkingLevel confirmed), /environment-variables, /providers, /subscriptions, /models-configuration, changelog 1.0.3 (azure rename), 1.7.0 (telemetry removal). Mid-session switching mechanics (/model, --provider/--model) confirmed via /cli

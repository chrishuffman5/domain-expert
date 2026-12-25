# Version-gated behavior — Python `openai-agents` 0.19.x (and the JS package as of 2026-08-05)

Read this first when a documented feature "doesn't exist" in the user's install, when an import fails, or when a dependency-resolution conflict appears.

## Current baseline (re-verified 2026-12-14)

> Source: https://raw.githubusercontent.com/openai/openai-agents-python/main/pyproject.toml, https://github.com/openai/openai-agents-python/releases, https://github.com/openai/openai-agents-js/releases

- `pyproject.toml` on `main`: version **0.27.0** (release v0.27.0 dated Dec 9), `requires-python >=3.10`.
- Dependency floors changed: `openai>=3.0.0,<4` (was `>=2.45.0,<3`), `websockets>=15.0,<18`, `mcp>=1.30.0,<3` excluding 2.0.* and 2.1.*; `pydantic>=2.12.2,<3`, `griffelib>=2,<3` unchanged. New runtime deps include `httpx2`, `pyjwt`, `starlette`, `python-multipart`, `certifi`, `urllib3`.
- Extras now include voice, viz, litellm, any-llm (Python >=3.11), realtime, sqlalchemy, encrypt, redis, dapr, mongodb, and sandbox providers (docker, blaxel, daytona, cloudflare, e2b, modal, vercel, s3, temporal).
- SDK default model is now `gpt-5.6-luna` (`reasoning.effort="none"`, `verbosity="low"`), per the Python models page; the baseline below recorded `gpt-5.4-mini`.
- `@tool` from `agents.decorators` is still what docs examples import; the prose also says `@function_tool` behaves the same.
- Python docs now cover Sandbox agents, tool guardrails, `error_handlers` (`max_turns`, `model_refusal`, `invalid_final_output`), `tool_not_found_behavior`, and `tool_name_collision_policy` (default `"warn"`). The Python running-agents page no longer states a `max_turns` default (the JS page still says `10`; `max_turns=None` disables in Python).
- JS: latest stable shown on GitHub releases is **0.23.2** (Dec 9). The JS quickstart says Zod v4 is used but no longer states a Node.js version (Node 22+ below is from the 2026-08 corpus; unverified now).
- **Pre-release warning:** Python `v1.0.0-alpha.1`-`alpha.6` (Nov 20 - Dec 9) are marked pre-release. Per the release notes they make Codex an opt-in provider, move the classic loop to `openai_agents.classic`, drop the `agents` import alias, read `result.output_text` instead of `final_output`, and (alpha.6) remove the default turn limit. Treat these as unreleased; the stable 0.26.x/0.27.0 API keeps `from agents import ...`. Stable 0.26.0 breaking notes: Docker `InContainerMountStrategy` rejected (use `DockerVolumeMountStrategy`), custom Realtime `TraceProvider`s must implement `is_disabled()`, local images in the experimental Codex tool need an explicit grant; 0.26.2 writes saved runs with schema 1.26 (upgrade readers before writers).

## Python package baseline (2026-08-05, historical)

> Source: https://raw.githubusercontent.com/openai/openai-agents-python/main/pyproject.toml, https://openai.github.io/openai-agents-python/quickstart/

Observed on `main` on 2026-08-05:

- Version pinned in `pyproject.toml`: **0.19.4**
- `requires-python = ">=3.10"`

Runtime dependency floors — a resolver conflict against any of these is the first thing to check when an import or model call fails in an old environment:

| Dependency | Constraint | Why it matters |
|---|---|---|
| `openai` | `>=2.45.0,<3` | the Responses API surface the SDK calls |
| `pydantic` | `>=2.12.2,<3` | tool-schema generation and `output_type` |
| `griffelib` | `>=2,<3` | docstring parsing for tool descriptions |
| `typing-extensions` | `>=4.12.2,<5` | – |
| `requests` | `>=2.0,<3` | – |
| `websockets` | `>=15.0,<17` | realtime WebSocket transport |
| `mcp` | `>=1.19.0,<3` (Python >=3.10) | MCP client transports |

Optional extras: `[voice]` (STT/TTS pipeline), `[redis]` (`RedisSession`), `[litellm]` (`LitellmModel`), `[any-llm]` (`AnyLLMModel`).

## JS package baseline

> Source: https://github.com/openai/openai-agents-js, https://raw.githubusercontent.com/openai/openai-agents-js/main/docs/src/content/docs/guides/quickstart.mdx

- Runtimes: **Node.js 22+**, Deno, Bun. Cloudflare Workers is **experimental** and requires `nodejs_compat`.
- **Zod v4** is required for tool schemas and structured outputs — a project pinned to Zod v3 will fail here, and this is the single most common install-time break.
- Repo layout (pnpm workspace monorepo): `packages/`, `examples/`, `docs/` (Astro/Starlight `.mdx`), `integration-tests/`, `helpers/`.

## Model defaults observed on this date

> Source: https://openai.github.io/openai-agents-python/models/

With no `model` set (as of 2026-08-05; now `gpt-5.6-luna`), agents default to **`gpt-5.4-mini`** with `reasoning.effort="none"` and `verbosity="low"`. Override globally with `OPENAI_DEFAULT_MODEL`, per-run with `RunConfig(model=...)`, or per-agent. Realtime agents document **`gpt-realtime-2.1`**; computer-use examples document **`gpt-5.4`**.

Do not restate these defaults as permanent — verify against the user's installed version before debugging a "wrong model" report.

## Feature gates

| Feature | Requires |
|---|---|
| Deferred tool loading (`defer_loading` / `deferLoading` + tool search) | GPT-5.4+ **and** the Responses API; rejected by Chat Completions and the AI SDK adapter |
| Hosted tools (web/file search, code interpreter, image generation, tool search, programmatic tool calling) | `OpenAIResponsesModel` |
| JS function-tool `outputSchema`, `allowedCallers` | Responses API only |
| `conversationId` / `previousResponseId` | Responses API (and Conversations API for `conversationId`) |
| Structured Outputs | `gpt-4o-mini` and later (platform-level requirement) |
| `toolChoice: 'computer'` selecting the GA built-in computer tool | `computerTool()` on OpenAI Responses; older preview selectors still accepted for legacy integrations |
| Browser WebRTC realtime | TypeScript SDK only — Python realtime is server WebSocket only |
| `VoicePipeline` (STT→agent→TTS) | Python only, `openai-agents[voice]` |
| Tool-level guardrails | documented for the TypeScript SDK |
| `await using` MCP disposal | `esnext.disposable` in `tsconfig.json` |

## Naming instability to watch

> Source: https://raw.githubusercontent.com/openai/openai-agents-python/main/docs/quickstart.md, https://raw.githubusercontent.com/openai/openai-agents-python/main/docs/tools.md

Every current Python doc page fetched on 2026-08-05 (`quickstart.md`, `tools.md`, `human_in_the_loop.md`) shows the tool decorator as **`@tool` imported from `agents.decorators`**.

> Unverified: whether `@function_tool` still exists in the package as a separate, more configurable decorator. This could not be confirmed against the SDK source or changelog in this pass. If a user's code imports `@function_tool`, check their installed version rather than asserting it was removed or renamed.

`RunItemStreamEvent.name` includes `handoff_occured` — misspelled deliberately for backward compatibility. Do not "fix" it in user code.

## Sources

- https://raw.githubusercontent.com/openai/openai-agents-python/main/pyproject.toml
- https://openai.github.io/openai-agents-python/quickstart/
- https://openai.github.io/openai-agents-python/models/
- https://raw.githubusercontent.com/openai/openai-agents-python/main/docs/quickstart.md
- https://raw.githubusercontent.com/openai/openai-agents-python/main/docs/tools.md
- https://raw.githubusercontent.com/openai/openai-agents-python/main/docs/human_in_the_loop.md
- https://raw.githubusercontent.com/openai/openai-agents-python/main/docs/streaming.md
- https://github.com/openai/openai-agents-js
- https://raw.githubusercontent.com/openai/openai-agents-js/main/docs/src/content/docs/guides/quickstart.mdx
- https://raw.githubusercontent.com/openai/openai-agents-js/main/docs/src/content/docs/guides/tools.mdx
- https://raw.githubusercontent.com/openai/openai-agents-js/main/docs/src/content/docs/guides/mcp.mdx
- https://raw.githubusercontent.com/openai/openai-agents-js/main/docs/src/content/docs/guides/agents.mdx
- https://developers.openai.com/api/docs/guides/structured-outputs

Fetched: 2026-08-05
Re-verified 2026-12-14: https://raw.githubusercontent.com/openai/openai-agents-python/main/pyproject.toml, https://github.com/openai/openai-agents-python/releases, https://github.com/openai/openai-agents-js/releases, https://openai.github.io/openai-agents-python/models/, https://openai.github.io/openai-agents-python/tools/

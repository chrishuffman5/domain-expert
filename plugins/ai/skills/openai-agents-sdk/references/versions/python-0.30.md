# Python `openai-agents` 0.30: changes since 0.19

Read this when upgrading from 0.19-0.29, when an import or default differs from what older code assumes, or when checking dependency floors. Current release as of 2026-12-25: **0.30.0** (2026-12-24).

## Baseline

`requires-python >=3.10`. Runtime floors:

| Dependency | 0.19.4 | 0.30.0 |
|---|---|---|
| `openai` | `>=2.45.0,<3` | `>=3.48.0,<4` |
| `mcp` | `>=1.19.0,<2` | `>=1.30.0,<3`, excluding 2.0.* and 2.1.* |
| `websockets` | `>=15.0,<17` | `>=15.0,<18` |
| `pydantic` | `>=2.12.2,<3` | unchanged |

0.30.0 also depends on `httpx2`, `pyjwt`, `starlette`, `python-multipart`, `certifi` and `urllib3`.

## Breaking or behavior-changing

Minor versions are where the project puts breaking changes. Check each row between the old and new version.

| Since | Change | Action |
|---|---|---|
| 0.20 | Default model `gpt-5.6-luna` (was `gpt-5.4-mini`), `reasoning.effort="none"`, `verbosity="low"` | pin `model` or `OPENAI_DEFAULT_MODEL` |
| 0.20 | MCP Python SDK v2 supported alongside v1 | custom `httpx.Auth`/client factories: move to `httpx2` or pin `mcp<2` |
| 0.20 | Sandbox mounts reject unsafe credential placement | acknowledge the exposure per mount path |
| 0.21 | `openai` v3 and HTTPX2 | move custom `http_client` code from `httpx` to `httpx2` |
| 0.22 | Non-streaming Responses with status `failed`/`incomplete` raise `ModelBehaviorError` | handle it |
| 0.22 | `OpenAIProvider(openai_client=...)` rejects `organization`/`project` | set them on the client |
| 0.22 | Output-guardrail trips on terminal tool output withhold the payload from history and `RunState` | do not rely on reading it back |
| 0.23 | Default tool-failure messages and default trace exports are redacted (no failure details, no reasoning) | adjust log or trace consumers |
| 0.23 | Default voice STT model `gpt-transcribe`; incoming realtime WebSocket messages are size-bounded | check custom settings |
| 0.25 | Runloop sandbox provider removed | pick another provider |
| 0.25 | GPT-6 Chat Completions requests with tools default to non-reasoning; session compaction defaults to `gpt-6-luna` | set explicitly if needed |
| 0.26.2 | Chat Completions on `api.openai.com` sends `max_completion_tokens`; saved runs use schema 1.26 | upgrade readers before writers |
| 0.28 | `openai>=3.48.0`; `VoicePipeline` TTS default `gpt-realtime-2.1-mini`; realtime input transcription default `gpt-live-transcribe` | check voice, speed and transcription settings |

`RunState` schema: 0.19.4 wrote 1.13; 0.30.0 writes 1.26, or a higher version (1.27-1.29) when the run holds state that needs it. Older SDKs reject newer schemas.

## Added

| Since | Feature |
|---|---|
| 0.20 | `RunState.add_input()`; `RetryDecision(approve_unsafe_replay=True)`; MCP v2 `mcp.Client(mode="auto")` |
| 0.21 | public testing utilities (`agents` testing docs) |
| 0.21.1 | model call timeouts (`ModelSettings.timeout`); run-scoped sandbox working directories |
| 0.22.1 | server-wide guardrails on MCP tools; `output_guardrail_blocked_message` |
| 0.23 | MCP listing page limits (`max_list_pages`); encrypted-history scan budget (`EncryptedSession(max_scan_items=...)`) |
| 0.24 | MCP annotations on converted tools; run-wide tool exception formatting |
| 0.25 | utilities for third-party session adapters |
| 0.27 | call ID on realtime tool events; opt-in function tool call IDs for trace processors |
| 0.28 | typed A2A client; per-agent approval for local MCP calls; opt-in renewal of expired Streamable HTTP sessions (`renew_expired_session`); speech synthesis limits |
| 0.29 | optional A2A Agent executor; cooperative cancellation for non-streaming Runner tasks |
| 0.30 | `RunConfig.input_guardrail_input_format` (`"preserve"` or `"input_items"`) |

A2A support is an optional extra (`openai-agents[a2a]`).

## Saved prompts

OpenAI stopped supporting saved prompt objects on 2026-11-30. Remove `Agent.prompt` and build instructions and input in application code.

## Pre-release 1.0

`v1.0.0-alpha.1` to `alpha.7` are tagged pre-releases with a different architecture. Do not apply them to the stable `agents` API.

## Sources

- https://github.com/openai/openai-agents-python/blob/v0.30.0/docs/release.md
- https://github.com/openai/openai-agents-python/blob/v0.30.0/pyproject.toml
- https://github.com/openai/openai-agents-python (commit history v0.19.4..v0.30.0, `run_state.py`)

Fetched: 2026-12-25

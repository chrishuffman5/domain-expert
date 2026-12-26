# Realtime API

Read when building voice agents, live translation, or streaming transcription. This is an overview — the corpus behind it is thin, and the gaps section matters more than usual.

## Connection methods

> Source: https://developers.openai.com/api/docs/guides/realtime

| Transport | Use for |
|---|---|
| **WebRTC** | Browser and mobile clients that capture or play audio directly |
| **WebSocket** | Server-side audio pipelines, call systems, worker processes |
| **SIP** | Telephony voice agents |

Pick by where the audio physically lives. WebRTC handles jitter, packet loss, and echo control for client-captured audio; a WebSocket carrying raw audio from a browser makes those your problem. The telephony guide is https://developers.openai.com/api/docs/guides/voice-sip; confirm model support there before committing to a design. Outbound SIP calling for GPT-Live is available to all organizations (2026-11-02). GA sessions set `session.type`; `POST /v1/realtime/client_secrets` mints ephemeral credentials and `/v1/realtime/calls` establishes WebRTC sessions. `gpt-realtime-2` and `gpt-live-1` shut down 2027-06-01; GPT-Live is a separate full-duplex product, described below.

## Model IDs

> Source: https://developers.openai.com/api/docs/guides/realtime

| Model | Purpose |
|---|---|
| `gpt-realtime-2.1` | Low-latency voice agents with reasoning capabilities |
| `gpt-realtime-translate` | Continuous live speech translation |
| `gpt-live-transcribe` | Streaming transcription with controllable latency |

Pricing for `gpt-realtime-2.1` and `gpt-realtime-2.1-mini` is in `models-and-pricing.md` (the `-mini` price row is unverified; the models page lists the ID).

Audio tokens run $32/MTok in and $64/MTok out on `gpt-realtime-2.1`. Estimate realtime cost from expected audio minutes, then convert — reasoning about it in text-token terms will understate it badly.

Prices checked 2026-12-25: https://developers.openai.com/api/docs/pricing

## GPT-Live

> Source: https://developers.openai.com/api/docs/guides/live

`gpt-live-1.2` (2026-12-18) is the current GPT-Live model and the only one with live video. Sessions use `/v1/live/sessions`, over WebRTC (main path), WebSocket, or SIP, with an optional sideband WebSocket for server-side control. Choose one delegation mode per session: Responses delegation (OpenAI runs a Responses model as backend) or client delegation (you run any backend). Billing is by duration, plus backend model and tool usage.

## Session types

> Source: https://developers.openai.com/api/docs/guides/realtime

1. **Voice-agent sessions** — connect to `/v1/realtime`; support full conversational tool-calling.
2. **Translation sessions** — `/v1/realtime/translations`; continuous speech translation with no turn-based lifecycle.
3. **Transcription sessions** — stream transcript deltas only, with no model-generated responses.

The three are not interchangeable configurations of one session — they are separate paths with different lifecycles. A translation session has no turn structure to hook tool calls into.

## Session configuration

> Source: https://developers.openai.com/api/docs/guides/realtime

- **Reasoning effort** is configurable; **start at `"low"` in production**. Latency is the product in a voice interface, and higher effort spends it.
- **Safety identifiers** are passed via the `OpenAI-Safety-Identifier` header.

## Event types

> Source: https://developers.openai.com/api/docs/guides/realtime

Confirmed from the guide: `response.output_text.delta`, `response.output_audio.delta`, and `response.output_audio_transcript.delta`.

Note that audio and its transcript arrive as **separate delta streams** — rendering captions means consuming `response.output_audio_transcript.delta`, not deriving text from the audio stream.

## Gaps — do not fill from memory

- **The complete Realtime event catalog was not captured.** Names such as `session.created`, `session.updated`, `input_audio_buffer.*`, and `conversation.item.*` were not enumerated on the fetched page. Do not assert event names beyond the three confirmed above — direct users to a Realtime event reference.
- No pricing appeared on the realtime guide page itself; figures came from the separate pricing page.
- The SIP model list was not captured.

## Sources

- https://developers.openai.com/api/docs/guides/realtime
- https://developers.openai.com/api/docs/pricing

Fetched: 2026-08-05
Re-verified 2026-12-14: https://developers.openai.com/api/docs/guides/realtime, https://developers.openai.com/api/docs/deprecations, https://developers.openai.com/api/docs/changelog
Re-verified 2026-12-25: https://developers.openai.com/api/docs/guides/live, https://developers.openai.com/api/docs/guides/realtime, https://developers.openai.com/api/docs/changelog

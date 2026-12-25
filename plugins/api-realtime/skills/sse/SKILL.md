---
name: sse
description: "Server-Sent Events covering the EventSource API, text/event-stream format, auto-reconnection, Last-Event-ID resumption, named events, server implementations across Node.js/Python/Go/.NET/Rust, LLM streaming patterns, and infrastructure configuration. Use for \"SSE\", \"Server-Sent Events\", \"EventSource\", \"text/event-stream\", \"Last-Event-ID\", \"event stream\", \"LLM streaming\", \"AI streaming\", \"token streaming\", \"server push\", \"live feed\", \"log streaming\", \"progress events\", \"retry field\", \"keepalive\", \"MCP transport\". Covers the HTTP-native client-push transport itself. Do NOT use for broker-backed pub/sub or message-queue fan-out (Kafka, RabbitMQ, SNS/SQS) — use the relevant broker skill in the `messaging` plugin for that."
license: MIT
---

# Server-Sent Events

This skill covers Server-Sent Events (SSE), the HTTP-based unidirectional server push technology standardized in the WHATWG HTML Living Standard. SSE has experienced a major resurgence due to LLM/AI token streaming. It has deep knowledge of:

- SSE wire format: `data`, `event`, `id`, `retry` fields
- EventSource browser API: auto-reconnection, `Last-Event-ID`, readyState
- Named events for logical multiplexing
- Server implementations: Node.js (Express, Fastify), Python (FastAPI, Starlette), Go, .NET 10+, Rust (Axum)
- LLM streaming patterns (OpenAI, Anthropic) and the MCP Streamable HTTP transport
- Infrastructure: keepalive, proxy configuration, HTTP/2, CDN handling
- Authentication constraints and workarounds

## Current Versions (checked 2026-12-25)

SSE is part of the WHATWG HTML Living Standard and has no version number. Library support:

| Stack | Latest | SSE support |
|---|---|---|
| ASP.NET Core | .NET 11.0.1, .NET 10.0.16 (LTS) | `TypedResults.ServerSentEvents` since .NET 10 |
| FastAPI | 0.168.4 | Built in since 0.135.0 (`fastapi.sse`) |
| `sse-starlette` | 4.0.1 | For plain Starlette apps |
| `@fastify/sse` (Fastify 5) | 0.7.0 | Official Fastify plugin |
| Axum | 0.8.9 | `axum::response::sse` |
| MCP specification | 2026-07-28 | Streamable HTTP; HTTP+SSE transport deprecated since 2025-03-26 |

## How to Approach Tasks

1. **Classify** the request:
   - **Protocol / architecture** -- Load `references/architecture.md` for wire format, EventSource API, reconnection, named events
   - **Best practices** -- Load `references/best-practices.md` for server implementations, LLM streaming, keepalive, authentication, infrastructure
   - **Troubleshooting** -- Load `references/diagnostics.md` for connection issues, buffering, proxy problems, reconnection failures
   - **Cross-technology comparison** -- Read the `overview` skill

2. **Gather context** -- Server language/framework, client type (browser EventSource vs fetch), proxy/CDN in use, use case (LLM streaming, notifications, dashboard)

3. **Analyze** -- Apply SSE-specific reasoning: HTTP-native behavior, auto-reconnect semantics, keepalive requirements, proxy buffering issues.

4. **Recommend** -- Provide server implementation code, client code, and infrastructure configuration.

## Core Protocol

### Wire Format

UTF-8 text stream. Events are blocks of field lines terminated by blank line (`\n\n`):
```
id: 1001
event: price-update
data: {"symbol":"AAPL","price":189.43}

```

Four field names: `data` (payload), `event` (type), `id` (for resumption), `retry` (reconnect interval ms). Comment lines start with `:` (used for keepalive).

### EventSource API

```javascript
const es = new EventSource('/events');
es.onmessage = (e) => console.log(e.data);
es.addEventListener('custom', (e) => JSON.parse(e.data));
es.onerror = () => { /* reconnects after a network drop, not after an HTTP error status */ };
es.close();
```

### Key Features

- **Auto-reconnection** with `Last-Event-ID` resumption, after a dropped connection only. A response with a status other than 200, or the wrong `Content-Type`, closes the `EventSource` permanently
- **Named events** for logical channel multiplexing
- **HTTP-native**: no protocol upgrade for proxies and firewalls to block, though they can still buffer the stream
- **No sticky sessions** needed, as long as any server can replay from `Last-Event-ID`
- **HTTP/2** eliminates 6-connection browser limit
- Server sends `204 No Content` to permanently close stream

## Anti-Patterns

1. **Using SSE for bidirectional communication** -- SSE is server-to-client only. Use WebSocket for bidirectional.
2. **No keepalive comments** -- Proxies kill idle connections after 60-120 seconds. Send `:keepalive\n\n` every 15-30 seconds.
3. **Missing `Cache-Control: no-cache`** -- Without it, intermediate caches may buffer the entire stream.
4. **No `X-Accel-Buffering: no` behind Nginx** -- Nginx buffers responses by default, preventing streaming.
5. **Large event payloads** -- SSE is text-only UTF-8. Large binary data should use a separate REST endpoint.
6. **Not using `id` field for resumption** -- Without event IDs, clients cannot resume after reconnection and miss events.
7. **Not flushing response buffers** -- Many frameworks buffer output. Explicit flush is required (for example Go's `http.ResponseController`).
8. **EventSource with custom headers** -- EventSource cannot set custom headers. Use cookies or query-string tokens for auth.

9. **Building MCP servers on the HTTP+SSE transport** -- It has been deprecated since protocol version 2025-03-26. Use Streamable HTTP. From version 2026-07-28 its SSE streams are scoped to one request and cannot be resumed with `Last-Event-ID`; the client sends the request again.

## Official Vendor Sources
Cite and fetch only these domains for SSE; anything else needs owner vetting.
- Vendor: WHATWG (HTML Living Standard; vendor-neutral protocol) plus approved standards hosts, and each framework or API vendor for its own SSE support
- Domains: `html.spec.whatwg.org`, `rfc-editor.org`, `learn.microsoft.com`, `fastapi.tiangolo.com`, `github.com/fastify`, `github.com/tokio-rs`, `modelcontextprotocol.io`, `platform.claude.com`, `developers.openai.com`
- Key pages: https://html.spec.whatwg.org/multipage/server-sent-events.html, https://modelcontextprotocol.io/specification/2026-07-28/basic/transports/streamable-http, https://platform.claude.com/docs/en/build-with-claude/streaming, https://developers.openai.com/api/docs/guides/streaming-responses

## Post-Quantum Cryptography (PQC)

As of 2026-12, SSE has no PQC aspect of its own: it is plain HTTPS, so hybrid ML-KEM is decided by the TLS terminator (proxy, LB, CDN or app runtime).
- Always serve SSE over HTTPS behind the same PQ-capable terminator as the rest of the site; long-lived streams make the session a harvest-now-decrypt-later target.
- Always check the proxy-to-origin leg too. See the `rest` skill for terminator options and the verification command.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Wire format, EventSource API, reconnection, named events, HTTP headers, connection lifecycle
- `references/best-practices.md` -- Server implementations (Node.js, Python, Go, .NET, Rust), LLM streaming, keepalive, authentication, proxy configuration, HTTP/2
- `references/diagnostics.md` -- Connection drops, proxy buffering, reconnection failures, memory issues, CDN configuration, performance
- `references/encryption.md` -- What SSE stores, HTTPS/credentials handling, PQ status, actions, sources

## Cross-References

- `overview` skill -- SSE vs WebSocket, SignalR, Socket.IO comparisons
- `signalr` skill -- SignalR uses SSE as fallback transport

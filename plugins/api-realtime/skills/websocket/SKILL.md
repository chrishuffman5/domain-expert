---
name: websocket
description: "WebSocket protocol covering RFC 6455, opening handshake, frame format, close codes, extensions (permessage-deflate), subprotocols, browser API, server implementations, authentication patterns, and reconnection strategies. Use for \"WebSocket\", \"ws\", \"wss\", \"RFC 6455\", \"WebSocket handshake\", \"WebSocket close code\", \"WebSocket frame\", \"ping pong\", \"permessage-deflate\", \"WebSocket subprotocol\", \"WebSocket authentication\", \"WebSocket reconnect\", \"bufferedAmount\", \"WebSocket binary\", \"WebSocket proxy\", \"1006\", \"1000\", \"1001\". Covers the raw bidirectional transport protocol itself. Do NOT use for broker-backed pub/sub or message-queue delivery (Kafka, RabbitMQ, SNS/SQS) — use the relevant broker skill in the `messaging` plugin for that."
license: MIT
---

# WebSocket (RFC 6455)

This skill covers the WebSocket protocol, standardized as RFC 6455. WebSocket provides full-duplex, bidirectional communication over a single persistent TCP connection. It has deep knowledge of:

- RFC 6455 protocol: opening handshake, frame format, opcodes, masking, fragmentation
- Close handshake and status codes (1000-1015, 3000-3999, 4000-4999)
- Extensions: `permessage-deflate` (RFC 7692)
- Subprotocols: `graphql-transport-ws`, `mqtt`, `stomp`
- Browser WebSocket API: constructor, events, readyState, bufferedAmount
- Server implementations: `ws` (Node.js), `websockets` (Python), `coder/websocket` and `gorilla/websocket` (Go), ASP.NET Core
- Authentication patterns (query string, first-message, cookies)
- Reconnection strategies with exponential backoff
- Proxy/firewall traversal and load balancing

## Current Versions (checked 2026-12-25)

The protocol is stable: RFC 6455, with RFC 8441 for HTTP/2 and RFC 9220 for HTTP/3. Library versions:

| Library | Latest | Note |
|---|---|---|
| `ws` (Node.js) | 8.23.4 (2026-12-18) | Four security fixes in 2026: 8.20.1, 8.21.0, 8.23.0, 8.23.2 |
| `websockets` (Python) | 17.4 (2026-10-30) | Security fix for fragmented messages; Python 3.11+ |
| `coder/websocket` (Go) | 1.8.17 | Successor of `nhooyr.io/websocket`, maintained by Coder since 2024 |
| `gorilla/websocket` (Go) | 1.5.3 | API stable; few releases |
| `tokio-tungstenite` (Rust) | 0.30.0 | |

Always run `ws` 8.23.2 or later. Earlier versions allow memory exhaustion through tiny fragments, pings or retained buffers, and before 8.20.1 `close()` could disclose uninitialized memory. Check transitive copies with `npm ls ws`.

## How to Approach Tasks

1. **Classify** the request:
   - **Protocol / architecture** -- Load `references/architecture.md` for RFC 6455, frames, handshake, close codes, extensions
   - **Best practices** -- Load `references/best-practices.md` for authentication, reconnection, backpressure, compression, security
   - **Troubleshooting** -- Load `references/diagnostics.md` for connection failures, close codes, proxy issues, performance
   - **Cross-technology comparison** -- Read the `overview` skill

2. **Gather context** -- Client type (browser, server), server language, proxy/CDN in use, subprotocol, authentication method

3. **Analyze** -- Apply WebSocket-specific reasoning: stateful connections, no built-in reconnection, proxy traversal, authentication constraints.

4. **Recommend** -- Provide browser API code, server implementation code, proxy configuration.

## Core Protocol

### Opening Handshake

HTTP/1.1 upgrade request. Server accepts with `101 Switching Protocols` and computed `Sec-WebSocket-Accept` header. Over HTTP/2 (RFC 8441) and HTTP/3 (RFC 9220) the client sends an extended `CONNECT` request instead, and the server answers 200.

### Frame Format

Lightweight binary framing: FIN bit, opcode (text=1, binary=2, close=8, ping=9, pong=10), mask bit, payload length, optional masking key, payload.

Client-to-server frames are ALWAYS masked. Server-to-client NEVER masked.

### Close Codes

| Code | Meaning |
|---|---|
| 1000 | Normal closure |
| 1001 | Going away (server shutdown, page navigation) |
| 1002 | Protocol error |
| 1006 | Abnormal closure (no close frame -- TCP dropped) |
| 1008 | Policy violation |
| 1009 | Message too big |
| 1011 | Server internal error |
| 3000-3999 | Registered by libraries and frameworks |
| 4000-4999 | Application-defined |

### Browser API

```javascript
const ws = new WebSocket("wss://example.com/ws");
ws.onopen = () => ws.send("hello");
ws.onmessage = (e) => console.log(e.data);
ws.onclose = (e) => console.log(e.code, e.reason, e.wasClean);
ws.onerror = () => {};
```

Cannot set custom headers from browser. Auth via query string or cookies.

## Anti-Patterns

1. **No reconnection logic** -- WebSocket has no built-in reconnection. Always implement with exponential backoff.
2. **WebSocket for one-way server push** -- Use SSE instead. Simpler, auto-reconnects, plain HTTP.
3. **Ignoring bufferedAmount** -- Sending faster than network can deliver causes memory growth. Check `ws.bufferedAmount`.
4. **Auth token in URL without short-lived exchange** -- Query string tokens appear in logs. Use a REST-issued short-lived connection token.
5. **No ping/pong keepalive** -- Without keepalive, silent connection drops go undetected for minutes.
6. **Open WebSocket preventing bfcache** -- Close the connection on `pagehide` and reconnect on `pageshow`. Avoid `beforeunload` and `unload`.
7. **Assuming a reconnect returns to the same server** -- An open connection stays on one backend by itself, so the protocol needs no sticky sessions. Keep resume state in shared storage, or use session affinity when it is local.
8. **No message size limits** -- Set maximum message size on server to prevent memory exhaustion. The `ws` default is 100 MiB.
9. **Skipping the `Origin` check** -- Browsers do not apply CORS to WebSockets. Reject unknown origins during the handshake, above all with cookie authentication.

## Official Vendor Sources
Cite and fetch only these domains for WebSocket; anything else needs owner vetting.
- Vendor: IETF (RFC 6455, RFC 8441; vendor-neutral protocol) plus runtime vendors for server libraries
- Domains: `rfc-editor.org`, `datatracker.ietf.org`, `websockets.spec.whatwg.org`, `nodejs.org`, `go.dev`, `docs.python.org`, `github.com/websockets`, `websockets.readthedocs.io`, `github.com/coder`, `github.com/gorilla`, `learn.microsoft.com`
- Key pages: https://www.rfc-editor.org/rfc/rfc6455.html, https://www.rfc-editor.org/rfc/rfc8441.html, https://github.com/websockets/ws/blob/master/SECURITY.md, https://learn.microsoft.com/en-us/aspnet/core/fundamentals/websockets

## Post-Quantum Cryptography (PQC)

As of 2026-12, WebSocket has no PQC setting: `wss://` inherits the TLS handshake of whatever terminates it (browser to proxy/LB, then proxy to app server). Hybrid `X25519MLKEM768` is negotiated when both ends support it, e.g. NGINX/Envoy on OpenSSL 3.5+/BoringSSL, Node 22.20+/24.9+, Go 1.24+.
- Always use `wss://`; long-lived sockets carry hours of data under one key exchange, which is exactly the harvest-now-decrypt-later target.
- Always check the proxy-to-backend leg; a PQ edge with a classical internal hop is still exposed.
- Reconnect logic re-handshakes, so rolling out PQ at the terminator needs no client change.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- RFC 6455 handshake, frame format, opcodes, masking, fragmentation, close codes, extensions, subprotocols, browser API
- `references/best-practices.md` -- Authentication, reconnection, backpressure, compression, ping/pong, security, proxy configuration, server implementations
- `references/diagnostics.md` -- Connection failures, close code debugging, proxy issues, performance, memory leaks, cross-origin errors
- `references/encryption.md` -- wss/TLS requirements, RFC 8441 over HTTP/2, runtime TLS stacks, PQ status, actions, sources

## Cross-References

- `overview` skill -- WebSocket vs SSE, SignalR, Socket.IO comparisons
- `socketio` skill -- Socket.IO (builds on WebSocket via Engine.IO)
- `signalr` skill -- SignalR (uses WebSocket as primary transport)

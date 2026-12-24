# WebSocket Encryption and Post-Quantum Status

> Baseline from standards text fetched 2026-12-05. Documentation baseline, not a runtime audit. RFC 6455 delegates all confidentiality to TLS.

## Storage encryption

- The protocol stores nothing. Session state, message queues and auth tokens live in the application, broker or backplane; encrypt them there.

## Transport encryption

- **`wss://` = WebSocket over TLS**, default port 443. RFC 6455 section 4.1: if secure, "the client MUST perform a TLS handshake ... all further communication on this channel MUST run through the encrypted tunnel."
- Client-to-server **masking is not encryption**: RFC 6455 masks frames so intercepting proxies are not confused; the masking key travels in the frame itself.
- **RFC 8441 (HTTP/2 extended CONNECT):** WebSocket runs on an HTTP/2 stream with `:protocol websocket`; `:scheme` is `https` for `wss`, so the socket shares the HTTP/2 connection's TLS.
- Origin checks only constrain browsers; non-browser clients can send any `Origin`. Authenticate explicitly (cookie, first-message token, or mTLS at the terminator).
- TLS settings come from the terminator or runtime: Node `ws` -> Node `tls`/OpenSSL; Python `websockets` -> `ssl` module; Go `gorilla/websocket` -> `crypto/tls`; browsers -> their own stack.
- Never use `ws://` outside localhost; check the proxy-to-backend hop as well as the edge.

## Post-quantum status

- No PQC setting in the protocol; `wss` inherits the TLS handshake. Hybrid `X25519MLKEM768` by default with OpenSSL 3.5+ (NGINX/Envoy builds, Python linked to 3.5), Node 22.20+/24.9+, Go 1.24+ (go.mod `go` line >= 1.24). Windows SChannel hybrids are off by default (see os `windows-server` skill).
- Long-lived sockets carry hours of data under one key exchange: prime harvest-now-decrypt-later target. Reconnect re-handshakes, so PQ rollout at the terminator needs no client change.

## Actions

1. Use `wss://` everywhere; prefer TLS 1.3 at the terminator.
2. Upgrade terminators/runtimes to PQ-capable versions; avoid hard-coded classical curve lists (`ecdhCurve`, Go `CurvePreferences`).
3. Re-encrypt the proxy-to-backend leg.
4. Authenticate connections explicitly; do not rely on `Origin` or masking.

## Verification gaps

- RFC 6455 section 10.6 (confidentiality) text not retrieved in the 2026-12-05 fetch (page truncated); statements above rest on sections 3 and 4.1.

## Sources

- https://www.rfc-editor.org/rfc/rfc6455.html (fetched 2026-12-05)
- https://www.rfc-editor.org/rfc/rfc8441.html (fetched 2026-12-05)

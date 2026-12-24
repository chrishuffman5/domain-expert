# Server-Sent Events Encryption and Post-Quantum Status

> Baseline from standards text fetched 2026-12-05. Documentation baseline, not a runtime audit. SSE is a WHATWG HTML feature over plain HTTP; it defines no cryptography.

## Storage encryption

- The protocol stores nothing. Clients must not cache the stream (the spec sets request cache mode `no-store`).
- Server-side replay buffers used for `Last-Event-ID` resumption, LLM transcripts and log streams are application/broker storage: encrypt them where they live.
- Never put secrets in `id:` values: the browser echoes them in the `Last-Event-ID` request header.

## Transport encryption

- None in the spec. The WHATWG section has no TLS/HTTPS requirement; serve the stream over `https://` and let the HTTP terminator (CDN, LB, proxy, or app runtime) supply TLS.
- `withCredentials` (default false) sets credentials mode `include` for cross-origin streams; requires CORS with credentials. `EventSource` cannot set headers, so auth tokens end up in cookies or query strings: keep query-string tokens short-lived and out of access logs.
- HTTP/2 multiplexes streams over one TLS connection; keepalive comments (~15 s) keep proxies from cutting idle streams.

## Post-quantum status

- SSE has no PQC aspect of its own. Hybrid `X25519MLKEM768` is negotiated when the terminator supports it (OpenSSL 3.5+ default, Node 22.20+/24.9+, Go 1.24+ with go.mod `go` >= 1.24; Windows SChannel hybrids off by default, see the os `windows-server` skill).
- Long-lived streams are harvest-now-decrypt-later targets; the proxy-to-origin hop needs the same treatment.

## Actions

1. Serve SSE only over HTTPS on a PQ-capable terminator; prefer TLS 1.3.
2. Re-encrypt the proxy-to-origin leg.
3. Keep stream tokens short-lived; scrub query-string tokens from logs.
4. Encrypt server-side event replay stores.

## Sources

- https://html.spec.whatwg.org/multipage/server-sent-events.html (fetched 2026-12-05)

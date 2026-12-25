# Socket.IO Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Socket.IO encrypts nothing at rest** and has no encryption options. State lives in the adapter:
  - Built-in adapter: in memory; with connection state recovery it keeps socket `id`, rooms, `data` and missed packets for `maxDisconnectionDuration` (no default stated; set a finite value).
  - Redis (Pub/Sub) adapter: relays only, "there are no keys stored in Redis"; no connection state recovery.
  - Redis Streams adapter: packets go through a Redis stream (`maxLen` default 10,000) and, with recovery enabled, sessions are stored as Redis keys (`sio:session:` prefix).
- Adapters do not sign, encrypt or authenticate messages ("assumes that Redis is part of the trusted internal infrastructure"). Anyone who can read Redis traffic or the stream can read payloads; Redis at-rest encryption is the Redis deployment's job (database plugin `redis` skill).
- Never put long-lived secrets in event payloads. The private recovery session ID is a bearer secret; the public `socket.id` is not.

## Transport encryption

- Socket.IO has no TLS options of its own: pass a Node `https.createServer({ key, cert })` or `http2.createSecureServer({ allowHTTP1: true, ... })` to `new Server(...)`. TLS versions, ciphers and groups come from Node.js `tls` and its bundled OpenSSL.
- **mTLS:** `requestCert: true` + `ca: [...]` on the server; read the peer cert in `io.engine.on("connection")` (it is gone after the handshake). Clients pass `key`/`cert`/`ca`.
- Both Engine.IO transports (long-polling and WebSocket) ride the same HTTPS origin, so one terminator covers both.
- **Adapter links:** docs examples use plain `redis://`; the docs recommend "Redis ACLs, authentication, TLS, firewall rules, private networking". Enable TLS on the Redis client yourself.
- Behind NGINX/HAProxy/LB, TLS (and PQ) is decided there; check the proxy-to-Node leg too.

## Post-quantum status

- Node 22.20+/24.9+ bundle OpenSSL 3.5, which offers hybrid `X25519MLKEM768` by default; older Node lines are classical only. Check `node -p process.versions.openssl`.
- Never set a classical-only `ecdhCurve` in the HTTPS server options; it drops the hybrid group.
- Socket.IO has no PQC roadmap; JWT/handshake `auth` tokens remain classical. Detail: cli-scripting `nodejs` skill.

## Actions

1. Terminate TLS on Node 22.20+/24.9+ or an OpenSSL 3.5+ proxy; prefer TLS 1.3.
2. Enable TLS + ACL auth on every Redis adapter connection; keep Redis on a private network.
3. Set a finite `maxDisconnectionDuration`; treat Redis Streams contents as sensitive.
4. Use the `auth` handshake payload with short-lived tokens rather than query strings.

## Verification gaps

- socket.io docs do not state Node version requirements for TLS or any TLS defaults; OpenSSL 3.5 bundling in Node 22.20/24.9 carried from the batch brief and `nodejs` skill.
- `maxDisconnectionDuration` default is not stated on the recovery page; the server source sets 2 minutes (checked 2026-12-25).

## Sources

- https://socket.io/docs/v4/server-initialization/ (fetched 2026-12-05)
- https://socket.io/docs/v4/redis-adapter/ (fetched 2026-12-05)
- https://socket.io/docs/v4/redis-streams-adapter/ (fetched 2026-12-05)
- https://socket.io/docs/v4/connection-state-recovery (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (located via search 2026-12-05, not fetched)
- https://nodejs.org/api/tls.html (runtime reference, not fetched)

# NATS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running nats-server version and its config.

## Storage encryption

- **JetStream at-rest encryption is opt-in**: it applies once the `jetstream {}` block has a `key`. Covers "stream data and metadata on disk" (KV and Object Store buckets are streams).
- Ciphers: **ChaCha20-Poly1305 by default**; `cipher: aes` switches to AES-GCM. The startup log names the active cipher.
- Key hierarchy: the server key wraps per-stream keys, which are persisted. Keep the key out of the file (`key: $JS_KEY` from the environment). TPM-backed keys exist (see the JetStream config reference).
- Rotation: restart with the new `key` and the old one in `prev_key`; the server re-wraps per-stream keys. Remove `prev_key` after the rotation restart, or the retired key stays live.
- A wrong key hides streams ("unable to recover keys") rather than destroying them; restarting with the correct key restores them.
- Core NATS (non-JetStream) stores nothing. Config files hold NKey seeds/credentials: protect `.creds` files and operator/account signing keys offline.

## Transport encryption

- **TLS is off until configured.** The top-level `tls {}` block covers client connections only. Monitoring, WebSocket, MQTT, leaf node, cluster and gateway listeners each need their own `tls {}`; "Turning on TLS for clients leaves cluster routes plaintext until you configure the cluster block too."
- Cluster and gateway TLS is always mutual: node certificates need both `serverAuth` and `clientAuth` key usages.
- Client mTLS: `verify: true`, or `verify_and_map: true` to map the certificate to a NATS user (do not set both).
- Handshake order: plaintext `INFO` first by default; `handshake_first` (`true`, `"auto"`, `"auto_fallback"` or a duration) runs TLS before any protocol byte.
- Hardening keys: `min_version`, `cipher_suites` (values must match the Go version used to build the server), `curve_preferences`, `pinned_certs`, `ocsp_peer` (default `false`); handshake `timeout`.
- TLS library: Go `crypto/tls` in nats-server and nats.go; other clients use their runtime's stack (JSSE, OpenSSL, SChannel).

## Post-quantum status

- No NATS PQC statement found. nats-server inherits Go `crypto/tls`: hybrid `X25519MLKEM768` is offered by default with Go 1.24+ only when the build's `go.mod` declares `go 1.24`+ and `curve_preferences` is unset.
- The TLS reference lists `curve_preferences` but names no ML-KEM value: never set it on PQ-capable builds.
- NKeys/JWTs are Ed25519 only (forgery-later risk for long-lived operator/account keys).
- Read `pqc-security.md` for the exposure inventory, client matrix, verification and interim hardening.

## Actions

1. Add `tls {}` to every listener in use (client, cluster, gateway, leafnodes, websocket, mqtt, monitoring); require mTLS on routes, gateways and leaf nodes.
2. Set `min_version` to TLS 1.3 where every client supports it; leave `curve_preferences` unset.
3. Enable JetStream encryption with an environment- or TPM-sourced `key`; rehearse `prev_key` rotation.
4. Check `go version -m nats-server` for the Go version and `tlsmlkem` default; upgrade every server in the cluster/supercluster.
5. Keep operator and account signing keys offline; use scoped signing keys.

## Verification gaps

- Default and accepted values for `min_version` and `curve_preferences` not stated in the TLS reference (2026-12-05).
- Whether `curve_preferences` accepts an ML-KEM hybrid name not stated.
- nats-server release `go.mod` `go` line not checked in this pass.

## Sources

- https://docs.nats.io/running-a-nats-service/configuration/securing_nats/tls (fetched 2026-12-05)
- https://docs.nats.io/reference/config/tls (fetched 2026-12-05)
- https://docs.nats.io/running-a-nats-service/nats_admin/jetstream_admin/encryption_at_rest (fetched 2026-12-05)
- https://docs.nats.io/reference/config/jetstream/tpm (located via search 2026-12-05, not fetched)
- https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent; `tlsmlkem` and `go.mod` semantics)

# RabbitMQ Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **No at-rest encryption documented** for message stores, quorum queue/stream segments or Khepri/Mnesia metadata in the TLS guide read; use volume or file-system encryption on the data directory and on backups.
- "Configuration value encryption" covers config values only (passwords in the classic config format), not message data.
- Protect the Erlang cookie and TLS private keys with file permissions; they are local files.
- Encrypt sensitive payloads in the application (envelope encryption with a KMS) when the broker host or its backups are not trusted.

## Transport encryption

- TLS comes from Erlang/OTP (`ssl`, `crypto`, `public_key`), which uses the OpenSSL that `crypto` was built against.
- Erlang 26/27 enable TLS 1.3 and 1.2 by default; TLS 1.3 needs a build against a recent OpenSSL. TLS 1.0/1.1 are deprecated. Restrict with `ssl_options.versions`.
- Client listener: `listeners.ssl.default = 5671`; disable plaintext with `listeners.tcp = none`.
- mTLS: `ssl_options.verify = verify_peer` plus `ssl_options.fail_if_no_peer_cert = true`; `depth` for intermediate CAs.
- Remove `client_renegotiation` / `secure_renegotiate` once TLS 1.3 is enabled (TLS 1.2-only options).
- Separate TLS settings exist for inter-node distribution (clustering TLS guide), management/HTTP API, Stream, MQTT, STOMP and WebSocket listeners, and Shovel/Federation client links. Each stays plaintext or classical unless configured.
- Inter-node distribution (25672) is plaintext unless `inter_node_tls.config` is used: the most commonly missed channel.

## Post-quantum status

- RabbitMQ has no PQC setting; it inherits Erlang/OTP `ssl`. OTP ssl 11.5 (OTP 28 line) added TLS 1.3 hybrids `x25519mlkem768`, `secp256r1mlkem768`, `secp384r1mlkem1024`; OTP 29 offers only `x25519mlkem768` of these by default. ML-DSA certificates since OTP 28.1.
- RabbitMQ 4.3.7+ and 4.4.x support OTP up to 29.x; the compatibility matrix notes Erlang 28.5 adds PQC support.
- Full inventory, `advanced.config` example and verification: `pqc-security.md`.

## Actions

1. Enable inter-node TLS and disable plaintext listeners (`listeners.tcp = none`).
2. Upgrade to a RabbitMQ series that supports OTP 28.5+/29, then confirm with `rabbitmqctl eval 'ssl:groups(default).'`.
3. Apply TLS (and groups) to every plugin listener and every Shovel/Federation URI.
4. Encrypt the data directory volume and backups.
5. Require `verify_peer` + `fail_if_no_peer_cert` where clients can hold certificates.

## Verification gaps

- At-rest encryption: not stated in the TLS guide as of 2026-12-05 (absence, not an explicit "unsupported" statement).
- OTP 28.x default group list and the minimum OpenSSL needed for ML-KEM are not stated.

## Sources

- https://www.rabbitmq.com/docs/ssl (fetched 2026-12-05)
- https://www.rabbitmq.com/docs/which-erlang (fetched 2026-12-05)
- https://www.erlang.org/doc/apps/ssl/ssl.html (fetched 2026-12-05)
- https://www.erlang.org/docs/28/apps/ssl/notes.html (fetched 2026-12-05)
- https://www.erlang.org/doc/apps/ssl/ssl_hardening.html (fetched 2026-12-05)

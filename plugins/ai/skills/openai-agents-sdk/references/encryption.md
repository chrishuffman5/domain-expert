# OpenAI Agents SDK Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the installed `openai-agents` / `@openai/agents` version.

## Storage encryption

- **Sessions:** the SDK persists conversation items in the backend you choose. `SQLiteSession("id")` without a path is in-memory; with a path it is a plaintext SQLite file, and the docs say the application must restrict access to the file, its storage and backups. Redis, SQLAlchemy, MongoDB and Dapr backends inherit that store's at-rest encryption; the docs make no encryption claim for them.
- **`EncryptedSession`** (`agents.extensions.memory`, `pip install 'openai-agents[encrypt]'`): a wrapper around any session that applies Fernet encryption with a per-session key derived by HKDF (master key, session ID as non-secret salt, info `agents.session-store.hkdf.v1`). `ttl` (seconds, default 600) skips expired items on read; the docs do not say they are deleted. Use a random key from `Fernet.generate_key()`, not a password. Store the key apart from the database; losing it makes records unreadable; changing it does not re-encrypt old records. The wrapper "does not verify the completeness or order of conversation history" and accepts unencrypted items.
- **TypeScript:** ships `MemorySession`, `OpenAIConversationsSession` and `OpenAIResponsesCompactionSession`; no encrypted wrapper is documented.
- **RunState:** serialized approval state is yours to store; the SDK does not encrypt it.
- **Server-side state:** `OpenAIConversationsSession` and `previous_response_id` keep data at OpenAI (Conversations until deleted; stored Responses 30 days). OpenAI states AES-256 at rest and offers EKM (see the `openai-api` skill's `references/encryption.md`).
- **Tracing:** on by default in server runtimes; the default exporter sends spans, including tool I/O, to OpenAI. Use `trace_include_sensitive_data=False` or `set_trace_processors()` to keep data in-house.

## Transport encryption

- Model calls go to the OpenAI API over TLS 1.2+ (OpenAI enterprise privacy page) through the `openai` client; the runtime's TLS stack applies (Python `ssl`, Node.js bundled OpenSSL).
- MCP: `MCPServerStdio` has no network crypto; Streamable HTTP MCP servers are separate TLS endpoints; hosted MCP tools are called from OpenAI's servers.
- Realtime: WebSocket in Node/Python, WebRTC in browsers with ephemeral `ek_...` client secrets.

## Post-quantum status

- No SDK PQC setting. No OpenAI page fetched here states hybrid ML-KEM on OpenAI endpoints [UNVERIFIED].
- Client side: Node.js official builds v22.20+/v24.9+ bundle OpenSSL 3.5 (default groups include `X25519MLKEM768`); Python offers it when linked to OpenSSL 3.5+.
- Stored sessions are symmetric-encrypted (Fernet) when wrapped; the harvest-now-decrypt-later exposure is mainly transport capture and unwrapped stores.

## Actions

1. Wrap persisted sessions in `EncryptedSession` with a KMS-held master key, or use a backend with encryption at rest; restrict file and backup access.
2. Encrypt stored `RunState` blobs yourself.
3. Disable or scrub tracing for sensitive workloads; replace processors if data must stay in-house.
4. Keep runtimes on OpenSSL 3.5+ and never pass a custom HTTP client pinned to classical curves.
5. Serve Streamable HTTP MCP servers over TLS and verify with `openssl s_client -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- Whether `EncryptedSession` encrypts session metadata or IDs; whether TTL-expired items are deleted; trace retention at OpenAI: not stated as of 2026-12-05.

## Sources

- https://openai.github.io/openai-agents-python/sessions/ (fetched 2026-12-05)
- https://openai.github.io/openai-agents-python/sessions/encrypted_session/ (fetched 2026-12-05)
- https://openai.github.io/openai-agents-python/tracing/ (cited by this skill, not re-fetched)
- https://openai.com/enterprise-privacy/ (fetched 2026-12-05)
- https://developers.openai.com/api/docs/guides/your-data (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
Re-verified 2026-12-25: https://github.com/openai/openai-agents-python (v0.30.0, `EncryptedSession` signature)

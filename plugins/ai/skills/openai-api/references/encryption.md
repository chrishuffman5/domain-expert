# OpenAI API Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your organization's data controls and SDK version.

## Storage encryption

- **At rest:** OpenAI states "Data encryption at rest (AES-256)" for business data, including the API Platform (enterprise privacy page). Key hierarchy is not described.
- **Customer-managed keys:** Enterprise Key Management (EKM) encrypts customer content "using keys managed by your own external Key Management System"; BYOK with AWS KMS, Google Cloud and Azure Key Vault. Not supported for Assistants (`/v1/assistants`) or vision fine-tuning.
- **Retention:** abuse-monitoring logs are kept up to 30 days for all endpoints. Application state: Responses with `store: true` (default) 30 days; Conversations, Files, Vector stores and Batches until deleted (Files can use `expires_after`). Background mode keeps response data on disk about 10 minutes for polling.
- **ZDR / Modified Abuse Monitoring:** require prior OpenAI approval per org or project. ZDR forces `store=false` on `/v1/responses` and Chat Completions; Conversations, Files, Vector stores and Batch are not ZDR-eligible.
- **Data residency:** regional storage and processing are described in OpenAI's separate data-residency guide (not fetched); regional pricing is +10% for newer models (see `model-selection`).
- **Client side:** `OPENAI_API_KEY` is a bearer secret; the SDKs do not encrypt it. Use project-scoped keys from a secret manager.

## Transport encryption

- OpenAI states TLS 1.2+ for data in transit between customers and OpenAI and between OpenAI and its service providers.
- The SDK runtime decides the client TLS stack: `openai-python` uses `httpx` over Python `ssl`; `openai-node` uses the runtime's fetch/undici over Node's bundled OpenSSL. A custom `http_client` or `fetch` inherits its own TLS config.
- Realtime: WebSocket (`wss://`) and WebRTC from browsers with ephemeral client secrets; never send a standard API key to a browser.
- Remote MCP servers used via the built-in MCP tool are called by OpenAI's servers, not your client.

## Post-quantum status

- No PQC parameter in the API, and no OpenAI page fetched here states that `api.openai.com` accepts hybrid ML-KEM [UNVERIFIED].
- Client side: Node.js official builds v22.20+/v24.9+ bundle OpenSSL 3.5, whose default groups include `X25519MLKEM768`; Python offers it when linked to OpenSSL 3.5+.

## Actions

1. Set `store: false` (or get ZDR approval) where stored responses are a risk; delete Files, Vector stores and Conversations explicitly.
2. Use EKM where key control is required; check endpoint coverage first.
3. Keep keys project-scoped in a secret manager; mint ephemeral secrets for browser Realtime.
4. Upgrade client runtimes to OpenSSL 3.5+ and never pin classical curves in a custom HTTP client.
5. Test: `openssl s_client -connect api.openai.com:443 -tls1_3 -groups X25519MLKEM768`; record as an observation, not a vendor guarantee.

## Verification gaps

- Data-residency regions and enablement; EKM key-rotation behaviour; minimum TLS on Realtime endpoints: not stated on the pages fetched as of 2026-12-05.

## Sources

- https://developers.openai.com/api/docs/guides/your-data (fetched 2026-12-05)
- https://openai.com/enterprise-privacy/ (fetched 2026-12-05)
- https://developers.openai.com/api/docs/guides/realtime (cited by this skill, not re-fetched)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)

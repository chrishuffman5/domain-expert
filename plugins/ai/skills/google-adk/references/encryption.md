# Google ADK Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

ADK is a framework; it stores what its pluggable services store.
- **Credentials:** `adk create` writes `.env` with `GOOGLE_API_KEY` in plaintext for the API-key path. Never commit it. In production, prefer Vertex AI with Application Default Credentials / service accounts over API keys.
- **Sessions:** `InMemoryService` (dev, nothing persisted), `DatabaseSessionService` (your database, so encryption at rest is that database's: see the `database` plugin), `VertexAiSessionService` (Google-managed). `--session_service_uri sqlite://` writes a local unencrypted SQLite file unless the volume is encrypted.
- **Artifacts:** `InMemoryArtifactService` (dev) or `GcsArtifactService` (Cloud Storage bucket you own; encrypted at rest by Google, with CMEK set on the bucket).
- **Model-side retention (Gemini on Google Cloud):** in-memory caching is deleted within 24 hours. Durable cache is "encrypted with Google default encryption", deleted within 24 hours, and **does not support CMEK**. Disable caching per project with `cacheConfig` `disableCache: true`, or set retention type `EPHEMERAL` to keep only in-memory caching.
- **Abuse logging:** Google may log prompts for abuse detection under the GCP Terms of Service. Grounding with Google Search stores derived queries for up to 3 days and cannot be disabled. Google states it won't train or fine-tune on your data without permission.
- **Zero data retention** requires: request-response logging off (the default), no Live API session resumption, `store = false` on the Interactions API, caching off, and no Search grounding.

## Transport encryption

- Model calls go to `*.googleapis.com` over TLS. Your ADK runtime's TLS library decides the client side: Python `ssl` (linked OpenSSL), Go `crypto/tls`, Node.js bundled OpenSSL, Java JSSE.
- Google Cloud encrypts traffic in transit. Google Cloud load balancers front Cloud Run/GKE, and service-to-service traffic uses ALTS (see `Post-quantum status`).
- A2A peers and `McpToolset` HTTP servers are separate TLS endpoints. stdio MCP has no network transport.

## Post-quantum status

- ADK has no PQC option. `*.googleapis.com` and Google Cloud load balancers negotiate hybrid ML-KEM by default (since Oct 2026, deferrable to Oct 2027); ALTS uses ML-KEM; HA VPN is classical only.
- Client side: Python needs `ssl` linked to OpenSSL 3.5+. Go needs Go 1.24+ **and** a `go.mod` `go` line >= 1.24. Node.js v22.20.0+ bundles OpenSSL 3.5.2. Java waits on JEP 527 (Candidate, unscheduled).

## Actions

1. Replace `.env` API keys with service-account/ADC auth on Vertex AI for anything beyond local dev.
2. Use `GcsArtifactService` and a managed or encrypted database for sessions. Put CMEK on buckets and databases where key custody matters.
3. If prompts must not persist, disable caching via `cacheConfig` and avoid Search grounding.
4. Check runtimes: `python3 -c "import ssl; print(ssl.OPENSSL_VERSION)"`, `node -p process.versions.openssl`, `go version` plus the `go.mod` `go` line.
5. For A2A/MCP servers you host, check the load balancer SSL policy is not set to defer post-quantum key exchange.

## Verification gaps

- `adk.dev` pages were not re-fetched in this round. Encryption of `VertexAiSessionService` / Agent Engine session and memory data and its CMEK support were not stated on the zero-data-retention page.

## Sources

- https://docs.cloud.google.com/gemini-enterprise-agent-platform/resources/zero-data-retention (fetched 2026-12-05; redirected from cloud.google.com/vertex-ai/generative-ai/docs/data-governance)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (fetched 2026-12-05 by an earlier agent: LB hybrid ML-KEM default, ALTS ML-KEM, HA VPN classical)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent)
- https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05: bundles OpenSSL 3.5.2)
- https://adk.dev/sessions/ and https://adk.dev/artifacts/ (fetched 2026-08-05 via `sessions-state-artifacts.md`)

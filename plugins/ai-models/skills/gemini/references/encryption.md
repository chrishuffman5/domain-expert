# Gemini Encryption and Post-Quantum Status

> Baseline from Google documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the route in use (Gemini Developer API vs Vertex AI / Gemini Enterprise Agent Platform).

## Storage encryption

- Gemini Developer API (paid): prompts and responses are not used to improve Google products; they are logged for a limited, unstated period for abuse detection. Guaranteed ZDR needs Vertex AI.
- Developer API retention exceptions: Grounding with Google Search or Maps stores data 30 days (cannot be disabled); Interactions API stores state unless `store=false`; Files API keeps files until deleted or expired; explicit caches persist for their TTL; implicit cache is RAM-only, per project, 24-hour TTL.
- Vertex AI: in-memory caching (not at rest, deleted within 24 hours) and durable caching (Google default encryption, deleted within 24 hours) are on by default. CMEK is not supported for durable caching; turn caching off per project via the cacheConfig API for ZDR.
- Vertex AI ZDR also requires: request-response logging off, Live session resumption off, `store=false`, no Grounding with Google Search (query logs up to 3 days) or Maps (30 days). Deep Research session data is kept 7 days, encrypted at rest.
- Google does not train on Vertex customer data without permission.

## Transport encryption

- Both routes are `*.googleapis.com` hosts: `generativelanguage.googleapis.com` and `aiplatform.googleapis.com`.
- Google front ends terminate TLS; Google's encryption-in-transit doc covers ALTS internally (ML-KEM) and load balancers.
- Client TLS comes from the SDK runtime (Python OpenSSL, Node bundled OpenSSL, Go crypto/tls).

## Post-quantum status

- Google states googleapis.com endpoints and Cloud load balancers offer hybrid ML-KEM (LBs by default since Oct 2026); ALTS uses ML-KEM internally.
- The client decides: an OpenSSL < 3.5 container, Go < 1.24, or a TLS-inspecting proxy negotiates classical.

## Actions

1. Test from the deployment host: `openssl s_client -connect generativelanguage.googleapis.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
2. Use Vertex AI for ZDR, and turn off durable caching, logging, grounding and stored state as listed above.
3. Run SDKs on OpenSSL 3.5+ or Go 1.24+ (go.mod `go 1.24`+); check egress proxies.
4. Apply CMEK to Vertex resources that support it; do not assume it covers caches.

## Verification gaps

- CMEK coverage for Gemini inference, tuning and batch not confirmed (security-controls page body not retrieved 2026-12-05).
- Developer API abuse-log retention period not stated.

## Sources

- https://ai.google.dev/gemini-api/docs/zdr (fetched 2026-12-05)
- https://docs.cloud.google.com/vertex-ai/generative-ai/docs/vertex-ai-zero-data-retention (fetched 2026-12-05)
- https://docs.cloud.google.com/vertex-ai/generative-ai/docs/security-controls (fetched 2026-12-05; body truncated)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (verified in an earlier round 2026-12-05)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent)
- https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)

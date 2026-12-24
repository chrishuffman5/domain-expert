# Kimi Encryption and Post-Quantum Status

> Baseline from Moonshot AI documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the endpoint and region in use.

## Storage encryption

- Hosted Kimi API (`api.moonshot.ai`): no Moonshot statement on API input/output retention, training use, encryption at rest, zero-data-retention or customer-managed keys was found on a Moonshot-owned page as of 2026-12-05.
- Platform docs moved: `platform.moonshot.ai/docs/...` now 302-redirects to `platform.kimi.ai`. That host's privacy policy names a different operating entity, so it is not cited here until the owner confirms the domain (logged for vetting). Do not assume its consumer terms govern API data.
- Self-hosted Kimi weights (`huggingface.co/moonshotai`): storage encryption is your volume/object-store encryption; K3 is about 2.8T parameters, so the weight store is a large, high-value artifact.

## Transport encryption

- Hosted API: HTTPS only in Moonshot's examples (`https://api.moonshot.ai/v1`); no TLS-version or cipher statement found [UNVERIFIED].
- Client side: OpenAI-compatible SDKs inherit their runtime TLS (Python's linked OpenSSL, Node's bundled OpenSSL, Go `crypto/tls`).
- Self-hosted serving (vLLM, SGLang): your TLS terminator decides the protocol; keep the inference port off public networks.
- Downloads: integrity comes from pinning the Hugging Face commit and the per-file SHA-256 digests.

## Post-quantum status

- No Moonshot PQC statement for the Kimi API [UNVERIFIED]; test it (Action 2).
- A PQ-capable server still negotiates classical unless the client offers the hybrid group: Python linked to OpenSSL 3.5+, Node 22.20.0+ or 24.9.0+ (OpenSSL 3.5.x), Go 1.24+ with go.mod `go 1.24`+.
- Moonshot publishes no weight signatures [UNVERIFIED]; SHA-256 digests resist quantum attack, any future signing would be classical today.

## Actions

1. Classify data before using the hosted API: retention, training use and storage region are not documented on a Moonshot-owned page.
2. Test the endpoint: `openssl s_client -connect api.moonshot.ai:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client). A classical group means harvest-now-decrypt-later exposure.
3. Run SDKs on a PQ-capable runtime (see Post-quantum status).
4. For sensitive workloads self-host the open weights behind a PQ-capable TLS terminator (OpenSSL 3.5+ or Go 1.24+ proxy, or a cloud load balancer whose documented policy offers hybrid ML-KEM; see the cloud-platforms skills).
5. Pin weight shards to a commit, verify SHA-256 digests before load, and encrypt the weight store.

## Verification gaps

- API retention, training use, data region, at-rest encryption, TLS versions, ZDR and CMEK not stated on Moonshot-owned pages as of 2026-12-05.
- Ownership of `platform.kimi.ai` (redirect target of `platform.moonshot.ai`) pending owner confirmation.

## Sources

- https://platform.moonshot.ai/docs/guide/faq (fetched 2026-12-05; 302 to platform.kimi.ai, target not cited)
- https://huggingface.co/moonshotai/Kimi-K3 (cited in SKILL.md; not re-fetched)
- https://nodejs.org/en/blog/release/v22.20.0 (verified in an earlier round 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (verified in an earlier round 2026-12-05)
- https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)

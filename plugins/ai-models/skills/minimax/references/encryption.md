# MiniMax Encryption and Post-Quantum Status

> Baseline from MiniMax documentation, 2026-12-05. Documentation baseline, not a runtime audit: verify against the endpoint in use.

## Storage encryption

- Hosted MiniMax API: the API privacy policy (`platform.minimax.io/protocol/privacy-policy`) did not render its text on 2026-12-05, so retention, storage region, training use, encryption at rest, ZDR and customer-managed keys are not stated here [UNVERIFIED].
- Self-hosted MiniMax-M3 weights (`huggingface.co/MiniMaxAI`, `github.com/MiniMax-AI`): storage encryption is your volume/object-store encryption.

## Transport encryption

- Hosted API: no TLS-version or cipher statement found [UNVERIFIED].
- Self-hosted serving (vLLM, SGLang per MiniMax's local-deploy guide): your TLS terminator decides the protocol; keep the inference port off public networks.
- Downloads: integrity comes from pinning the repository revision and its SHA-256 digests.

## Post-quantum status

- No MiniMax PQC statement for the hosted API [UNVERIFIED]; test it (Action 2).
- Clients only get hybrid key exchange on a PQ-capable runtime (OpenSSL 3.5+, Node 22.20.0+/24.9.0+, Go 1.24+ with go.mod `go 1.24`+).
- MiniMax publishes no weight signatures [UNVERIFIED]; any signing would be classical today, while SHA-256 digests resist quantum attack.

## Actions

1. Read the API privacy policy and terms in a browser before sending sensitive data; record retention and region.
2. Test the endpoint: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client), using the host from your platform base URL.
3. For sensitive workloads self-host M3 behind a PQ-capable TLS terminator (OpenSSL 3.5+ or Go 1.24+ proxy, or a cloud load balancer whose documented policy offers hybrid ML-KEM; see the cloud-platforms skills).
4. Pin M3 to a revision, verify SHA-256 digests before load, and encrypt the weight store.

## Verification gaps

- API retention, region, at-rest encryption, TLS versions, ZDR and CMEK not stated on pages read as of 2026-12-05 (privacy policy page rendered no text).

## Sources

- https://platform.minimax.io/protocol/privacy-policy (fetched 2026-12-05; no policy text rendered)
- https://platform.minimax.io/protocol/terms-of-service (located via search 2026-12-05, not fetched)
- https://platform.minimax.io/docs/guides/local-deploy (cited in SKILL.md; not re-fetched)
- https://huggingface.co/MiniMaxAI/MiniMax-M3 (cited in SKILL.md; not re-fetched)

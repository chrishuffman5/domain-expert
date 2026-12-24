# Mistral Encryption and Post-Quantum Status

> Baseline from Mistral AI documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your plan, region and serving stack.

## Storage encryption

- Hosted API (La Plateforme): Mistral states all data at rest is encrypted with AES-256. Key hierarchy and customer-managed keys (BYOK) are not described on the pages read.
- Location: data is hosted in the EEA by default; requests sent to the US API endpoint are processed in the US. Some features may transfer data outside the EU to subprocessors listed in the Trust Center; Enterprise customers can ask to disable those features.
- Zero data retention: by request and approval only (pay-as-you-go, stateless endpoints: chat/FIM completions, embeddings, moderation, classification, OCR, speech). Not covered: Agents, batch files, Conversations, Libraries, `/v1/files`, Vibe Work, Chat, Studio Observability traces; Labs and Public Preview models excluded. Once approved it shows under Admin Panel > Vibe > Privacy.
- Default API retention period: not stated on the pages read.
- Self-hosted Apache-2.0 checkpoints (`huggingface.co/mistralai`): storage encryption is your volume/object-store encryption.

## Transport encryption

- Hosted API: TLS 1.2+ (Mistral help center). TLS 1.3 and cipher suites not stated.
- Self-hosted serving (vLLM): your TLS terminator decides the protocol; keep the inference port off public networks.
- Downloads: integrity comes from pinning the Hugging Face commit and SHA-256 digests.

## Post-quantum status

- Mistral's encryption page makes no PQC statement for the hosted API [UNVERIFIED]; test it (Action 2).
- Self-hosted: PQC is decided by your TLS terminator. Publisher signatures, where used, are classical today [UNVERIFIED]; SHA-256 digests resist quantum attack.

## Actions

1. For sensitive prompts, request ZDR and keep traffic on stateless endpoints; stateful features store data regardless.
2. Test the endpoint: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client). A classical group means harvest-now-decrypt-later exposure.
3. Pin the region deliberately (EEA default vs US endpoint) and review the Trust Center subprocessor list.
4. Self-host behind a PQ-capable TLS terminator (OpenSSL 3.5+ or Go 1.24+ proxy, or a cloud load balancer whose documented policy offers hybrid ML-KEM; see the cloud-platforms skills); pin and verify weights.

## Verification gaps

- Default API retention period, KMS/key hierarchy, BYOK, TLS 1.3 and PQ plans not stated as of 2026-12-05.

## Sources

- https://help.mistral.ai/en/articles/347626-how-does-mistral-ensure-that-my-data-remains-encrypted-and-secure-in-transit-and-at-rest (fetched 2026-12-05)
- https://help.mistral.ai/en/articles/347629-where-do-you-store-my-data-or-my-organization-s-data (fetched 2026-12-05)
- https://docs.mistral.ai/admin/monitor-comply/zero-data-retention (fetched 2026-12-05)
- https://huggingface.co/mistralai/Mistral-Large-3-675B-Instruct-2512 (cited in SKILL.md; not re-fetched)

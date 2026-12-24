# AI System Encryption and Post-Quantum Status (vendor-neutral)

> Baseline from standards and government guidance fetched 2026-12-05. Documentation baseline, not a runtime audit. Provider-specific facts live in each product skill (`claude-api`, `claude-code`, `codex`, `openai-api`, ...), not here.

## Storage encryption

Inventory and encrypt every store an AI system creates; most of them hold sensitive data in plaintext by default:
- **Credentials:** API keys and OAuth tokens for model providers, MCP servers and tools. Keep them in an OS keychain or secret manager, not dotfiles.
- **Local agent state:** session transcripts, history files, debug logs, caches and memory files written by coding agents (often plaintext with multi-week retention).
- **Provider-side data:** prompts/outputs retained for abuse monitoring, files, batches, uploaded skills, fine-tuning data. Check each provider's retention, ZDR eligibility per feature and customer-managed key (CMEK/BYOK) options.
- **Pipeline data:** training and fine-tuning corpora, embeddings and vector stores, RAG source stores, model weights and adapters, evaluation sets.
- OWASP LLM02 (Sensitive Information Disclosure) lists encryption alongside access control and data classification; LLM03/LLM04 (supply chain, poisoning) call for provenance and tamper detection of models and datasets.

## Transport encryption

- Every hop is a separate TLS endpoint: SDK/CLI to model API, gateway/proxy, remote MCP (Streamable HTTP), vector DB, object store, telemetry collector. stdio MCP has no transport crypto.
- The client runtime decides the TLS stack and key-exchange groups (OpenSSL, Node.js, Go, rustls, JSSE, SChannel). TLS-inspecting proxies re-terminate TLS and choose the groups on each leg.
- Require TLS 1.2+ (prefer 1.3) and mTLS for internal tool and MCP endpoints you control.

## Post-quantum status

- Long-lived AI data (training corpora, embeddings, conversation logs) is harvest-now-decrypt-later material. NIST IR 8547 deprecates quantum-vulnerable public-key algorithms in 2030 and disallows them in 2035.
- PQ support on provider API endpoints is decided per provider; no provider claim is made here. Hybrid `X25519MLKEM768` is the client default on OpenSSL 3.5+, Node.js 22.20+, Go 1.24+ (`go.mod` >= 1.24) and rustls 0.23 with aws-lc-rs.
- ML-DSA signing for model/artifact provenance tooling is not confirmed in a standards source read here [UNVERIFIED].

## Actions

1. Add AI credentials, transcripts, vector stores, datasets and model artifacts to the crypto and data inventory with owner, location and retention.
2. Encrypt them at rest with AES-256 under KMS-held keys; shorten local transcript retention.
3. Sign models, adapters and agent artifacts with rotatable keys; verify before load.
4. Upgrade client runtimes to hybrid-capable TLS; test endpoints with `openssl s_client -tls1_3 -groups X25519MLKEM768` and record results as observations, not vendor claims.
5. Map findings to OWASP LLM/MCP Top 10 and joint government AI data-security guidance.

## Verification gaps

- The CISA/NSA/FBI "AI Data Security" information sheet could not be fetched on 2026-12-05; its specific cryptographic recommendations are not summarized here.

## Sources

- https://genai.owasp.org/llm-top-10/ (cited by this skill, fetched 2026-08-05)
- https://owasp.org/www-project-mcp-top-10/ (cited by this skill, fetched 2026-08-05)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04 by an earlier agent)
- https://www.cisa.gov/news-events/alerts/2025/05/22/new-best-practices-guide-securing-ai-data-released (fetched 2026-12-05)
- https://media.defense.gov/2025/May/22/2003720601/-1/-1/0/CSI_AI_DATA_SECURITY.PDF (located via search 2026-12-05, fetch failed)

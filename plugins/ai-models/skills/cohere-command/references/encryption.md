# Cohere Command Encryption and Post-Quantum Status

> Baseline from Cohere documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the deployment in use. Partner routes (OCI, Microsoft Foundry, other clouds) follow that provider's controls.

## Storage encryption

- SaaS platform: Cohere "automatically delete[s] logged prompts and generations after 30 days", with legal, contractual and policy-violation exceptions.
- Zero data retention (ZDR) for qualifying enterprise customers: no prompts or generations are logged. Opted-out customers' data is not used for training.
- Private deployments (on-prem, isolated VPC) and third-party partner deployments: Cohere has no access to prompts or generations; at-rest encryption is yours.
- Model Vault (Standard): "data protected in transit and at rest" (no algorithm stated). Model Vault Encrypted: ZDR on by default, integrity-protected read-only image, prompts never written to durable storage in plaintext, keys generated inside the TEE and never shared with Cohere. No BYOK/CMEK option is described.
- Self-hosted Command A+ W4A4 checkpoint: storage encryption is your volume/object-store encryption.

## Transport encryption

- No TLS-version statement on the pages read for `api.cohere.com`.
- Model Vault Encrypted: Oblivious HTTP (OHTTP) end to end from the customer-side Cohere proxy into the TEE (Intel TDX or AMD SEV-SNP; GPU in confidential-computing mode). The load balancer sees only ciphertext. OHTTP keys are generated per VM at boot and rotated periodically. Available in the US; EU and Canada "coming soon".
- Self-hosted serving: your TLS terminator decides the protocol.

## Post-quantum status

- No Cohere PQC statement for the API or Model Vault [UNVERIFIED]; the OHTTP/TEE pages do not mention PQ.
- Hosted traffic inherits the endpoint in use; test it. Self-hosted weights inherit your serving stack.
- Weight integrity: SHA-256 digests resist quantum attack; signatures (e.g. OpenSSF `model-signing` [UNVERIFIED]) are classical today.

## Actions

1. Test the endpoint: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
2. Request ZDR and opt out of training for sensitive workloads, or use Model Vault Encrypted.
3. Put self-hosted A+ W4A4 behind a PQ-capable TLS terminator (OpenSSL 3.5+ or Go 1.24+ proxy) and keep the inference port private.
4. Pin checkpoints by revision and SHA-256 digest; verify before load.

## Verification gaps

- TLS versions, at-rest algorithm, and any BYOK/CMEK for the SaaS API not stated on the pages read as of 2026-12-05.

## Sources

- https://cohere.com/enterprise-data-commitments (fetched 2026-12-05)
- https://docs.cohere.com/v2/docs/model-vault/encrypted/encryption-key-management (fetched 2026-12-05)
- https://docs.cohere.com/v2/docs/model-vault/encrypted/faq (fetched 2026-12-05)
- https://docs.cohere.com/v2/docs/model-vault/encrypted/compliance (located via search 2026-12-05, not fetched)
- https://huggingface.co/CohereLabs/command-a-plus-05-2026-w4a4 (cited in SKILL.md; not re-fetched)

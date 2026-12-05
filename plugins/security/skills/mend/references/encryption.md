# Mend Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your Mend tenant and agent versions.

## Storage encryption

- Mend SaaS: AES-256 "enforced for all data" at rest, server-side, with keys held in the cloud provider's KMS (AWS or Azure). Covers stored code snippets and incremental data, new and existing.
- Key options: Mend.io-managed keys (recommended) or customer-managed keys. Upload via `POST /api/v3.0/orgs/{orgId}/settings/storage/encryption` (`multipart/form-data`, field `key_material_file`, Administrator + Bearer token). Key material: AWS a 32-byte AES key (`openssl rand -out aes-key.bin 32`); Azure an RSA 4096 key pair (`openssl genrsa -out keypair.pem 4096`). Key changes are limited to once every 10 minutes (HTTP 429).
- Certifications: ISO 27001 (with 27017/27701 controls), SOC 2 Type II.
- Local: Unified Agent config holds the API key and user key; CI secrets hold the same. Self-hosted Renovate stores tokens in its config/environment.

## Transport encryption

- SaaS UI, API and Unified Agent/CLI traffic use HTTPS to the Mend SaaS host (e.g. `saas.mend.io`); TLS versions are not stated in the docs read.
- Agent TLS comes from its runtime (the Unified Agent is a Java JAR, so the JDK's JSSE); CLI and Renovate (Node.js) use their own runtimes.
- Proxies doing TLS inspection must have their CA in the agent's Java truststore.

## Post-quantum status

- No Mend PQC feature, quantum-vulnerable finding type or CBOM export found (2026-12-05). AES-256 at rest is not Shor-exposed; the Azure RSA 4096 key-wrap option is classical.
- Mend's PQC value is dependency tracking: policies and Renovate rules that move crypto libraries to PQC-capable lines (see SKILL.md PQC section).

## Actions

1. Decide on Mend-managed vs customer-managed keys; if customer-managed, generate and store the key material in your KMS/HSM before upload.
2. Keep Mend API/user keys in CI secret stores and rotate them.
3. Run the Unified Agent on a current JDK so it negotiates TLS 1.3 (and hybrid ML-KEM once the JDK ships JEP 527, Candidate, unscheduled).
4. Add Renovate/Mend policies that upgrade OpenSSL, JDK, Go, .NET, BouncyCastle and pyca/cryptography to PQC-capable versions.

## Verification gaps

- TLS versions, data residency regions and plan limits for customer-managed keys: not stated on the pages read (2026-12-05).
- CycloneDX 1.6 (`cryptographic-asset`) support in the SBOM API: not stated.

## Sources

- https://docs.mend.io/platform/latest/data-encryption-configuration-guide (fetched 2026-12-05)
- https://www.mend.io/data-and-privacy-security/ (fetched 2026-12-05)
- https://docs.renovatebot.com/self-hosting/ (cited in SKILL.md; not re-fetched)

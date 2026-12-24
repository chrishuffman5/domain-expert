# Elastic Defend Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Cluster-side detail (Elasticsearch storage and TLS) lives in the `elasticsearch` (database) and `elastic-security` skills.

## Storage encryption

- **Agent policy on the endpoint: encrypted at rest** ("The entire Fleet Agent Policy is encrypted at rest", 9.0+ docs). Keys by OS:
  - Windows: DPAPI `CryptProtectData` with `CRYPTPROTECT_LOCAL_MACHINE` plus entropy from a `.seed` file.
  - Linux: key derived from the `.seed` file with PBKDF2, then AES-256 (the page writes "AES256-GSM"). Security "largely relies on file system permissions".
  - macOS: key material in the system keychain.
- The key sits on the same host as the ciphertext (no TPM/HSM or external KMS option documented). Treat this as protection against casual file reads, not against a local admin/root.
- **Events, alerts, response-action results**: stored in Elasticsearch data streams. Self-managed Elasticsearch has no built-in at-rest encryption (use volume encryption); Elastic Cloud encrypts data and snapshots by default, with customer-managed keys (AWS KMS, Azure Key Vault, Google Cloud KMS) on the Enterprise subscription. See `elastic-security` `references/encryption.md`.
- Integration secrets and connector credentials in Kibana depend on `xpack.encryptedSavedObjects.encryptionKey` (self-managed); see `elastic-security`.

## Transport encryption

| Channel | Stack | Default / control |
|---|---|---|
| Agent to Fleet Server, agent to ES/Logstash/Kafka outputs | Go `crypto/tls` | `ssl.supported_protocols` default `[TLSv1.2, TLSv1.3]`; `ssl.verification_mode: full`; Go default cipher suites when `ssl.cipher_suites` is unset |
| Fleet Server HTTPS (server side) | Go `crypto/tls` | `ssl.client_authentication` is `required` when `certificate_authorities` is set, otherwise `none` (mTLS is opt-in) |
| Kibana / Elasticsearch | Node.js / JDK | see `elastic-security` |

- `ssl.curve_types` accepts only P-256, P-384, P-521 and X25519: there is no ML-KEM value to select.
- Insecure options exist and must not reach production: `ssl.verification_mode: none`, and the cipher list still includes RC4/3DES/CBC suites (RC4 and some CBC suites are disabled by default).
- Certificate hot-reload is on by default (`ssl.certificate_reload.enabled: true`, 5s), but may default to `false` on some 8.19/9.3/9.4 patch releases: check before relying on short-lived certificates.

## Post-quantum status

- Elastic documents no ML-KEM option for Elastic Agent or Fleet Server. The only route to hybrid key exchange is Go's default (Go 1.24+ prefers X25519MLKEM768 when the main module's `go` line is >= 1.24) with `ssl.curve_types` left unset; which Go version and go.mod line each Elastic Agent build uses is not stated [UNVERIFIED].
- Elasticsearch TLS comes from the bundled JDK. OpenJDK JEP 527 (hybrid X25519MLKEM768 for TLS 1.3, preferred by default) is in JDK 27+ and 25.0.5+. Elasticsearch 9.5.5+ and 9.6, and the current 9.4.10 and 8.19.27, bundle JDK 27 (Elastic source, checked 2026-12-24), so they inherit the hybrid default; 9.5.0 to 9.5.4 bundle JDK 26 and stay classical. Verify with `GET /_nodes/jvm`.
- See the PQC section in `SKILL.md` for actions.

## Actions

1. Never ship `ssl.verification_mode: none`; keep `full` and set `certificate_authorities` on Fleet Server so mTLS is required.
2. Leave `ssl.curve_types` and `ssl.cipher_suites` unset (Go defaults) unless a compliance profile forces them; pinning curves blocks any future hybrid group.
3. Restrict `ssl.supported_protocols` to `[TLSv1.3]` where every peer supports it.
4. Lock down agent install directories: the policy encryption key is protected by file permissions on Linux/Windows.
5. Encrypt the Elasticsearch storage behind Defend data (volume encryption self-managed; CMK on Elastic Cloud Enterprise tier).

## Verification gaps

- Elastic Endpoint's own local state (quarantine, local event cache) encryption is not stated in the pages read as of 2026-12-05.
- Go toolchain version per Elastic Agent release is not stated in the Fleet docs read.

## Sources

- https://www.elastic.co/docs/reference/fleet/elastic-agent-ssl-configuration (fetched 2026-12-05)
- https://www.elastic.co/docs/reference/fleet/_agent_configuration_encryption (fetched 2026-12-05)
- https://www.elastic.co/docs/reference/fleet/fleet-server-secrets (fetched 2026-12-05)
- https://www.elastic.co/docs/deploy-manage/security/encrypt-deployment-with-customer-managed-encryption-key (fetched 2026-12-05)
- https://openjdk.org/jeps/527 (fetched 2026-12-05)

# SOPS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (SOPS CHANGELOG through 3.13.3) plus `pqc-security.md` (vendor sources fetched 2026-12-04). Documentation baseline, not a runtime audit: verify with `sops --version`.

## Storage encryption

- SOPS is a file-encryption tool, so storage encryption is its whole job. Each file gets one random data key; each value is encrypted with AES-256-GCM (`ENC[AES256_GCM,...]`) and the file carries an encrypted MAC over all values.
- The data key is wrapped once per master key and stored in the file's `sops:` metadata: age, PGP, AWS KMS, GCP KMS, Azure Key Vault (RSA-OAEP-256, hardcoded), HashiCorp Vault Transit, HuaweiCloud KMS. Any single wrapped copy decrypts the file: strength is the weakest master key.
- KEKs live where the backend puts them: cloud KMS/HSM, Vault, or local age/PGP private keys (the age identity is a plain file or `SOPS_AGE_KEY` / `SOPS_AGE_KEY_CMD`; protect it like a root credential).
- SOPS keeps no server-side state. Encrypted files usually live in Git, so every historical wrapping stays readable to anyone with the repo.
- Decrypted output (`sops -d`, `sops exec-env`, `exec-file`) is plaintext on disk or in the environment; that is the main at-rest leak.

## Transport encryption

- SOPS talks TLS only to key services: AWS KMS, GCP KMS (gRPC or REST, `SOPS_GCP_KMS_CLIENT_TYPE`, 3.12.0+; custom endpoint via `SOPS_GCP_KMS_ENDPOINT`, 3.13.0+), Azure Key Vault, Vault Transit, HuaweiCloud KMS. The plaintext data key crosses these links on decrypt.
- TLS stack: Go `crypto/tls` via each cloud SDK (SOPS main builds with Go 1.25); no SOPS-level TLS settings.
- Vault: 3.13.0 adds `SOPS_HC_VAULT_ALLOWLIST` to restrict which Vault/OpenBao URLs SOPS will contact; the default `all` does not restrict. Always set it in CI so a malicious file cannot point SOPS at an attacker's Vault.

## Post-quantum status

- SOPS 3.12.0+ accepts hybrid PQ age recipients/identities (`age1pq1...`, ML-KEM-768 + X25519). Values (AES-256-GCM) are already quantum-safe; classical age, SSH, PGP and `azure_kv` wrappings are harvest-now-decrypt-later exposures. AWS/GCP KMS symmetric wrapping is safe at rest; their TLS legs depend on the endpoint (Go 1.24+ offers `X25519MLKEM768`).
- Full per-backend table, key generation, migration and CI checks: `pqc-security.md`.

## Actions

1. Move long-lived secrets to PQ age recipients and/or symmetric AWS/GCP KMS; remove classical age, SSH, PGP and `azure_kv` master keys from those files.
2. After changing recipients run `sops updatekeys` and `sops rotate -i`, then rotate the real credentials: Git history keeps old wrappings.
3. Set `SOPS_HC_VAULT_ALLOWLIST` (3.13.0+) wherever SOPS decrypts untrusted files.
4. Use `sops exec-env` / `exec-file` instead of writing decrypted files; keep age identities in a secret store, not in repos or images.
5. Pin SOPS 3.13.x built with a current Go toolchain so KMS calls offer hybrid TLS.

## Verification gaps

- SOPS has no option to require PQ-only recipients (none in CHANGELOG through 3.13.3); enforce in CI.
- No PGP post-quantum support in the CHANGELOG through 3.13.3.

## Sources

- https://github.com/getsops/sops/blob/main/CHANGELOG.md (fetched 2026-12-05)
- https://github.com/getsops/sops/blob/v3.12.0/age/keysource.go (fetched 2026-12-04)
- https://github.com/getsops/sops/blob/main/azkv/keysource.go (fetched 2026-12-04)
- https://github.com/getsops/sops/blob/main/go.mod (fetched 2026-12-04)
- https://docs.aws.amazon.com/kms/latest/developerguide/pqtls.html (fetched 2026-12-04)

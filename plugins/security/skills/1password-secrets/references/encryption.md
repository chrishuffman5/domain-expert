# 1Password Secrets Automation Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Vault data is end-to-end encrypted client side**; 1Password's servers hold only ciphertext. Items: **AES-256-GCM**. Each vault key is wrapped per user/service account with that principal's public key: **RSA-OAEP, 2048-bit modulus**.
- Key hierarchy: account password (PBKDF2-HMAC-SHA256, 650,000 iterations) combined with the Secret Key via HKDF forms the Account Unlock Key, which decrypts the private key, which decrypts vault keys, which decrypt items. The security design describes no KMS/HSM or customer-managed-key option; the user-held keys are the password + Secret Key pair.
- **Connect Server** keeps "an encrypted copy of your data" on a volume shared by the `connect-api` and `connect-sync` containers (default `/home/opuser/.op/data`). Its credential file `1password-credentials.json` (env `OP_SESSION`) unlocks that cache: treat it as a secret (Kubernetes Secret, never in images or Git).
- Service-account tokens (`OP_SERVICE_ACCOUNT_TOKEN`) and Connect access tokens are bearer secrets wherever you store them (CI variables, Kubernetes Secrets, Terraform state). Their at-rest protection is your platform's, not 1Password's.

## Transport encryption

- Clients to 1Password.com: TLS, plus an **SRP session key** that "protects your information even if someone manages to decrypt TLS" (different per session). Vault payloads are also already AES-256-GCM ciphertext.
- First-party clients negotiate hybrid `X25519MLKEM768` (see below).
- **Connect API listener defaults to HTTP on `OP_HTTP_PORT` 8080**, "configured for use within a trusted network". Enable TLS with `OP_HTTPS_PORT` (default 8443) plus `OP_TLS_CERT_FILE` (full chain) and `OP_TLS_KEY_FILE`, or `OP_TLS_USE_LETSENCRYPT` + `OP_TLS_DOMAIN` (needs public port 443). Connect returns **plaintext** secrets to its callers, so this hop is the weakest link.
- `connect-api` and `connect-sync` talk over a local bus (auto-discovery, or `OP_BUS_PORT`/`OP_BUS_PEERS` from 1.5.0); keep both containers in the same pod.
- TLS minimum version and cipher list for Connect's own listener: not stated (see gaps).

## Post-quantum status

- Every first-party client negotiates hybrid `X25519MLKEM768` with the 1Password API (blog 2026-09-21; web app since 2026-03-31); no customer action. `op`, SDK, and Connect coverage is not itemized.
- Vault-key wrapping (RSA-OAEP 2048) is quantum-vulnerable and stored server side; no published PQC plan for it, SRP, or the Secret Key design. Symmetric AES-256-GCM is fine.
- Full detail: `references/pqc-security.md`.

## Actions

1. Never expose Connect over plain HTTP beyond the pod/node: front it with a TLS 1.3 ingress or set `OP_HTTPS_PORT` + certificate; prefer a PQ-capable terminator.
2. Store `1password-credentials.json`, Connect tokens, and service-account tokens as platform secrets with encryption at rest (e.g. Kubernetes Secrets backed by KMS) and rotate them.
3. Scope service accounts to the minimum vaults, read-only, with expiry.
4. Keep `op`, Connect, operator, and SDKs current; PQ TLS arrives through client updates.
5. Track 1Password announcements for vault-key wrapping migration; rotate high-value stored credentials on a schedule meanwhile.

## Verification gaps

- Connect listener TLS versions/ciphers and the cipher of its local encrypted cache: not stated in the Connect server-configuration doc as of 2026-12-05.
- SRP session encryption algorithm: not stated on the SRP support page as of 2026-12-05.
- No data-residency/BYOK statement reviewed in this pass.

## Sources

- https://agilebits.github.io/security-design/secureItems.html (1Password Security Design; fetched 2026-12-05)
- https://support.1password.com/secure-remote-password/ (fetched 2026-12-05)
- https://www.1password.dev/connect/server-configuration (redirect from developer.1password.com/docs/connect/server-configuration; fetched 2026-12-05)
- https://1password.com/blog/post-quantum-tls-without-code-changes (fetched 2026-12-04)
- https://1password.com/blog/post-quantum-cryptography (fetched 2026-12-05)

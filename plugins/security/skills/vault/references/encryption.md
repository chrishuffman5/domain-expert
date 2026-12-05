# HashiCorp Vault Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Vendor: HashiCorp (an IBM company).

## Storage encryption

- **Always on, all editions.** Everything leaving the security barrier is encrypted with AES-256-GCM, 96-bit random nonce per object; the GCM tag is checked on read. The storage backend (Raft, Consul, S3, ...) is treated as untrusted and sees only ciphertext, though it can see that entries exist.
- **Key hierarchy:** data is encrypted with the keyring's encryption key; the root key decrypts the keyring; the unseal key decrypts the root key. Vault never stores the root key in plaintext.
- **Where the KEK lives (seal):** Shamir (default: 5 shares, threshold 3) or auto-unseal, where an HSM/KMS (AWS KMS, Azure Key Vault, GCP KMS, Transit, PKCS#11) decrypts the root key. With auto-unseal, recovery keys are issued and **cannot decrypt the root key**. Losing the seal key makes the cluster unrecoverable, even from backups.
- **Enterprise:** seal wrap (extra KMS/HSM wrapping of critical values; not with Shamir) and seal HA. FIPS 140-3 builds are Enterprise (see SKILL.md Enterprise Features).
- **Transit (encryption as a service):** default `aes256-gcm96`; also `chacha20-poly1305`, RSA and EC types. Keep long-lived data on symmetric keys.
- **Snapshots/backups:** Raft snapshots contain barrier-encrypted data and are useless without the seal key; protect the seal key separately from snapshots.
- **Audit logs:** sensitive values are HMAC-hashed by default (see SKILL.md Audit Devices); the log file itself is not encrypted by Vault.

## Transport encryption

- **Client/API/UI listener (:8200):** TLS on by default (`tls_disable = false`); `tls_min_version` default `tls12`, `tls_max_version` default `tls13`. TLS 1.3 suites are Go's fixed set (AES-128-GCM, AES-256-GCM, ChaCha20-Poly1305); `tls_cipher_suites` only affects TLS 1.2 and below.
- **Client certificates:** `tls_require_and_verify_client_cert` defaults to `false`; client verification is optional and not enforced unless you set it (with `tls_client_ca_file`).
- **Cluster (:8201), HA, replication, integrated storage:** mutually authenticated TLS between nodes; nodes are admitted via unseal challenge or one-time activation token.
- **TLS library:** Go `crypto/tls`. Upstream `go.mod` (main branch) declares `go 1.26.4`, so the Go 1.24+ ML-KEM default applies. Clients and plugins inherit their own stack; Go defaults hybrid on only when the client's own `go.mod` `go` line is >= 1.24.
- **Outbound:** auto-unseal KMS calls, database/cloud secret engines and auth backends use Go TLS clients; the seal docs do not state TLS settings for KMS calls.
- **Insecure defaults to fix:** TLS 1.2 still accepted; mTLS off; any `tls_disable = true` dev listener.

## Post-quantum status

- Listener negotiates hybrid `X25519MLKEM768` on TLS 1.3 with no configuration (falls back to X25519). Covers Vault-to-Vault, Agent-to-Vault and Go 1.24+ plugins.
- Transit: Enterprise ML-DSA, SLH-DSA and hybrid signing keys; no ML-KEM encryption keys. PKI: ML-DSA issuers from 2.2.0; no OCSP for ML-DSA issuers.
- Chrome intends to distrust CAs with ECDSA P-256 keys from 2027-03-15 (Google, 2026-12-03). Vault PKI CAs created with `key_type=ec` and default `key_bits` get P-256 [UNVERIFIED: default not re-checked 2026-12-05]; set `key_bits=384` (or RSA) for new CA keys. Whether the change covers privately installed roots is [UNVERIFIED].
- Full detail: `pqc-security.md`.

## Actions

1. Set `tls_min_version = "tls13"` on API and cluster listeners where clients allow; never set `GODEBUG=tlsmlkem=0`.
2. Use auto-unseal with an HSM/KMS key kept separate from Raft snapshots; store recovery keys offline.
3. Turn on `tls_require_and_verify_client_cert` for machine-only listeners.
4. Rebuild custom plugins and Go clients with `go 1.24`+ in `go.mod`; check with `go version -m`.
5. Create new PKI CA keys as EC P-384 or RSA, not P-256; keep ML-DSA as a parallel issuer.

## Verification gaps

- TLS settings for seal/KMS connections, and whether FIPS 140-3 builds negotiate `X25519MLKEM768`, are not stated in the pages read [UNVERIFIED].
- Security model page does not list TLS versions for the cluster port.

## Sources

- https://developer.hashicorp.com/vault/docs/internals/security (fetched 2026-12-05)
- https://developer.hashicorp.com/vault/docs/concepts/seal (fetched 2026-12-05)
- https://developer.hashicorp.com/vault/docs/configuration/listener/tcp (fetched 2026-12-05)
- https://github.com/hashicorp/vault/blob/main/go.mod (`go 1.26.4`; fetched 2026-12-05)
- https://developer.hashicorp.com/vault/api-docs/secret/transit (fetched 2026-12-04)
- https://developer.hashicorp.com/vault/api-docs/secret/pki (fetched 2026-12-04)
- https://go.dev/doc/godebug (tlsmlkem; fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome P-256 CA distrust; fetched 2026-12-05 by another batch)

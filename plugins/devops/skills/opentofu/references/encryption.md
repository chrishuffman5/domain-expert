# OpenTofu Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (docs for v1.13.x). Documentation baseline, not a runtime audit: verify against the running version.

Read this for: client-side state and plan encryption, key providers, key rotation with `fallback`, CLI/backend/key-provider TLS, Go-inherited hybrid key exchange.

## Storage encryption

- **Client-side state and plan encryption** is built in, configured in a `terraform { encryption { ... } }` block (or the `TF_ENCRYPTION` environment variable). Off unless configured; local and remote state is otherwise plaintext, as in Terraform.
- **Methods**: `aes_gcm` (keys of 16, 24 or 32 bytes; always use 32), `external` (`encrypt_command`/`decrypt_command`), and `unencrypted` (explicit migration path only).
- **Key providers** (`key_provider "<type>" "<name>"`): `pbkdf2` (passphrase-derived), `aws_kms` (`kms_key_id`, `region`, `key_spec`, `encryption_context`), `gcp_kms` (`kms_encryption_key`, `key_length`), `azure_vault` (`vault_uri`, `vault_key_name`, `key_length`, `symmetric`), `openbao` (`key_name`, `address`, `transit_engine_path`), `external` (`command`). An OVHcloud KMS provider exists outside core.
- **Targets**: `state`, `plan`, and `remote_state_data_sources` (`default` or per-source). Encrypt state **and** plan; plans carry the same secrets.
- **Rotation/migration**: a `fallback { method = ... }` block inside `state`/`plan` is tried on read when the primary fails; writes always use the primary. Set `enforced = true` to refuse writing unencrypted data.
- Backend at-rest encryption (S3 SSE-KMS, GCS CMEK, etc.) still applies underneath and is independent of this layer.

## Transport encryption

- CLI-to-backend, registry, provider-to-API and key-provider traffic is TLS via Go's `crypto/tls` in each binary (CLI and each provider plugin are separate Go programs).
- `openbao` key provider: default `address` is `https://127.0.0.1:8200`; the host must trust the server's TLS certificate.
- OpenTofu has no TLS version/group setting of its own; the endpoint's policy decides.

## Post-quantum status

- The encryption docs do not mention PQC (checked 2026-12-05). `aes_gcm` with 32-byte keys is not materially weakened by quantum computers; the exposure is how the data key is fetched (KMS/OpenBao over TLS) and state/plans in transit.
- Go binaries offer hybrid `X25519MLKEM768` only when built with Go 1.24+ **and** a `go.mod` `go` line >= 1.24, and only if the endpoint supports it.
- Summary and actions are in the PQC section of `SKILL.md`.

## Actions

1. Configure `encryption` with `aes_gcm` (32-byte keys) and a KMS or `openbao` key provider for production; keep `pbkdf2` for development with long passphrases from a secret manager.
2. Encrypt both `state` and `plan`, and set `enforced = true`.
3. Use `fallback` for key or method rollover so rotation is routine.
4. Check binaries with `go version -m <binary>`: `go1.24`+ and no `tlsmlkem=0` in `DefaultGODEBUG`.
5. Keep backend-side encryption on as a second layer.

## Verification gaps

- The page does not state which release introduced encryption (current docs cover v1.13.x).
- Go toolchain and `go.mod` `go` line of current OpenTofu and provider releases not fetched this pass [UNVERIFIED].

## Sources

- https://opentofu.org/docs/language/state/encryption (fetched 2026-12-05)
- https://opentofu.org/docs/main/language/state/encryption/ (located via search 2026-12-05, not fetched)

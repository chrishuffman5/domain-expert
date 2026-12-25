# Podman Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. RHEL packaging, FIPS mode and crypto policies: see the `rhel-podman` skill in the `os` plugin.

## Storage encryption

- **Container storage** (images, layers, volumes under `containers/storage`) is not encrypted by Podman; rely on host disk encryption (LUKS) for data at rest.
- **Secrets** (`podman secret create`): drivers `file` (default), `pass`, `shell`. `file`: "Secret resides in a read-protected file", i.e. permission-protected, not stated as encrypted. `pass`: "Secret resides in a GPG-encrypted file". `shell`: managed by custom scripts, so encryption is whatever the scripts do.
- **Registry credentials** from `podman login` are stored in an auth file on disk (not encrypted by Podman) unless a credential helper is configured.
- **Encrypted images**: OCI image layer encryption (`--encryption-key` on push, `--decryption-key` on pull) exists in recent Podman [UNVERIFIED in this pass: options and supported key types not re-fetched].

## Transport encryption

- Registry pulls/pushes use HTTPS via `containers/image` (Go `crypto/tls`); TLS verification is on by default, and `--tls-verify=false` or an `insecure = true` registry entry in `registries.conf` disables it.
- Remote API: `podman system service` serves the REST API on a local UNIX socket by default. A TCP listener is plaintext unless you pass `--tls-cert`/`--tls-key` (plus `--tls-client-ca` for mutual TLS); clients use `podman system connection add --tls-ca/--tls-cert/--tls-key`. Otherwise use `ssh://` connections (Go `x/crypto/ssh`).
- Image signatures (`policy.json` `signedBy`/`sigstoreSigned`) give integrity, not confidentiality.

## Post-quantum status

- No Podman PQC setting or statement. Podman built with Go 1.24+ (and a `go.mod` `go` line >= 1.24) offers hybrid `X25519MLKEM768` in TLS 1.3 to registries by default; the registry must also support it.
- SSH PQ key exchange depends on the vendored `x/crypto` version; image signatures remain classical. Details: `pqc-security.md`.

## Actions

1. Use the `pass` driver (GPG-encrypted) or an external secret manager via the `shell` driver for sensitive secrets; treat `file` secrets as plaintext protected only by permissions.
2. Encrypt the host volume holding container storage and the auth file, or use a credential helper.
3. Never disable TLS verification for registries; never expose `podman system service` on TCP without mutual TLS.
4. Check `podman version` for a Go 1.24+ build.

## Verification gaps

- File locations for the `file` and `pass` secret drivers are not stated on the `podman-secret-create` page (2026-12-05).
- OCI layer-encryption options and the auth-file format were not re-fetched.

## Sources

- https://docs.podman.io/en/latest/markdown/podman-secret-create.1.html (fetched 2026-12-05)
- https://docs.podman.io/en/stable/markdown/podman-create.1.html (located via search 2026-12-05, not fetched)
- https://github.com/podman-container-tools/podman/blob/v6.2.1/docs/source/markdown/podman-system-service.1.md (checked 2026-12-25)
- https://go.dev/doc/go1.24 (Go runtime vendor; not fetched in this batch)

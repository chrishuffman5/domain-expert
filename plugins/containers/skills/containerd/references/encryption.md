# containerd Encryption and Post-Quantum Status

> Baseline from vendor sources fetched 2026-12-05 (containerd docs and source on github.com/containerd). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Content store and snapshots** (`/var/lib/containerd`): the containerd docs read do not describe at-rest encryption. Image layers and container filesystems are plaintext on the node disk; use node disk encryption (LUKS, cloud volume encryption).
- **Registry credentials and client keys**: live in config files (CRI registry config, `certs.d`); protect them with file permissions.
- **Encrypted images (ocicrypt)**: layers are AES-encrypted and the layer keys are wrapped with RSA/EC (JWE), PKCS#7 or OpenPGP. There is no ML-KEM wrapping, so stored ciphertext images are a harvest-now-decrypt-later target.
- Kubernetes Secrets are not stored by containerd; see the `kubernetes` skill for etcd encryption.

## Transport encryption

- **Registry pulls/pushes**: Go `crypto/tls`. Per-host settings in `/etc/containerd/certs.d/<host>/hosts.toml`:
  - `ca` (one path or a list) for private CAs; `client` (cert/key pairs) for mTLS to the registry.
  - `skip_verify` (default `false`) disables chain and hostname verification. Never set it to `true` in production, and never use `http://` mirrors.
- **kubelet -> containerd (CRI)**: local Unix socket, no TLS.
- **TLS groups**: containerd exposes no group/curve option. A code search of github.com/containerd/containerd (2026-12-05) found no `CurvePreferences` setting, so the Go toolchain default applies.
- **Go versions** (`go` line of `go.mod` on branch heads, 2026-12-05): `release/1.7` 1.25.0, `release/2.1` 1.24.2, `release/2.2` 1.25.0, `main` 1.27.0. All are >= 1.24, so current builds offer hybrid `X25519MLKEM768` by default. Older patch releases may differ; check `containerd --version`.

## Post-quantum status

- No containerd-project PQC statement was found. Registry TLS inherits Go's hybrid ML-KEM default from Go 1.24+ builds; the registry's TLS front end must also support it.
- ocicrypt and image signatures remain classical. Read `pqc-security.md` for the exposure inventory and verification.

## Actions

1. Run current containerd releases on every node and confirm the Go version of the build.
2. Test each registry with `openssl s_client -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+). Front non-PQC registries with a PQC-capable pull-through proxy.
3. Remove any `skip_verify = true` or `http://` mirror from `hosts.toml`; use `ca`/`client` for private registries.
4. Encrypt node disks; do not rely on ocicrypt for long-lived secrecy.

## Verification gaps

- At-rest encryption of the content store: not stated in containerd docs as of 2026-12-05.
- Go version of each published containerd binary release: only branch `go.mod` lines were checked.

## Sources

- https://github.com/containerd/containerd/blob/main/docs/hosts.md (fetched 2026-12-05)
- https://github.com/containerd/containerd/blob/release/1.7/go.mod , .../release/2.1/go.mod , .../release/2.2/go.mod , .../main/go.mod (fetched 2026-12-05)
- https://go.dev/doc/go1.24 (Go 1.24 `X25519MLKEM768` default; repo-wide verified fact, not re-fetched)

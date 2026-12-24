# Podman Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running Podman and RHEL versions.

Read this for: protecting local image/container storage, encrypted image layers, registry TLS (`tls-verify`, `insecure`, `certs.d`), image signing, and PQC for registry pulls.

## Storage encryption

- Podman adds no at-rest encryption of its own for local storage (`/var/lib/containers/storage` rootful, `~/.local/share/containers/storage` rootless); protect it with host disk encryption (LUKS2, see the `rhel` skill). Secrets created with `podman secret` sit in local storage under the same host protection.
- **Encrypted image layers (OCI, ocicrypt):** `podman push --encryption-key=<protocol:keyfile>` encrypts layers with JWE (RFC 7516), PGP (RFC 4880) or PKCS7 (RFC 2315) recipients; `--encrypt-layer` selects layers (all layers if omitted). Only holders of the matching private key can pull and run the image.
- Encrypted layers protect images at rest in the registry and in transit; once pulled and decrypted, layers are stored unencrypted locally.

## Transport encryption

- Registry access requires TLS by default. `--tls-verify` defaults to `true` ("Require HTTPS and verify certificates"); per-registry trust anchors and client certs go in `/etc/containers/certs.d/<registry>/` (`--cert-dir` default; not available on the remote client, including Podman Machine on Mac/Windows).
- **Insecure default to avoid:** `insecure = true` in `registries.conf` (registry or mirror entry) allows plain HTTP and TLS with untrusted certificates. Never set it for production registries or mirrors.
- TLS stack: Podman and containers/image are Go programs; on RHEL the Go runtime follows RHEL's crypto policy. Never expose the Podman API service (`podman system service`) on an unauthenticated TCP listener; keep it on a Unix socket and reach it remotely over SSH.
- Image signing: `--sign-by` (simple signing, GPG key) and `--sign-by-sigstore`; enforcement is in `/etc/containers/policy.json`.

## Post-quantum status

- Podman has no PQC settings of its own. Registry TLS inherits RHEL's Go runtime, which negotiates hybrid ML-KEM out of the box on RHEL 10.1+ (see the `rhel` skill).
- RHEL 10.2: Red Hat lists container image signing as PQ-Capable after the container-tools signing back end moved from OpenPGP to Sequoia-PGP.
- Encrypted-layer recipients (JWE/PGP/PKCS7) are classical public-key wraps; no PQC recipient type is documented.
- FIPS hosts: only NIST-curve hybrids (`SecP256r1MLKEM768`, `SecP384r1MLKEM1024`) are usable.

## Actions

1. Keep `tls-verify=true` and remove every `insecure = true` entry; put private CA roots in `certs.d` instead.
2. Encrypt the host volume holding container storage (LUKS2); use `--encryption-key` only for images that must stay confidential in shared registries.
3. Enforce signatures in `policy.json` for production registries; plan PQ-capable signing on RHEL 10.2+.
4. Decide registry-pull PQC at the host (RHEL minor and crypto policy), not in Podman config.

## Verification gaps

- Podman docs fetched do not state an at-rest encryption option for local storage or `podman secret` (the statement above is from absence, verify with the secrets driver in use).
- Whether ocicrypt supports any PQC recipient: not stated as of 2026-12-05.
- Exact Go version per RHEL minor for Podman builds: see `rhel` skill `pqc-security.md`.

## Sources

- https://docs.podman.io/en/latest/markdown/podman-push.1.html (fetched 2026-12-05)
- https://github.com/containers/image/blob/main/docs/containers-registries.conf.5.md (fetched 2026-12-05)
- https://access.redhat.com/security/pqc/rhel (fetched 2026-12-05)

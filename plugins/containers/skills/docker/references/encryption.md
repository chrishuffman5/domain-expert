# Docker Encryption and Post-Quantum Status

> Baseline from Docker documentation fetched 2026-12-05 (docs.docker.com source in github.com/docker/docs). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Image layers, containers, volumes** (`/var/lib/docker`, or the containerd image store): no at-rest encryption is described in the docs read. Use host disk encryption.
- **Swarm Raft log**: encrypted on disk by default. It holds service configs and Swarm secrets.
- **Swarm autolock** (`docker swarm init --autolock` / `docker swarm update --autolock=true`): keeps the Raft encryption key and the TLS key that encrypts node-to-node traffic locked until an operator supplies the unlock key after a restart.
- **Swarm secrets**: encrypted in transit and at rest; delivered only to nodes running tasks granted the secret and mounted in an in-memory filesystem in the container.

## Transport encryption

- **Daemon API**: Unix socket by default. Remote access via `ssh://` (OpenSSH) or TLS on port 2376 with `--tlsverify`, `--tlscacert`, `--tlscert`, `--tlskey` (mTLS). Never expose plain `tcp://2375`.
- **Registry pulls/pushes**: Go `crypto/tls`; private CAs and client certs in `/etc/docker/certs.d/<host>/`.
- **Swarm control plane**: mutual TLS between all nodes with a minimum of TLS 1.2; node certificates use ECDSA (`ecdsa-with-SHA256`) and rotate automatically (`--cert-expiry`, minimum 1 hour). Rotate the CA with `docker swarm ca --rotate`.
- **Overlay networks**: `--opt encrypted` enables IPsec at the VXLAN level (performance cost; not supported for Windows containers).
- **Go runtime per release** (Engine release notes): 28.2.0 moved to Go 1.24.3, 28.x stayed on 1.24.x, 29.0.0 uses 1.25.4, later 29.x releases use 1.26 and 1.27. Go 1.24+ offers hybrid `X25519MLKEM768` by default when the module's `go` line is >= 1.24 (moby `go.mod`: 1.24.0 at 29.0.0, 1.26.8 at 29.10.2). The Docker CLI is built in GOPATH mode, which used Go 1.20 compatibility defaults until 29.10.2 set `default=go1.26`.

## Post-quantum status

- Docker Inc. publishes no PQC setting or statement for Docker CE/Desktop. Engine 29.x daemons and CLI 29.10.2+ offer hybrid ML-KEM by default; the far end (registry, proxy) must support it too.
- Mirantis Container Runtime 29.6.1+ adds `CC_PQC_TLS_MODE` (`migrate`/`strict`/`off`) with FIPS-mode hybrids.
- Image signatures (cosign, Notation) are classical. Docker Content Trust is retired (`notary.docker.io` shut down 2026-12-08). Read `pqc-security.md` for the inventory and verification.

## Actions

1. Upgrade to Engine and CLI 29.10.2+; test registries with `openssl s_client -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+).
2. Use `ssh://` contexts or mTLS on 2376 for remote daemons; never 2375.
3. Enable Swarm autolock and keep the unlock key in a secrets manager; rotate the Swarm CA.
4. Encrypt host disks holding `/var/lib/docker` and volumes.

## Verification gaps

- IPsec cipher and key size for encrypted overlays, and whether 28.x builds (moby built from `vendor.mod` then) offer hybrid groups: not stated in Docker docs as of 2026-12 [UNVERIFIED].

## Sources

- https://docs.docker.com/engine/security/protect-access/ (fetched 2026-12-05 via github.com/docker/docs source)
- https://docs.docker.com/engine/swarm/how-swarm-mode-works/pki/ (fetched 2026-12-05 via github.com/docker/docs source)
- https://docs.docker.com/engine/swarm/swarm_manager_locking/ (fetched 2026-12-05 via github.com/docker/docs source)
- https://docs.docker.com/engine/swarm/secrets/ (fetched 2026-12-05 via github.com/docker/docs source)
- https://docs.docker.com/engine/network/drivers/overlay/ (fetched 2026-12-05 via github.com/docker/docs source)
- https://docs.docker.com/engine/release-notes/28/ and https://docs.docker.com/engine/release-notes/29/ (fetched 2026-12-05 via github.com/docker/docs source)
- https://github.com/docker/cli/pull/7581 (CLI Go compatibility defaults; checked 2026-12-25)
- https://docs.mirantis.com/mcr/29/security/post-quantum-cryptography.html (Mirantis MCR; fetched 2026-12-04)

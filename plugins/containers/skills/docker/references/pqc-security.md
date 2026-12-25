# Docker: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Docker Engine (dockerd), the Docker CLI, BuildKit, containerd, and Compose are Go programs. Their TLS (daemon API, registry push/pull, Swarm) uses Go `crypto/tls`, so PQC key exchange is decided by the **Go toolchain of the build**. Go 1.24+ offers hybrid `X25519MLKEM768` by default in TLS 1.3, provided the binary also uses Go 1.24+ compatibility defaults. The Docker CLI did not until 29.10.2. Image signatures (cosign, Notation) are a separate, classical-signature problem.

## Quantum exposure inventory

| Channel | Crypto | Risk | Priority |
|---|---|---|---|
| CLI -> remote daemon (`tcp://...:2376`, `--tlsverify`) or `ssh://` contexts | Go TLS mTLS, or OpenSSH for `ssh://` | Harvest-now-decrypt-later (HNDL) of commands, env vars, secrets passed at run time | Urgent: key exchange |
| Daemon/BuildKit -> registries (pull/push, `/etc/docker/certs.d`) | Go TLS | HNDL of private image layers (often contain code and baked-in secrets) | Urgent |
| Swarm control plane (manager Raft, node <-> manager gRPC mTLS) and overlay `--opt encrypted` (IPsec ESP) | Go TLS mTLS; overlay uses IPsec with keys distributed over the control plane | HNDL of Swarm secrets and configs, and overlay data | Urgent |
| Swarm root CA and node certificates (auto-rotated) | ECDSA signatures | Forgery later | Medium |
| cosign / Notation signatures, BuildKit provenance and SBOM attestations | ECDSA/RSA/Ed25519 signatures | Forgery later; signatures and transparency logs live for years | Medium |
| Docker Hub / Docker Desktop sign-in, `docker login` credentials | TLS to Docker's SaaS endpoints | HNDL of tokens | Decided by Docker's edge |

## Vendor PQC status

- **Docker Engine / Docker CE**: no Docker Inc. PQC statement was found as of 2026-12-04. PQC behavior follows how `dockerd`, `docker`, and BuildKit are built. Engine 29.x daemons declare a Go `go` line >= 1.24, so they offer `X25519MLKEM768` by default. The CLI, built in GOPATH mode, used Go 1.20 defaults until 29.10.2, which enables `X25519MLKEM768`, `SecP256r1MLKEM768`, and `SecP384r1MLKEM1024`. The `Go version` printed by `docker version` alone does not prove hybrid support.
- **Mirantis Container Runtime (MCR, the commercial Docker Engine)** documents PQC for **MCR 29.6.1+**:
  - Coverage: Swarm control plane, Engine API over TLS, and outbound connections including registries.
  - FIPS-mode hybrid groups: `SecP256r1MLKEM768` and `SecP384r1MLKEM1024`. The classical half is FIPS-validated, and the ML-KEM component sits outside the CMVP-validated boundary.
  - Daemon environment variable `CC_PQC_TLS_MODE`, read once at startup:
    - `migrate` (default): prefer hybrid, fall back to classical.
    - `strict`: hybrid only, and registries without PQC fail.
    - `off`: toolchain defaults, non-FIPS builds only. Never set `off` on a FIPS daemon, because every handshake fails.
  - Non-FIPS builds: `GODEBUG=tlsmlkem=0` disables ML-KEM, and `GODEBUG=tlssecpmlkem=0` drops the SecP hybrids but keeps `X25519MLKEM768`. GODEBUG curve controls have no effect in FIPS mode.
  - Overhead is per handshake only; bulk throughput is unchanged.
- **Signatures**: Docker Content Trust is retired (removed from the CLI in 29.0; `notary.docker.io` shut down 2026-12-08). Production ML-DSA support in cosign/Sigstore is [UNVERIFIED as of 2026-12-05].
- **Swarm overlay encryption** (`--opt encrypted`) uses IPsec at the VXLAN level, keyed via the Swarm control plane (mTLS, minimum TLS 1.2, ECDSA node certs). The cipher and key size are not stated in Docker docs [UNVERIFIED]. Its quantum exposure is the control-plane TLS that distributes keys.

## Configuration

- **Docker CE**: no PQC setting. Run Engine and CLI 29.10.2+. Whether 28.x daemons (built from `vendor.mod`) offer hybrid groups is [UNVERIFIED]. Keep the daemon API on TLS 1.3-capable clients.
- **Daemon TLS** (`daemon.json`): `"tlsverify": true, "tlscacert": ..., "tlscert": ..., "tlskey": ...`. There is no curve option, so the Go default applies. Prefer `ssh://` contexts with OpenSSH 10+ (default `mlkem768x25519-sha256`) over exposing 2376 [the OpenSSH default is per the OpenSSH 10.0 release notes; not re-fetched here].
- **MCR**: set `CC_PQC_TLS_MODE=migrate` (default) or `strict` in the daemon's systemd environment:
  ```ini
  # /etc/systemd/system/docker.service.d/pqc.conf
  [Service]
  Environment=CC_PQC_TLS_MODE=strict
  ```
  Use `strict` only after confirming every registry and Engine API client supports hybrid groups.
- **Registries**: PQC also requires the registry endpoint to support ML-KEM. For Amazon ECR, see the `eks` skill. Self-hosted registries (Harbor, distribution) inherit their own Go or proxy TLS stack. A reverse proxy in front (NGINX/HAProxy with OpenSSL 3.5+) decides for that hop.

## Verification

```bash
docker version --format 'client go={{.Client.GoVersion}} server go={{.Server.GoVersion}}'

# Daemon API endpoint (OpenSSL 3.5+)
openssl s_client -connect dockerhost:2376 -tls1_3 -groups X25519MLKEM768 \
  -cert cert.pem -key key.pem -CAfile ca.pem </dev/null 2>&1 | grep -i group

# Registry endpoint
openssl s_client -connect registry.example.com:443 -servername registry.example.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group

# What the daemon actually offers: capture a pull
sudo tcpdump -i any -w pull.pcap host registry.example.com & docker pull registry.example.com/app:1; kill %1
# In Wireshark: tls.handshake.extensions_supported_group == 0x11ec  (X25519MLKEM768)
```

## Interim hardening

- Never expose the daemon on plain `tcp://2375`. Use `ssh://` contexts or the Unix socket. If TCP is required, use mTLS with short-lived certs.
- Never bake secrets into images. Use BuildKit `--secret` and runtime secrets, so captured layer pulls reveal less.
- Pull private images through PQC-capable registry front ends, or keep pulls on private networks (VPC endpoints).
- Rotate Swarm CA and node certs: `docker swarm ca --rotate`, and shorten `--cert-expiry`.
- Sign images with cosign or Notation using KMS-backed keys, so the key algorithm can be swapped (for example to ML-DSA) when tooling supports it. Migrate any remaining Docker Content Trust workflows.

## Gaps and roadmap

- No Docker Inc. PQC documentation or roadmap was found for Docker CE/Desktop [UNVERIFIED absence].
- cosign/Sigstore ML-DSA is roadmap or experimental [UNVERIFIED].
- MCR hybrid ML-KEM is outside the FIPS-validated boundary.

## Sources

- Mirantis MCR 29 documentation, "Post-Quantum Cryptography": https://docs.mirantis.com/mcr/29/security/post-quantum-cryptography.html (fetched 2026-12-04)
- Docker Engine 28 and 29 release notes (Go runtime per release): https://docs.docker.com/engine/release-notes/28/ , https://docs.docker.com/engine/release-notes/29/ (fetched 2026-12-05 via github.com/docker/docs source)
- Docker CLI PQ default: https://github.com/docker/cli/pull/7581 (checked 2026-12-25)
- Docker retired products (DCT): https://docs.docker.com/retired/ (checked 2026-12-25)
- Docker swarm PKI: https://docs.docker.com/engine/swarm/how-swarm-mode-works/pki/ (fetched 2026-12-05 via github.com/docker/docs source)
- Go 1.24 release notes (`X25519MLKEM768` default): https://go.dev/doc/go1.24 (repo-wide verified fact; not re-fetched)

# containerd: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

containerd is a Go daemon. Its only network-facing crypto by default is the **registry client** (pull/push through the CRI image service, `ctr`, and nerdctl), which uses Go `crypto/tls`. The kubelet talks to containerd over a local Unix socket with no TLS. PQ key exchange to registries is therefore decided by the **Go toolchain of the containerd build** and by the registry's TLS front end.

## Quantum exposure inventory

| Channel | Crypto | Risk | Priority |
|---|---|---|---|
| Registry pull/push (CRI image service, `ctr`, nerdctl), mirrors in `/etc/containerd/certs.d/<host>/hosts.toml` | Go TLS; optional client certs | Harvest-now-decrypt-later (HNDL) of private image layers | Urgent: key exchange |
| Registry auth tokens (bearer tokens fetched over TLS) | TLS | HNDL of short-lived tokens | Medium |
| kubelet -> containerd CRI gRPC | Unix socket, no TLS | Local only | n/a |
| Encrypted images (`ocicrypt`, JWE/PKCS#7/PGP key wrapping of layer keys) | RSA/EC key wrapping of AES layer keys | HNDL: anyone storing the image can decrypt once RSA/EC breaks | Urgent if you use encrypted images |
| Image signature verification (transfer service / CRI verifier plugins, or admission-time cosign/Notation) | Classical signatures | Forgery later | Medium |

## Vendor PQC status

- No containerd-project PQC statement or roadmap was found in vendor documentation as of 2026-12-05.
- **Inherited TLS**: containerd built with Go 1.24+ (and a `go.mod` `go` line >= 1.24) offers `X25519MLKEM768` by default when the TLS config leaves `CurvePreferences` unset (Go 1.24 behavior). A code search of github.com/containerd/containerd on 2026-12-05 found no `CurvePreferences` setting. Branch `go.mod` lines on 2026-12-05: `release/1.7` 1.25.0, `release/2.1` 1.24.2, `release/2.2` 1.25.0, `main` 1.27.0. Older patch releases may differ; check the build with `containerd --version` / `ctr version`.
- **Version skew**: Go 1.23 and Go 1.24+ peers share no PQ group, so an older build silently uses classical X25519 (see the `kubernetes` skill).
- **ocicrypt**: layer encryption wraps keys with RSA/EC (JWE), PKCS#7, or OpenPGP. There is no ML-KEM key-wrapping protocol [UNVERIFIED roadmap]. This is the most quantum-exposed feature, because ciphertext images are stored long-term by design.
- **Registries**: PQ support depends on each registry's TLS front end (for Amazon ECR, see the `eks` skill).

## Configuration

- No containerd option selects TLS groups. Run a Go 1.24+ build and keep `hosts.toml` mirrors on HTTPS:
  ```toml
  # /etc/containerd/certs.d/registry.example.com/hosts.toml
  server = "https://registry.example.com"
  [host."https://mirror.internal:5000"]
    capabilities = ["pull", "resolve"]
    ca = "/etc/containerd/certs.d/registry.example.com/ca.crt"
  ```
  Never use `skip_verify = true` or `http://` mirrors in production.
- If you need PQC to a registry that lacks it, put a pull-through cache behind a PQC-capable reverse proxy (OpenSSL 3.5+ NGINX/HAProxy, or a cloud load balancer with a hybrid policy).
- Encrypted images: do not depend on ocicrypt confidentiality for data that must stay secret beyond the classical-crypto horizon. Restrict registry access instead.

## Verification

```bash
containerd --version; ctr version          # build info including Go version (format varies by release)
openssl s_client -connect registry.example.com:443 -servername registry.example.com \
  -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group      # registry side, OpenSSL 3.5+
# What containerd offers: capture a pull
sudo tcpdump -i any -w pull.pcap host registry.example.com   # during: crictl pull registry.example.com/app:1
#   Wireshark: tls.handshake.extensions_supported_group == 0x11ec (X25519MLKEM768)
```

## Interim hardening

- Keep containerd and the kubelet on matching current releases, so the whole node uses a Go 1.24+ TLS stack.
- Pull over private links (VPC endpoints, private registries). Use short-lived registry credentials (kubelet credential providers).
- Do not bake secrets into images.
- Enforce signature verification at admission with KMS-backed keys (cosign/Notation via policy controllers), so the algorithm can be swapped later.

## Gaps and roadmap

- No vendor PQC documentation for containerd [UNVERIFIED absence].
- No PQ key wrapping in ocicrypt, and no PQ signature verification [UNVERIFIED roadmap].

## Sources

- containerd `go.mod` (branches `main`, `release/1.7`, `release/2.1`, `release/2.2`): https://github.com/containerd/containerd/blob/main/go.mod (fetched 2026-12-05)
- containerd registry host configuration: https://github.com/containerd/containerd/blob/main/docs/hosts.md (fetched 2026-12-05)
- Go 1.24 release notes (`X25519MLKEM768` default): https://go.dev/doc/go1.24 (repo-wide verified fact; not re-fetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not re-fetched in this pass)

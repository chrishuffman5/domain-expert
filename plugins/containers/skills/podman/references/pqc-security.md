# Podman: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Podman, Buildah, and Skopeo are Go programs that share the `containers/image` library for registry access and signature verification. Registry TLS uses Go `crypto/tls`, so hybrid PQ key exchange is decided by the **Go toolchain of the build**: Go 1.24+ offers `X25519MLKEM768` by default in TLS 1.3. On RHEL/Fedora in FIPS mode, Red Hat's Go toolchain routes crypto through system OpenSSL, so system crypto policy then applies [UNVERIFIED for PQC group behavior]. RHEL packaging and crypto policies belong to the `rhel-podman` skill in the `os` plugin.

## Quantum exposure inventory

| Channel | Crypto | Risk | Priority |
|---|---|---|---|
| Pull/push to registries (`registries.conf`, `/etc/containers/certs.d`) | Go TLS | Harvest-now-decrypt-later (HNDL) of private image layers | Urgent: key exchange |
| `podman --remote` / `podman system connection` (SSH to the service socket) and `podman machine` | SSH (Go SSH client) | HNDL of remote sessions | Urgent |
| Podman REST API over TCP (`podman system service tcp://`) | Plaintext unless `--tls-cert`/`--tls-key` (add `--tls-client-ca` for mTLS) | Plaintext is worse than HNDL | Urgent: do not expose without mTLS |
| Signature verification (`policy.json`: `signedBy` GPG, `sigstoreSigned` cosign keys/Fulcio) | RSA/ECDSA/Ed25519 signatures | Forgery later; long-lived signing keys | Medium |
| Image signing (`podman push --sign-by`, `--sign-by-sigstore`) | Same | Same | Medium |

## Vendor PQC status

- No Podman/containers-project PQC statement or roadmap was found in vendor documentation as of 2026-12-04.
- **Inherited TLS**: Podman built with Go 1.24+ offers `X25519MLKEM768` by default, because Go enables it when `CurvePreferences` is unset (Go 1.24 default; requires a Go 1.24+ toolchain and `go.mod` `go` line >= 1.24). That `containers/image` does not set `CurvePreferences` is [UNVERIFIED].
- **SSH**: remote connections use Go's `golang.org/x/crypto/ssh`. PQ KEX support there depends on the x/crypto version vendored into the release [UNVERIFIED].
- **Signatures**: GPG simple signing and sigstore signatures are classical. Sigstore has published PQC plans [UNVERIFIED production ML-DSA support].
- **Registries**: AWS states ECR endpoints support hybrid PQ key exchange. Quay and other registries depend on their own front end.

## Configuration

- No Podman option selects TLS groups. Use a Go 1.24+ build (`podman version` shows `Go Version`) and TLS 1.3-capable registries.
- Keep the API socket local (Unix socket). For remote use, use `podman system connection add ... ssh://` with an `sshd` that supports `mlkem768x25519-sha256` (OpenSSH 10.0 default) [OpenSSH default per the OpenSSH 10.0 release notes; not re-fetched here].
- Signature policy: prefer `sigstoreSigned` with KMS-held keys, so you can swap algorithms later:
  ```json
  {"default":[{"type":"reject"}],
   "transports":{"docker":{"registry.example.com":[{"type":"sigstoreSigned","keyPath":"/etc/containers/cosign.pub","signedIdentity":{"type":"matchRepository"}}]}}}
  ```
  `sigstoreSigned` takes a cosign public key. GPG keys belong in `signedBy` entries.

## Verification

```bash
podman version | grep -i 'go version'
openssl s_client -connect registry.example.com:443 -servername registry.example.com \
  -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group      # OpenSSL 3.5+
# What Podman itself offers: capture a pull and filter on the hybrid codepoint
sudo tcpdump -i any -w pull.pcap host registry.example.com   # run during: podman pull registry.example.com/app:1
#   Wireshark: tls.handshake.extensions_supported_group == 0x11ec
ssh -Q kex | grep -i mlkem                                   # on the SSH server side for remote connections
```

## Interim hardening

- Never expose `podman system service` on TCP without mutual TLS. Prefer SSH connections.
- Use rootless Podman and short-lived registry credentials (`podman login` with token auth). Do not bake secrets into images.
- Keep registry pulls on private networks or behind PQC-capable proxies.
- Inventory signing keys in `policy.json`. Move them to KMS/HSM-backed cosign keys with documented rotation.

## Gaps and roadmap

- No vendor PQC documentation for Podman, Buildah, Skopeo, or containers/image [UNVERIFIED absence].
- No PQ signature support in `policy.json` verification [UNVERIFIED roadmap].
- FIPS-mode PQC behavior depends on RHEL OpenSSL and crypto policies. See the `rhel-podman` skill.

## Sources

- Go 1.24 release notes (crypto/tls `X25519MLKEM768` default): https://go.dev/doc/go1.24 (Go runtime vendor; not fetched in this batch)
- AWS, "AWS post-quantum readiness: confidentiality" (ECR endpoints): https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/ (fetched 2026-12-04)
- Sigstore blog, "Sigstore & Post-Quantum Cryptography (2025)": https://blog.sigstore.dev/post-quantum-2025/ (listed; not fetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not re-fetched in this pass)

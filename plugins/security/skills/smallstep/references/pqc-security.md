# smallstep (step-ca / step CLI) Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Standards background is in the `pki` skill's PQC reference.

## 1. Quantum exposure inventory

| step-ca function | Crypto | Quantum risk |
|---|---|---|
| Root and intermediate CA keys (file, KMS, HSM via PKCS#11, YubiKey) | ECDSA/RSA/Ed25519 signatures | Forgery-later; root is the long-lived asset |
| X.509 leaf certs (mTLS, workloads, ACME) | Signatures | Forgery-later; short-lived (default 24h) limits exposure |
| SSH host and user CA keys | SSH certificate signatures | Forgery-later; SSH CA keys are often long-lived and trusted fleet-wide |
| step-ca HTTPS API, ACME endpoint, `step` CLI to CA | TLS 1.3 key exchange (Go crypto/tls) | **Harvest-now-decrypt-later** on enrollment traffic and one-time tokens |
| SSH sessions using step-issued certs | OpenSSH KEX | HNDL; decided by OpenSSH, not step-ca |
| Provisioner JWK keys, OIDC tokens | JWT signatures | Forgery-later; short-lived |

## 2. Vendor PQC status

- **Hybrid TLS key exchange**: Smallstep states its open-source and commercial products support **X25519MLKEM768** (X25519 + ML-KEM-768), in **step-ca above v0.28.3 and step-cli above v0.28.6**. At the time of the post (updated 2025-04-01) it was **off by default** and enabled with `GODEBUG=tlsmlkem=1`, because the project's `go.mod` had not moved to Go 1.24 (planned with Go 1.25, August 2025). The post also used the older name X25519Kyber768; confirm the name your build logs.
- Later releases (v0.29.0 2025-12-03, v0.30.x 2026-03) reference Go 1.25 tooling; with a `go.mod` at Go 1.24+ the Go standard library enables X25519MLKEM768 by default [UNVERIFIED: whether current step-ca releases negotiate it without `GODEBUG` is not stated in release notes].
- **ML-DSA / PQC certificates**: **not supported**. Smallstep cites signature size and performance and the absence of PQ signature deployment in browsers/clients.
- **Roadmap** (stated, not dated): hybrid X.509 certificates and a hybrid CA holding classical and PQ key pairs; update infrastructure to use PQ keys; eventually PQ-only certificates. Smallstep says it will revisit after NIST's additional signature process yields smaller signatures.
- **SSH CA**: no PQC signature algorithm exists for OpenSSH certificates; KEX for SSH sessions is OpenSSH's (OpenSSH 10.0 defaults to `mlkem768x25519-sha256`) [UNVERIFIED in this pass; see the OS/OpenSSH skill].
- **FIPS**: no PQC-specific FIPS statement found.

## 3. Configuration

Enable hybrid key exchange on releases that still require the opt-in:

```bash
# systemd drop-in for step-ca
sudo systemctl edit step-ca
#   [Service]
#   Environment=GODEBUG=tlsmlkem=1
sudo systemctl restart step-ca

# step CLI client side
export GODEBUG=tlsmlkem=1
step ca health
```

- Kubernetes (Helm `step-certificates`): add `GODEBUG=tlsmlkem=1` to the container env if your image predates default-on behavior [UNVERIFIED: chart value name; set it via the pod spec/env override your chart version exposes].
- Never set `tlsmlkem=0` to "fix" a broken middlebox without recording it; that silently removes HNDL protection. Fix the middlebox (large ClientHello) instead.
- Clients that lack ML-KEM fall back to classical key exchange silently, so PQ protection requires both ends.

## 4. Verification

```bash
openssl s_client -connect ca.example.com:443 -groups X25519MLKEM768 -brief </dev/null 2>&1 | grep -i group
# Success shows the negotiated group X25519MLKEM768; a handshake failure means the server does not offer it.
step certificate inspect https://ca.example.com --insecure | grep -i "signature algorithm"
```

Packet capture: the ClientHello key_share contains group 0x11EC (X25519MLKEM768) when enabled.

## 5. Interim hardening

- Keep the default short leaf lifetimes (24h) and passive revocation; quantum forgery risk on leaves is negligible.
- Protect the root offline and keep intermediate keys in KMS/HSM; plan a root ceremony for a future PQ or hybrid root.
- Use ECDSA P-384 for any new root if your policy requires a classical bridge (`step certificate create <name> root_ca.crt root_ca_key --profile root-ca --kty EC --crv P-384`; flags confirmed in the Smallstep CLI reference 2026-12-05; the CLI defaults to P-256), and do not give it a 20+ year validity. Never keep P-256 CA keys for a CA that browsers trust: Chrome intends to stop trusting ECDSA P-256 CA keys from 2027-03-15 (Google, 2026-12-03); whether privately installed roots are in scope is [UNVERIFIED].
- Front step-ca with a PQC-capable proxy only if you cannot run a version that negotiates ML-KEM.
- Prefer OpenSSH 10+ on hosts trusting the step SSH CA so session KEX is hybrid ML-KEM.

## 6. Gaps and roadmap

- No ML-DSA, SLH-DSA, composite, or hybrid certificates; no PQ SSH certificates.
- Hybrid CA design announced as intent only, no dates.

## Sources

- https://smallstep.com/blog/post-quantum-cryptography-at-smallstep/ (fetched 2026-12-04)
- https://github.com/smallstep/certificates/releases (fetched 2026-12-04)
- https://smallstep.com/docs/step-cli/reference/certificate/create/ (fetched 2026-12-05)
- https://datatracker.ietf.org/group/lamps/documents/ (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)

# smallstep (step-ca / step CLI) Post-Quantum Cryptography (PQC)

Last verified: 2026-12-25 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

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

- **Hybrid TLS key exchange**: X25519MLKEM768 is on by default in current releases (step-ca 0.31.0 declares `go 1.26.0`; Go 1.24+ enables it). Older releases above 0.28.3 (CLI above 0.28.6) built before Go 1.24 needed `GODEBUG=tlsmlkem=1`.
- **ML-DSA (FIPS 204)**: step-ca 0.31.0 adds ML-DSA keys when built with Go 1.27 or newer, and ML-DSA-44/65/87 ACME account keys; JWK/JWS/JWT token flows in step-ca do not support ML-DSA yet. step CLI 0.31.1 adds ML-DSA JWKs and JWK provisioners and certificate inspection; `step certificate create --kty ML-DSA-65` is documented. Whether the official binaries are built with Go 1.27 is [UNVERIFIED]; test before planning a rollout.
- **Roadmap** (stated, not dated): hybrid X.509 certificates and a hybrid CA holding classical and PQ key pairs; update infrastructure to use PQ keys; eventually PQ-only certificates. Smallstep says it will revisit after NIST's additional signature process yields smaller signatures.
- **SSH CA**: no PQC signature algorithm exists for OpenSSH certificates; KEX for SSH sessions is OpenSSH's (OpenSSH 10.0 defaults to `mlkem768x25519-sha256`) [UNVERIFIED in this pass; see the OS/OpenSSH skill].
- **FIPS**: no PQC-specific FIPS statement found.

## 3. Configuration

Current releases need no opt-in for hybrid key exchange. Upgrade rather than setting `GODEBUG=tlsmlkem=1`; use that variable only on an old build you cannot yet replace.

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
- New hierarchies from `step ca init` (CLI 0.31.1) are ECDSA P-384; do not give a classical root a 20+ year validity. Never keep P-256 CA keys for a CA that browsers trust: Chrome intends to stop trusting ECDSA P-256 CA keys from 2027-03-15 (Google, 2026-12-03); whether privately installed roots are in scope is [UNVERIFIED].
- Front step-ca with a PQC-capable proxy only if you cannot run a version that negotiates ML-KEM.
- Prefer OpenSSH 10+ on hosts trusting the step SSH CA so session KEX is hybrid ML-KEM.

## 6. Gaps and roadmap

- No SLH-DSA signing, composite or hybrid certificates, or PQ SSH certificates.
- Hybrid CA design announced as intent only, no dates.

## Sources

- https://github.com/smallstep/certificates/blob/master/CHANGELOG.md and https://github.com/smallstep/cli/blob/master/CHANGELOG.md (read 2026-12-25)
- https://smallstep.com/blog/post-quantum-cryptography-at-smallstep/ (fetched 2026-12-04)
- https://github.com/smallstep/certificates/releases (fetched 2026-12-04)
- https://smallstep.com/docs/step-cli/reference/certificate/create/ (fetched 2026-12-05)
- https://datatracker.ietf.org/group/lamps/documents/ (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)

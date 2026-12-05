# Doppler: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation (Security Fact Sheet re-checked). Claims marked [UNVERIFIED] were not confirmed in a vendor source.

No PQC support or roadmap found in Doppler's documentation as of 2026-12-05 (the Security Fact Sheet does not mention post-quantum cryptography). Doppler still inherits hybrid post-quantum key exchange on parts of the path, from Cloudflare (its edge) and from Go (its CLI and Kubernetes operator). This file covers what is inherited, what is not, and how to check.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Client (CLI, operator, SDK/API calls, browser) to Doppler edge (Cloudflare) | TLS 1.2+ key exchange | Harvest-now-decrypt-later (HNDL) on every `doppler secrets download` / `doppler run` | Urgent |
| Cloudflare to Doppler origin on GCP | TLS 1.2/1.3 | HNDL if the origin hop is classical [UNVERIFIED which group is negotiated] | Urgent (vendor-controlled) |
| Secrets at rest | AES-GCM, 256-bit per-workplace key; workplace keys wrapped by an HSM-backed GCP KMS key | Not quantum-vulnerable at 256 bits | None |
| Enterprise Key Management (EKM) | Workplace key additionally encrypted with your AWS/GCP KMS key | Symmetric KMS key: fine. TLS from Doppler to your KMS is HNDL-relevant [UNVERIFIED] | Medium |
| Native sync integrations (AWS Secrets Manager, Vercel, GitHub, etc.) | Doppler to target API over TLS | HNDL; decided by Doppler's outbound stack and the target | High |
| Service tokens, service account tokens, personal tokens | Bearer secrets over TLS | HNDL via TLS (a captured token stays valid until revoked) | High |
| SSO/SAML/OIDC, SCIM | IdP signatures | Forgery later; inherited from the IdP | Medium |

## Vendor and inherited PQC status

- **Doppler:** no PQC statement, roadmap, or PQ-specific setting in vendor docs.
- **Edge (inherited from Cloudflare):** Doppler's dashboard and API sit behind Cloudflare, with a minimum of TLS 1.2, Full (strict) mode, and HSTS (Doppler fact sheet). Cloudflare: "all websites and APIs served through Cloudflare over TLS 1.3 support post-quantum hybrid key agreement" (`X25519MLKEM768`, since October 2022 for hybrid PQ). The connection is post-quantum only if the client also supports it.
- **Edge to origin:** Cloudflare prefers PQ key agreement to origins that support it (automatic key exchange, on by default). Whether Doppler's GCP origin offers `X25519MLKEM768` is not published [UNVERIFIED].
- **Doppler CLI:** written in Go (`go 1.26.10` in `go.mod`). Its `tls.Config` sets only `MinVersion: tls.VersionTLS12` and leaves curve preferences at Go's defaults, so the CLI offers `X25519MLKEM768` (default since Go 1.24) on TLS 1.3. Go derives this default from the `go` line in the main module's `go.mod`, not only from the toolchain: a program declaring `go 1.23` or lower keeps `tlsmlkem=0` even when built with a newer toolchain.
- **Doppler Kubernetes operator:** also Go (`go 1.26.10`), so it uses the same Go defaults [UNVERIFIED: operator HTTP client config not inspected].
- **Your own API clients:** depend on your runtime: OpenSSL 3.5+, Go 1.24+, Node 22.20+/24.9+, or a JDK/.NET with hybrid TLS.

## Configuration

There is nothing to enable in Doppler. Control the client side:

- Always run a current Doppler CLI and operator build (Go 1.24+ toolchain). Check with `doppler --version` and upgrade through your package manager.
- Never use `--no-verify-tls` (or the `verify-tls` config option set to false) outside debugging. It disables certificate checks, which matters even more when classical authentication is all you have.
- Never set `GODEBUG=tlsmlkem=0` for Doppler processes unless you are working around a broken middlebox.
- For scripts that call `https://api.doppler.com` directly, use a PQ-capable stack (curl linked against OpenSSL 3.5+, Python on OpenSSL 3.5+, Go 1.24+).
- If a corporate TLS-inspecting proxy sits in the path, it re-terminates TLS. Your PQ protection then depends on that proxy.

## Verification

```bash
# Does the Doppler edge negotiate hybrid PQ? (OpenSSL 3.5+)
openssl s_client -connect api.doppler.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 \
  | grep -E 'Negotiated TLS1.3 group|Server Temp Key'
# Expect: Negotiated TLS1.3 group: X25519MLKEM768

# Which Go toolchain built your CLI binary? (needs >= go1.24)
go version "$(command -v doppler)"
```

To confirm what your own runtime negotiates, capture a handshake and check the ServerHello key share. In Wireshark, `tls.handshake.extensions_key_share_group == 0x11ec` is `X25519MLKEM768`.

## Interim hardening

- Always prefer short-lived, narrowly scoped service tokens or service accounts per config, and revoke them on rotation. A token captured today is replayable until revoked, whatever the crypto.
- Rotate secret values on a schedule. Doppler at-rest crypto is already quantum-resistant; the exposure is the transit copy.
- Enable EKM if you need the option to cut off Doppler's ability to decrypt. Keep the EKM KMS key symmetric.
- Prefer `doppler run` (in-memory injection) over `doppler secrets download` to files that get backed up or copied.
- Inventory sync targets and check each target's PQ TLS status. For AWS Secrets Manager targets, see the `aws-secrets` skill.

## Gaps and roadmap

- No Doppler PQC roadmap published.
- Cloudflare-to-origin and Doppler-to-sync-target hops: PQ status not documented [UNVERIFIED].
- No PQ signature work (ML-DSA) is relevant to Doppler customers today; authentication relies on bearer tokens and IdP signatures.

## Sources

- https://docs.doppler.com/docs/security-fact-sheet (fetched 2026-12-05)
- https://docs.doppler.com/docs/enterprise-key-management (referenced; not fetched)
- https://github.com/DopplerHQ/cli/blob/master/go.mod and https://github.com/DopplerHQ/cli/blob/master/pkg/http/http.go (fetched 2026-12-04)
- https://github.com/DopplerHQ/kubernetes-operator/blob/main/go.mod (fetched 2026-12-04)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (secondary for Doppler: Cloudflare edge PQ; fetched 2026-12-04 via cloudflare-docs GitHub source)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/ (secondary; fetched 2026-12-04 via cloudflare-docs GitHub source)
- https://go.dev/doc/godebug (Go 1.24 `X25519MLKEM768` default, `tlsmlkem`; fetched 2026-12-04)
- https://csrc.nist.gov/pubs/fips/203/final (ML-KEM)

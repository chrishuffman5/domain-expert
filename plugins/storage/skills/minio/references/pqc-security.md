# MinIO / AIStor: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: MinIO publishes no PQC documentation. The status below comes from the MinIO and KES source code (checked 2026-12-05).

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| S3 API and Console TLS (client to MinIO) | TLS key exchange (Go `crypto/tls`) | Harvest-now-decrypt-later (HNDL) on object data and SSE-C keys | Urgent |
| Internode traffic (erasure-set RPC, lock, healing) | TLS between servers, when enabled | HNDL on object shards in transit | Urgent |
| Site replication / bucket replication to remote MinIO or S3 | Outbound TLS client | HNDL across the WAN | Urgent |
| MinIO to KES, and KES to external KMS (Vault, AWS KMS, Azure Key Vault, GCP KMS) | mTLS (client certs) and TLS | HNDL on wrapped/unwrapped DEKs fetched from KES | High |
| SSE-C | The key travels in a request header, protected only by TLS | HNDL exposes the data key | High |
| SSE-S3/SSE-KMS at rest | AES-256-GCM / ChaCha20-Poly1305 DEKs, sealed by KES keys | Symmetric; not quantum-vulnerable | None |
| TLS certificates (public.crt), OIDC/LDAP identity, STS JWTs | RSA/ECDSA signatures | Forgery later; the risk is low for short-lived certs and tokens | Low |

## Vendor PQC status

- **Inherited from Go:** MinIO is a Go program. Go 1.24+ `crypto/tls` offers and prefers `X25519MLKEM768` by default, but only when the main module's go.mod `go` line is 1.24 or later (GODEBUG `tlsmlkem`) and the application does not pin `CurvePreferences`.
- **MinIO go.mod (community repo, master):** `go 1.24.0`, `toolchain go1.24.8` (fetched 2026-12-04). Builds from this tree get the PQ default, provided the TLS config leaves curves unpinned.
- **Curve pinning (source-verified 2026-12-05):** MinIO sets `tls.Config.CurvePreferences` explicitly, via `crypto.TLSCurveIDs()`, on the S3 API server, internode grid, etcd, and outbound transports. From `RELEASE.2025-07-23T15-54-02Z` onward the list is `X25519MLKEM768, CurveP256, X25519, CurveP384, CurveP521`, so hybrid PQ is preferred (https://github.com/minio/minio/blob/master/internal/crypto/crypto.go). **Every release up to and including `RELEASE.2025-07-18T21-56-31Z` pins a classical-only list** (`CurveP256, X25519, CurveP384, CurveP521`; earlier releases use the `internal/fips` helper). Those releases are classical even though they are built with Go 1.24. Upgrade to 2025-07-23 or later.
- **Community repository archived 2026-04-25 (see SKILL.md Licensing):** no further patches. The PQ behaviour of the last community binary is fixed. AIStor PQ status: no PQC statement was found in AIStor documentation via search as of 2026-12-05 [UNVERIFIED: AIStor source is closed, so test it].
- **KES:** go.mod declares `go 1.24.0` (`toolchain go1.24.1`). KES defines a classical `fips.TLSCurveIDs()` list (`X25519, P-256, P-384, P-521`), but no caller in the current tree sets `CurvePreferences`, so the Go default (with `X25519MLKEM768`) should apply (https://github.com/minio/kes/blob/master/internal/fips/api.go, checked 2026-12-05). Verify it with the handshake test.
- **FIPS builds:** MinIO's pinned list does not contain `SecP256r1MLKEM768`. Under a FIPS-restricted Go build that rejects X25519-based groups, expect no hybrid PQ [UNVERIFIED: not tested].

## Configuration

MinIO has no setting to choose TLS groups. The curve list is hard-coded in `internal/crypto/crypto.go` (`MINIO_API_SECURE_CIPHERS` affects only cipher suites). PQ is decided by the release you run:

- Run `RELEASE.2025-07-23T15-54-02Z` or later (built with Go 1.24+). Check the version with `minio --version` and the build info with `go version -m $(which minio)`.
- Do not set `GODEBUG=tlsmlkem=0` in the service environment or the container spec.
- Put TLS in front if the binary is classical: terminate the S3 API on an OpenSSL 3.5+ / Go 1.24+ / AWS-LC proxy (nginx, HAProxy, Envoy) that offers `X25519MLKEM768`, and keep the proxy-to-MinIO hop on a trusted network.
- Kubernetes Operator auto-TLS only issues certificates. Key exchange is still decided by the MinIO binary.
- Replication targets: the remote endpoint must also support hybrid groups, or MinIO negotiates classical ECDHE.

## Verification

```bash
# S3 API
openssl s_client -connect minio.example.com:9000 -servername minio.example.com \
  -groups X25519MLKEM768 -brief </dev/null
# "Negotiated TLS1.3 group: X25519MLKEM768" = PQ on. Handshake failure = MinIO did not offer it.

# Build info of the running binary (Go version and module 'go' directive effects)
go version -m /usr/local/bin/minio | head -5
```

Repeat the check against KES (`:7373` by default) and against each replication target.

## Interim hardening

- Enforce TLS on every leg: client, internode, KES, and replication. Never run internode traffic in plaintext on shared networks.
- Use SSE-KMS (KES) instead of SSE-C, so data keys never travel in requests.
- Front classical binaries with a PQ-capable reverse proxy (see Configuration). For site replication across the WAN, use a PQ-capable IPsec tunnel (IKEv2 with ML-KEM, RFC 9370) where your VPN gateway supports it.
- If you are still on the archived community edition, plan the move to a maintained build (AIStor or a supported fork). Crypto fixes no longer arrive for the community edition.
- Keep certificate lifetimes short (90 days or less) and automate rotation.

## Gaps and roadmap

- No MinIO or AIStor PQC documentation or roadmap was found as of 2026-12-05.
- Community releases before 2025-07-23 pin a classical curve list. The `openssl s_client` test is authoritative for any binary.
- No ML-DSA certificate support is documented. Public CAs do not issue PQC TLS certificates yet.

## Sources

- MinIO go.mod (community repository): https://raw.githubusercontent.com/minio/minio/master/go.mod (fetched 2026-12-05)
- MinIO `TLSCurveIDs()` source, master and release tags `RELEASE.2025-07-18T21-56-31Z` / `RELEASE.2025-07-23T15-54-02Z`: https://github.com/minio/minio/blob/master/internal/crypto/crypto.go (checked 2026-12-05)
- KES go.mod and `internal/fips/api.go`: https://github.com/minio/kes/blob/master/internal/fips/api.go (checked 2026-12-05)
- Go 1.24 release notes (X25519MLKEM768 default, `tlsmlkem` GODEBUG): https://go.dev/doc/go1.24 (not fetched in this pass; the behaviour was verified by a sibling pass)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- RFC 9370 (multiple key exchanges in IKEv2): https://www.rfc-editor.org/rfc/rfc9370 (standard; not fetched in this pass)

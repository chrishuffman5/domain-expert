# Go Web: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Every Go web framework covered by this skill (net/http, Gin, Chi, Echo, and Fiber via fasthttp) terminates TLS with the standard library `crypto/tls`. PQC is therefore decided by the **Go toolchain version the binary was built with** and by whether your code overrides `tls.Config.CurvePreferences`. Rebuilding with a newer Go is the upgrade path; there is no system OpenSSL involved (unless you use cgo/BoringCrypto builds).

## Quantum exposure inventory

| Use | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| `ListenAndServeTLS` / `autocert` HTTPS | TLS 1.3 key exchange | Harvest-now-decrypt-later | High |
| Outbound `http.Client`, gRPC, database drivers (pgx, go-sql-driver TLS) | TLS key exchange | Harvest-now-decrypt-later | High |
| mTLS between services (`ClientAuth: tls.RequireAndVerifyClientCert`) | ECDSA/RSA certs | Forgery later | Medium |
| JWT signing/validation (`golang-jwt/jwt/v5`, `lestrrat-go/jwx`) | RS256/ES256/EdDSA | Token forgery later; short-lived tokens | Medium |
| Session cookies (`gorilla/securecookie`), HMAC | Symmetric | Not materially affected at 256-bit keys | Low |
| Module/binary signing (cosign, sumdb) | ECDSA/Ed25519 | Long-lived supply chain trust | Medium |

## Vendor PQC status

- **Go 1.24** (Feb 2025): new `crypto/mlkem` package (ML-KEM-768, ML-KEM-1024, FIPS 203). `crypto/tls` supports `X25519MLKEM768` and **enables it by default when `Config.CurvePreferences` is nil**; `GODEBUG=tlsmlkem=0` reverts. Go 1.24 also ships the Go Cryptographic Module v1.0.0 for FIPS 140-3 (`GOFIPS140`, `GODEBUG=fips140=on`), then "under test with a CMVP-accredited laboratory". Source: Go 1.24 release notes.
- **Go 1.26**: new `crypto/hpke` package (RFC 9180) "including support for post-quantum hybrid KEMs". The hybrid `SecP256r1MLKEM768` and `SecP384r1MLKEM1024` key exchanges are enabled by default; disable with an explicit `Config.CurvePreferences` or `GODEBUG=tlssecpmlkem=0`. Source: Go 1.26 release notes, GODEBUG history.
- **Go 1.27** (Aug 2026): new `crypto/mldsa` package (ML-DSA, FIPS 204); `crypto/x509` supports ML-DSA keys and signatures; `crypto/tls` supports ML-DSA signatures in TLS 1.3 (`MLDSA44`/`MLDSA65`/`MLDSA87`); pure `MLKEM1024` is supported but only when added to `CurvePreferences`. Hybrids listed explicitly in `CurvePreferences` now work even with `tlsmlkem=0`/`tlssecpmlkem=0` (those GODEBUGs only affect the nil default). Source: Go 1.27 release notes.
- **Go 1.28** (backported to 1.27.5): P-384 and P-521 moved ahead of X25519 and P-256; TLS 1.3 clients send key shares for `X25519MLKEM768` and P-384 (just P-384 with PQ disabled), regardless of the `go` line; `GODEBUG=tlsdemote256ecc=0` restores the old order. Source: GODEBUG history.
- Mixed-version peers fall back to a classical group when one side lacks the hybrid; for Kubernetes specifics see the containers plugin `kubernetes` skill.
- **JWT:** ML-DSA for JOSE/COSE is published as RFC 9964. `golang-jwt/jwt/v5` ML-DSA support not found [UNVERIFIED].

## Configuration

Default is already hybrid PQ on Go 1.24+. Most drift comes from hard-coded curve lists copied from older hardening guides.

```go
srv.TLSConfig = &tls.Config{
    MinVersion: tls.VersionTLS13, // hybrid groups are TLS 1.3 only
    // CurvePreferences: nil  -> Go default, includes X25519MLKEM768
}
```

If policy forces an explicit list, include the hybrid first:

```go
CurvePreferences: []tls.CurveID{tls.X25519MLKEM768, tls.X25519, tls.CurveP256},
```

The list order is ignored (Go applies its own preference order); what matters is that the hybrid is in the list.

- Always build with Go >= 1.24 (check `go.mod` `go`/`toolchain` lines and the Docker builder image tag).
- Never set `GODEBUG=tlsmlkem=0` globally to work around one broken middlebox; fix or allow-list that peer instead. The `//go:debug tlsmlkem=0` directive and the `godebug` block in `go.mod` also disable it.
- The work module's `go.mod` `go` line selects GODEBUG defaults: the hybrid default needs a Go 1.24+ toolchain AND a `go` line >= 1.24 (a module declaring `go 1.23` keeps the pre-1.24 default). Override with a `godebug` block or `//go:debug` only deliberately. Source: go.dev/doc/godebug.
- ML-KEM primitives directly (application-level KEM):

```go
dk, _ := mlkem.GenerateKey768()
ek := dk.EncapsulationKey()
sharedKey, ciphertext := ek.Encapsulate()
recovered, _ := dk.Decapsulate(ciphertext)
```

## Verification

```go
// Log the negotiated group per connection (Go 1.24+ exposes CurveID on ConnectionState)
http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
    if r.TLS != nil { log.Printf("tls group=%v", r.TLS.CurveID) }
})
```

`ConnectionState.CurveID` (documented on pkg.go.dev; zero for legacy RSA key exchange; first Go version with the field not stated [UNVERIFIED]).

```bash
go version -m ./server | grep -E '^\s*go|GODEBUG'     # toolchain and embedded GODEBUG
openssl s_client -connect host:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>/dev/null | grep -i 'group\|Temp Key'
```

## Interim hardening

- When serving older Go binaries you cannot rebuild, front them with a PQC-capable reverse proxy.
- Set `MinVersion: tls.VersionTLS13` for internal services you control.
- Keep JWT signing keys in KMS and short-lived; publish JWKS for rotation so algorithm migration is a key rollover.
- Inventory direct use of `crypto/rsa`, `crypto/ecdsa`, `crypto/ecdh` with `grep -rn 'crypto/rsa\|crypto/ecdsa\|crypto/ecdh' --include=*.go .`.

## Gaps and roadmap

- Public WebPKI ML-DSA certificates are not available; keep ECDSA certs.
- FIPS 140-3 validation status of the Go Cryptographic Module and whether ML-KEM is in the validated boundary [UNVERIFIED].

## Sources

- https://go.dev/doc/go1.24 (fetched 2026-12-04)
- https://go.dev/doc/go1.26 (fetched 2026-12-05)
- https://go.dev/doc/go1.27 (fetched 2026-12-05)
- https://go.dev/doc/godebug (fetched 2026-12-05)
- https://pkg.go.dev/crypto/tls (fetched 2026-12-05)
- https://pkg.go.dev/crypto/mldsa@go1.27.0 (fetched 2026-12-04, search listing only)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04)

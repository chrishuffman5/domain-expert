# Go Web: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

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
- **Go 1.26**: adds `crypto/hpke` including post-quantum HPKE (source file `crypto/hpke/pq.go`). Additional TLS hybrid groups `SecP256r1MLKEM768` / `SecP384r1MLKEM1024` [UNVERIFIED; check the Go 1.26 release notes].
- **Go 1.27** (Aug 2026): new `crypto/mldsa` package (ML-DSA, FIPS 204) listed on pkg.go.dev. Whether `crypto/tls` / `crypto/x509` accept ML-DSA certificates in 1.27 [UNVERIFIED].
- **Kubernetes** documented in 2025 that Go 1.24-built components get X25519MLKEM768 by default and that mixed-version clients/servers fall back to classical (Kubernetes blog "Post-Quantum Cryptography in Kubernetes", 2025-07-18) [content not re-fetched this pass; UNVERIFIED detail].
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

- Always build with Go >= 1.24 (check `go.mod` `go`/`toolchain` lines and the Docker builder image tag).
- Never set `GODEBUG=tlsmlkem=0` globally to work around one broken middlebox; fix or allow-list that peer instead. The `//go:debug tlsmlkem=0` directive and the `godebug` block in `go.mod` also disable it.
- Note that `go.mod`'s `go` line selects GODEBUG defaults: a module declaring `go 1.23` built with Go 1.24 may keep the old default [UNVERIFIED for tlsmlkem specifically; check `go doc` GODEBUG history].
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

`ConnectionState.CurveID` [UNVERIFIED field availability by version; check `go doc crypto/tls.ConnectionState`].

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
- https://go.dev/doc/go1.26 (fetched 2026-12-04, search listing only)
- https://pkg.go.dev/crypto/mldsa@go1.27.0 (fetched 2026-12-04, search listing only)
- https://kubernetes.dev/blog/2025/07/18/pqc-in-k8s (fetched 2026-12-04, search listing only)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04)

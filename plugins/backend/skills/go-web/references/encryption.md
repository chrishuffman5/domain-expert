# Go Web Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (Go 1.26/1.27 release notes, `crypto/tls` docs). Documentation baseline, not a runtime audit: verify against the toolchain the binary was built with.

Read this for: TLS defaults in `crypto/tls`, `CurvePreferences` pitfalls, GODEBUG/`go.mod` effects on PQ, secrets and session handling in Go web services.

## Storage encryption

net/http, Gin, Chi, Echo and Fiber store nothing encrypted on your behalf: there is no framework-level credentials store, encrypted config or field encryption.

- Secrets (TLS keys, JWT signing keys, DB passwords) come from env/files/secret managers you choose; keep them out of the binary and the image.
- Session cookies: use a library that both signs (HMAC) and encrypts (AEAD) when the cookie carries anything sensitive; signed-only cookies are readable by the client. Library choice is outside the Go project's docs; vet third-party session packages.
- Passwords: hash with bcrypt, scrypt or Argon2id from `golang.org/x/crypto` (Go project modules); never plain SHA-2.
- Application-level encryption: standard library AEADs (`crypto/aes` + `crypto/cipher` GCM). Go 1.24+ adds `crypto/mlkem`; Go 1.26 adds `crypto/hpke` with post-quantum hybrid KEMs for envelope-style encryption.
- At-rest encryption of databases, caches and volumes is the datastore's job (see the database plugin skills).

## Transport encryption

- Every framework here terminates TLS with Go's `crypto/tls` (Fiber via fasthttp still uses `crypto/tls`); no system OpenSSL unless you deliberately use cgo/BoringCrypto builds.
- `Config.MinVersion` default is TLS 1.2; TLS 1.0 is the package minimum. Set `MinVersion: tls.VersionTLS13` for internal services.
- From Go 1.27 the `tls10server`, `tls3des`, `tlsrsakex` relaxations are removed regardless of GODEBUG or `go` line (Go 1.26 notes).
- mTLS: `ClientAuth: tls.RequireAndVerifyClientCert` with a `ClientCAs` pool.
- Outbound: `http.Client` (default transport) and DB/gRPC drivers use the same `crypto/tls`; any custom `tls.Config` on a client is subject to the same `CurvePreferences` rules below.
- Behind a reverse proxy/LB that terminates TLS, the proxy decides the protocol and groups; the Go app only sees plaintext unless you re-encrypt.

## Post-quantum status

- Hybrid `X25519MLKEM768` is on by default when **both** the toolchain is Go 1.24+ **and** the work module's `go.mod` `go` line is >= 1.24 (the `go` line selects GODEBUG defaults; `tlsmlkem=0` reverts).
- Go 1.26 also enables `SecP256r1MLKEM768` and `SecP384r1MLKEM1024` by default (`tlssecpmlkem=0` reverts).
- Setting `tls.Config.CurvePreferences` explicitly replaces the default list: the hybrid is dropped unless the list contains `tls.X25519MLKEM768`. List order is ignored.
- Go 1.28 (backported to 1.27.5) moves P-384/P-521 ahead of X25519/P-256 and sends `X25519MLKEM768` + P-384 key shares by default.
- Go 1.27 adds `crypto/mldsa` and ML-DSA signatures in TLS 1.3/`crypto/x509` (private PKI only; no public ML-DSA certs).
- Details, exposure inventory and verification: `pqc-security.md`.

## Actions

1. Build with Go 1.24+ (prefer 1.27.5+) and set the `go.mod` `go` line to >= 1.24; check the Docker builder tag.
2. Grep for `CurvePreferences`: remove it, or make sure it contains `tls.X25519MLKEM768`.
3. Remove global `GODEBUG=tlsmlkem=0` / `tlssecpmlkem=0` and `godebug` overrides; allow-list broken peers instead.
4. Set `MinVersion: tls.VersionTLS13` on internal servers and clients; require mTLS between services.
5. Log `ConnectionState().CurveID` in staging to confirm the negotiated group; check the proxy separately when it terminates TLS.

## Verification gaps

- Go Cryptographic Module FIPS 140-3 validation status and ML-KEM inside the boundary not confirmed in the pages read (2026-12-05).
- Gin/Echo/Fiber docs were not re-fetched this pass; they add no TLS stack of their own per this skill's architecture notes.

## Sources

- https://go.dev/doc/go1.26 (fetched 2026-12-05)
- https://go.dev/doc/go1.27 (fetched 2026-12-05)
- https://go.dev/doc/godebug (fetched 2026-12-05)
- https://pkg.go.dev/crypto/tls (fetched 2026-12-05)
- https://go.dev/doc/go1.24 (fetched 2026-12-04)

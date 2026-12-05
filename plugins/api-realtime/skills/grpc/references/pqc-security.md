# gRPC: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

gRPC does not implement TLS itself. Each language implementation hands the handshake to a TLS stack, and that stack (plus its version and defaults) decides whether hybrid ML-KEM key exchange is negotiated. No gRPC-project PQC documentation or roadmap was found as of 2026-12-04; everything below is inherited from the underlying runtime. This file was written without new web fetches; facts are reused from sibling skills whose agents fetched the sources.

## Quantum exposure inventory

| Surface | Crypto | Quantum risk | Priority |
|---|---|---|---|
| Channel TLS (client to server, server-side TLS) | TLS 1.2/1.3 ECDHE key exchange | Harvest-now-decrypt-later (HNDL) of every RPC payload and metadata (tokens) | **Urgent** |
| mTLS service-to-service | Key exchange + X.509 client/server certs | Key exchange HNDL; cert forgery later | Urgent (KEX); medium (certs) |
| Per-RPC credentials (OAuth2/JWT bearer in metadata) | RS256/ES256/EdDSA token signatures | Token forgery later; tokens short-lived | Medium |
| xDS control plane (proxyless gRPC, Istio/Traffic Director) | TLS/mTLS to the management server | HNDL of config and pushed certificates | High |
| L7 proxies in the path (Envoy, NGINX, cloud LBs, gRPC-Web proxies) | Separate TLS legs | Each leg negotiates independently; any classical leg is exposed | Urgent per leg |
| ALTS (Google Cloud internal) | Google-managed handshake | Not covered here [UNVERIFIED] | n/a |

Key exchange is the urgent item: recorded gRPC traffic is decryptable later if any leg used classical ECDHE. Signatures (certs, JWTs) only matter once a quantum adversary exists, so short lifetimes already limit that risk.

## PQC status by implementation (inherited)

| Implementation | TLS stack | Hybrid ML-KEM status |
|---|---|---|
| **grpc-go** | Go `crypto/tls` | Go 1.24+ enables `X25519MLKEM768` by default when `tls.Config.CurvePreferences` is nil, **only if** the main module's `go.mod` `go` line is >= 1.24 (`GODEBUG=tlsmlkem`). Mixed-version peers fall back to classical. Kubernetes 1.33+ is PQ by default for this reason. |
| **grpc-java (Netty/OkHttp, JDK provider)** | JSSE from the JDK | JEP 527 proposes `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024` with `X25519MLKEM768` first by default; as of 2026-12 it is a Candidate with no target release, so released JDKs are classical only in SunJSSE. JDK 24 (JEP 496/497) adds ML-KEM/ML-DSA APIs, not TLS groups. |
| **grpc-java with netty-tcnative (BoringSSL)** | BoringSSL statically linked in `netty-tcnative-boringssl-static` | Depends on the BoringSSL revision bundled and whether Netty passes a group list. BoringSSL defines `X25519MLKEM768`; whether the tcnative build offers it by default is [UNVERIFIED]. |
| **gRPC C-core** (C++, Python `grpcio`, Ruby, PHP, Objective-C) | Bundled BoringSSL (or system OpenSSL when built that way) | BoringSSL knows `X25519MLKEM768`; whether C-core's bundled revision offers it by default, and whether C-core exposes a groups/curves option, is [UNVERIFIED]. Builds linked to system OpenSSL 3.5+ inherit OpenSSL's default `X25519MLKEM768` keyshare [UNVERIFIED for grpcio wheels, which bundle BoringSSL]. |
| **grpc-dotnet** (Grpc.AspNetCore / Grpc.Net.Client) | Kestrel / `HttpClient` on Windows SChannel or Linux OpenSSL | Windows: SChannel hybrid groups (`X25519_MLKEM768` etc.) arrived in 2026 updates and are **off by default**. Linux: OpenSSL 3.5+ offers `X25519MLKEM768` by default (subject to distro crypto policy). |
| **@grpc/grpc-js** (Node) | Node `tls` (bundled OpenSSL) | Node 22.20+ and 24.9+ bundle OpenSSL 3.5, which prefers `X25519MLKEM768` by default. |
| **grpc-rust (tonic)** with rustls | rustls | rustls 0.23 with the aws-lc-rs provider offers `X25519MLKEM768` first by default. |

Signatures: no gRPC implementation documents ML-DSA certificates, and the public WebPKI does not allow PQC TLS certificates yet. Private-CA ML-DSA certs depend on the TLS stack, not gRPC. ML-DSA for JOSE/COSE is standardized (RFC 9964); JWT library support for per-RPC tokens is mostly unconfirmed [UNVERIFIED].

## Configuration

Prefer library defaults on a PQ-capable runtime; pin explicitly only to make the preference auditable.

grpc-go (Go 1.24+, `go.mod` says `go 1.24` or later):

```go
// Leave CurvePreferences nil to get the Go default (includes X25519MLKEM768),
// or pin it explicitly with classical fallback:
tlsCfg := &tls.Config{
    MinVersion:       tls.VersionTLS13,
    CurvePreferences: []tls.CurveID{tls.X25519MLKEM768, tls.X25519, tls.CurveP256},
}
creds := credentials.NewTLS(tlsCfg)
```

Never hard-code a classical-only `CurvePreferences` copied from old hardening guides; it silently disables PQ.

grpc-java on JSSE (once a JDK ships JEP 527, still a Candidate with no target release as of 2026-12; to pin):

```bash
java -Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1,secp384r1 -jar server.jar
```

grpc-dotnet on Windows: enable the SChannel groups system-wide (see the `windows-server` skill), e.g. `Enable-TlsEccCurve -Name "X25519_MLKEM768" -Position 0`. On Linux, use a base image with OpenSSL 3.5+.

grpc-js: run Node 22.20+/24.9+; `tls` uses OpenSSL defaults (`ecdhCurve: 'auto'`). To pin, pass a custom secure context, e.g. `ecdhCurve: 'X25519MLKEM768:X25519:P-256'` [UNVERIFIED that every grpc-js credentials helper forwards this option].

Behind a proxy (Envoy, NGINX, cloud LB): the client-facing leg is decided by the proxy. Configure it there (Envoy `ecdh_curves`, NGINX `ssl_ecdh_curve`; see the `envoy` and `nginx` skills) and make sure the proxy-to-backend leg is TLS 1.3 with a hybrid group too.

## Verification

```bash
# Server side: does the gRPC port accept the hybrid group? (OpenSSL 3.5+ client)
openssl s_client -connect grpc.example.com:443 -alpn h2 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -iE 'Negotiated TLS1.3 group|Server Temp Key'
# Success: "Negotiated TLS1.3 group: X25519MLKEM768". Handshake failure = server is classical-only.

# Go client: confirm toolchain and go.mod line
go version; grep '^go ' go.mod

# Java: JDK version decides SunJSSE groups
java -version
```

- Client side: capture the ClientHello (Wireshark/tcpdump) and look for key_share group `0x11EC` (X25519MLKEM768) [codepoint UNVERIFIED here].
- Test fresh connections; gRPC channels are long-lived, so an existing channel keeps the parameters it negotiated at connect time.
- Check every hop: client to LB, LB to proxy, proxy to server. One classical hop exposes the payload.

## Interim hardening

- TLS 1.3 only on gRPC listeners and channels (`MinVersion: tls.VersionTLS13`); PQ groups are TLS 1.3 only.
- Upgrade runtimes rather than gRPC: Go 1.24+ with matching `go.mod`, a JDK that ships JEP 527 (not yet targeted to a release as of 2026-12), Node 22.20+/24.9+, OpenSSL 3.5+ images, Windows with SChannel hybrids enabled.
- Front classical-only implementations with a PQ-capable proxy (Envoy/NGINX on BoringSSL or OpenSSL 3.5+), and keep the internal hop on a trusted segment or mesh mTLS.
- Keep mTLS certificate lifetimes short (mesh-issued, hours to days) and keep CA keys in an HSM/KMS so a later move to ML-DSA is a rotation.
- Keep per-RPC JWTs short-lived with JWKS rotation; HMAC tokens with 256-bit secrets are quantum-acceptable for single-party use.

## Gaps and roadmap

- No gRPC project statement on PQC found; C-core and netty-tcnative default group lists are [UNVERIFIED].
- grpc-go inherits Go; mixed Go toolchain/go.mod versions across services silently fall back to classical.
- Windows SChannel hybrid groups are off by default; grpc-dotnet on Windows stays classical until enabled.
- ML-DSA certificates for gRPC mTLS: no stack-level support documented for gRPC [UNVERIFIED].
- Standards context: NIST IR 8547 deprecates quantum-vulnerable public-key algorithms in 2030 and disallows them in 2035. For the standards primer, see the `pki` and `overview` skills in the security plugin.

## Sources

- https://go.dev/doc/go1.24 (fetched 2026-12-04 by an earlier agent)
- https://kubernetes.dev/blog/2025/07/18/pqc-in-k8s (fetched 2026-12-04 by an earlier agent, search listing only)
- https://openjdk.org/jeps/527 (fetched 2026-12-04 by an earlier agent)
- https://openjdk.org/jeps/496 (fetched 2026-12-04 by an earlier agent, search listing only)
- https://openjdk.org/jeps/497 (fetched 2026-12-04 by an earlier agent, search listing only)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups (fetched 2026-12-04 by an earlier agent)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04 by an earlier agent) - Node OpenSSL 3.5 bundling, .NET platform TLS
- https://docs.rs/crate/rustls/latest/source/src/manual/defaults.rs (fetched 2026-12-04 by an earlier agent)
- https://boringssl.googlesource.com/boringssl.git/+/refs/heads/fips-20260721/docs/tls_named_groups.md (located via search 2026-12-04 by an earlier agent, not fetched)
- https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04 by an earlier agent, search listing only)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04 by an earlier agent) - ML-DSA for JOSE and COSE
- https://csrc.nist.gov/pubs/fips/203/final (fetched 2026-12-04 by an earlier agent) - FIPS 203 ML-KEM
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04 by an earlier agent) - NIST IR 8547 transition

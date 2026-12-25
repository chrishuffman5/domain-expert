# gRPC: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

gRPC does not implement TLS itself. Each language implementation hands the handshake to a TLS stack, and that stack (plus its version and defaults) decides whether hybrid ML-KEM key exchange is negotiated. Project policy is gRFC A120 "Post-Quantum Cryptography" (last updated 2026-06-05, implemented in C++, Go and Java; read 2026-12-25): gRPC TLS stacks must *prefer* `X25519MLKEM768` over classical groups, with fallback, and each language should offer a way to set key exchange groups. C-core applied it in v1.83.0 (release note "Default to Post-Quantum Cryptography in TLS key exchange", grpc/grpc PR #42560). The other implementations rely on their runtime's defaults.

## Quantum exposure inventory

| Surface | Crypto | Quantum risk | Priority |
|---|---|---|---|
| Channel TLS (client to server, server-side TLS) | TLS 1.2/1.3 ECDHE key exchange | Harvest-now-decrypt-later (HNDL) of every RPC payload and metadata (tokens) | **Urgent** |
| mTLS service-to-service | Key exchange + X.509 client/server certs | Key exchange HNDL; cert forgery later | Urgent (KEX); medium (certs) |
| Per-RPC credentials (OAuth2/JWT bearer in metadata) | RS256/ES256/EdDSA token signatures | Token forgery later; tokens short-lived | Medium |
| xDS control plane (proxyless gRPC, Istio/Traffic Director) | TLS/mTLS to the management server | HNDL of config and pushed certificates | High |
| L7 proxies in the path (Envoy, NGINX, cloud LBs, gRPC-Web proxies) | Separate TLS legs | Each leg negotiates independently; any classical leg is exposed | Urgent per leg |
| ALTS (Google Cloud, GCE/GKE) | Google-managed handshake | Google Cloud documents ALTS as using ML-KEM (see the cloud plugin's GCP skills) | Low |

Key exchange is the urgent item: recorded gRPC traffic is decryptable later if any leg used classical ECDHE. Signatures (certs, JWTs) only matter once a quantum adversary exists, so short lifetimes already limit that risk.

## PQC status by implementation (inherited)

| Implementation | TLS stack | Hybrid ML-KEM status |
|---|---|---|
| **grpc-go** | Go `crypto/tls` | Go 1.24+ enables `X25519MLKEM768` by default when `tls.Config.CurvePreferences` is nil, **only if** the main module's `go.mod` `go` line is >= 1.24 (`GODEBUG=tlsmlkem`). Go 1.26+ also offers the P-256 and P-384 hybrids (gRFC A120). For the `advancedtls` package, gRFC A120 adds `Options.CurvePreferences`. Mixed-version peers fall back to classical. For Kubernetes control-plane impact see the containers plugin's `kubernetes` skill. |
| **grpc-java (Netty/OkHttp, JDK provider)** | JSSE from the JDK | JEP 527 adds `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024` with `X25519MLKEM768` first by default. It shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027). JDK 24 (JEP 496/497) adds ML-KEM/ML-DSA APIs, not TLS groups. |
| **grpc-java with netty-tcnative (BoringSSL)** | BoringSSL statically linked; `grpc-netty-shaded` uses it automatically and grpc-java's SECURITY.md recommends it for non-Android. Alternatives: Conscrypt (BoringSSL-based JSSE), netty-tcnative on system OpenSSL, JDK JSSE (Java 9+) | Per gRFC A120: with Netty 4.2 the default list starts with `X25519MLKEM768`; with Netty 4.1 it is classical only. grpc-java 1.86.0 builds on Netty 4.2.17 and netty-tcnative 2.0.81. The first grpc-java release on 4.2 was not checked. Conscrypt does not support `X25519MLKEM768`. |
| **gRPC C-core** (C++, Python `grpcio`, Ruby, PHP, Objective-C) | Bundled BoringSSL (or system OpenSSL when built that way) | **v1.83.0+: PQ by default** (release note, PR #42560). Per the PR description: BoringSSL builds offer `X25519MLKEM768` first, then X25519, P-256, P-384, P-521; OpenSSL 3+ builds use OpenSSL's defaults (hybrid on 3.5+); OpenSSL < 3 stays classical. Earlier releases: classical. Whether C-core exposes a public groups option is [UNVERIFIED]. Check the grpcio/grpc gem version in lockfiles. |
| **grpc-dotnet** (Grpc.AspNetCore / Grpc.Net.Client) | Kestrel / `HttpClient` on Windows SChannel or Linux OpenSSL | Windows: SChannel hybrid groups are **off by default** (group names and enablement: os plugin `windows-server` / `windows-client` skills). Linux: OpenSSL 3.5+ offers `X25519MLKEM768` by default (subject to distro crypto policy). |
| **@grpc/grpc-js** (Node) | Node `tls` (bundled OpenSSL) | Node 22.20.0 bundles OpenSSL 3.5.2 (nodejs.org release notes), which prefers `X25519MLKEM768` by default; the first 24.x release with OpenSSL 3.5 (24.9+) is [UNVERIFIED]. |
| **grpc-rust (tonic)** with rustls | rustls | rustls 0.23 with the aws-lc-rs provider offers `X25519MLKEM768` first by default. |

Signatures: no gRPC implementation documents ML-DSA certificates, and the public WebPKI does not allow PQC TLS certificates yet. Private-CA ML-DSA certs depend on the TLS stack, not gRPC. ML-DSA for JOSE/COSE is standardized (RFC 9964, Proposed Standard, May 2026: `ML-DSA-44`, `ML-DSA-65`, `ML-DSA-87`); JWT library support for per-RPC tokens is mostly unconfirmed [UNVERIFIED].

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

grpc-java on JSSE (on JDK 27+ or 25.0.5+ (JEP 527); to pin):

```bash
java -Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1,secp384r1 -jar server.jar
```

grpc-dotnet on Windows: enable the SChannel hybrid groups system-wide; take the exact group names and commands from the os plugin's `windows-server` / `windows-client` skills. On Linux, use a base image with OpenSSL 3.5+.

grpc-js: run Node 22.20+ (24.x: confirm the bundled OpenSSL is 3.5+ with `node -p process.versions.openssl`); `tls` uses OpenSSL defaults (`ecdhCurve: 'auto'`). To pin, pass a custom secure context, e.g. `ecdhCurve: 'X25519MLKEM768:X25519:P-256'` [UNVERIFIED that every grpc-js credentials helper forwards this option].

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
- Upgrade runtimes (and C-core to 1.83+ for C++/Python/Ruby/PHP): Go 1.24+ with matching `go.mod`, JDK 27+ or 25.0.5+ (JEP 527), Node 22.20+/24.9+, OpenSSL 3.5+ images, Windows with SChannel hybrids enabled.
- Front classical-only implementations with a PQ-capable proxy (Envoy/NGINX on BoringSSL or OpenSSL 3.5+), and keep the internal hop on a trusted segment or mesh mTLS.
- Keep mTLS certificate lifetimes short (mesh-issued, hours to days) and keep CA keys in an HSM/KMS so a later move to ML-DSA is a rotation.
- Keep per-RPC JWTs short-lived with JWKS rotation; HMAC tokens with 256-bit secrets are quantum-acceptable for single-party use.

## Gaps and roadmap

- C-core PQ default is documented by a one-line release note, the PR description and gRFC A120.
- grpc-go inherits Go; mixed Go toolchain/go.mod versions across services silently fall back to classical.
- Windows SChannel hybrid groups are off by default; grpc-dotnet on Windows stays classical until enabled.
- ML-DSA certificates for gRPC mTLS: no stack-level support documented for gRPC [UNVERIFIED].
- Standards context: NIST IR 8547 deprecates quantum-vulnerable public-key algorithms in 2030 and disallows them in 2035. For the standards primer, see the `pki` and `overview` skills in the security plugin.

## Sources

- https://grpc.io/docs/guides/auth/ (fetched 2026-12-05) - SSL/TLS, ALTS, token auth
- https://github.com/grpc/grpc/releases/tag/v1.83.0 (fetched 2026-12-05) - "Default to Post-Quantum Cryptography in TLS key exchange"
- https://github.com/grpc/grpc/pull/42560 (fetched 2026-12-05) - per-TLS-library default group table
- https://github.com/grpc/proposal/blob/master/A120-postquantum-cryptography.md (read 2026-12-25) - project policy, Go and Java default tables
- https://github.com/grpc/grpc-java/blob/master/SECURITY.md (fetched 2026-12-05) - TLS providers, netty-tcnative BoringSSL
- https://go.dev/doc/go1.24 (fetched 2026-12-04 by an earlier agent)
- https://go.dev/doc/godebug (verified in an earlier round) - `tlsmlkem`
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- https://openjdk.org/jeps/496 (search listing 2026-12-04)
- https://openjdk.org/jeps/497 (search listing 2026-12-04)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05) - bundles OpenSSL 3.5.2
- https://openssl-library.org/news/openssl-3.5-notes (search listing 2026-12-04)
- https://docs.rs/crate/rustls/latest/source/src/manual/defaults.rs (fetched 2026-12-04 by an earlier agent)
- https://boringssl.googlesource.com/boringssl.git/+/refs/heads/fips-20260721/docs/tls_named_groups.md (located via search 2026-12-04, not fetched)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (verified in an earlier round) - ALTS uses ML-KEM
- https://www.rfc-editor.org/info/rfc9964/ (fetched 2026-12-05) - ML-DSA for JOSE and COSE, Proposed Standard
- https://csrc.nist.gov/pubs/fips/203/final (fetched 2026-12-04 by an earlier agent) - FIPS 203 ML-KEM
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04 by an earlier agent) - NIST IR 8547 transition

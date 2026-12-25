# gRPC Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Per-implementation PQ detail, config and verification: `pqc-security.md`.

## Storage encryption

- gRPC is a transport/RPC framework and persists nothing of its own. Sensitive state lives in the application: TLS private keys and mTLS client certs loaded into credentials, per-RPC tokens (OAuth2/JWT bearer, Google token credentials) and their signing keys, and xDS bootstrap files that point at certificate providers.
- Always load keys from a secret store or a mesh/cert-provider (short-lived certs) rather than baking PEM files into images; that storage decision belongs to the platform skill (Kubernetes secrets, cloud KMS/HSM).
- Server reflection exposes schema, not data; disable it on internet-facing ports (`scripts/01-reflection-and-health.sh`).

## Transport encryption

- grpc.io lists three built-in mechanisms: SSL/TLS (server auth, optional client certs for mTLS), ALTS (on Compute Engine/GKE) and token-based auth, which "generally must be used alongside SSL/TLS". Most implementations refuse to send call credentials on an unencrypted channel.
- Insecure channels exist and appear in official examples (Node `createInsecure()`, Ruby `:this_channel_is_insecure`): never ship them outside localhost or a mesh sidecar that adds mTLS.
- HTTP/2 over TLS requires ALPN `h2`. TLS versions are not stated on grpc.io; they come from the TLS library of each implementation:
  - grpc-go: Go `crypto/tls`. grpc-java: netty-tcnative BoringSSL via `grpc-netty-shaded` (recommended), Conscrypt, netty-tcnative on system OpenSSL, or JDK JSSE (Java 9+). C-core (C++, Python, Ruby, PHP, Obj-C): bundled BoringSSL or system OpenSSL. grpc-js: Node's bundled OpenSSL. grpc-dotnet: Kestrel/HttpClient on SChannel (Windows) or OpenSSL (Linux). tonic: rustls.
- Require TLS 1.3 (`MinVersion: tls.VersionTLS13` in Go) on channels and listeners; use mTLS (`RequireAndVerifyClientCert`) for service-to-service.
- Every proxy (Envoy, NGINX, cloud LB, gRPC-Web proxy) starts a new TLS leg with its own settings.

## Post-quantum status

- C-core v1.83.0 release note: "Default to Post-Quantum Cryptography in TLS key exchange" (PR #42560). Per the PR: BoringSSL builds prefer `X25519MLKEM768`; OpenSSL 3+ builds follow OpenSSL (hybrid on 3.5+); OpenSSL < 3 stays classical.
- grpc-go: hybrid by default on Go 1.24+ only when the main module's `go.mod` `go` line is >= 1.24. grpc-js: Node 22.20.0+ (bundles OpenSSL 3.5.2). tonic/rustls 0.23 (aws-lc-rs): hybrid by default.
- grpc-java on JSSE: hybrid by default on JDK 27+ and 25.0.5+ (JEP 527). netty-tcnative (BoringSSL): hybrid by default with Netty 4.2, classical with 4.1 (gRFC A120). grpc-java 1.86.0 uses Netty 4.2.17.
- grpc-dotnet on Windows: SChannel hybrid groups off by default (see os plugin `windows-server` / `windows-client` skills).
- ALTS: Google Cloud documents ML-KEM in ALTS (cloud plugin GCP skills). Per-RPC JWTs: ML-DSA for JOSE is RFC 9964 (Proposed Standard, May 2026); library support [UNVERIFIED].

## Actions

1. Inventory every channel and its implementation/runtime version; upgrade C-core to 1.83+, Go to 1.24+ with matching `go.mod`, Node to 22.20+.
2. Remove insecure channels outside localhost; require TLS 1.3 and mTLS between services.
3. Delete classical-only curve pins (Go `CurvePreferences`, `jdk.tls.namedGroups`, `ecdhCurve`) or add `X25519MLKEM768` first.
4. Move grpc-java to a release on Netty 4.2 (netty-tcnative), or JSSE to JDK 27+ or 25.0.5+. Front older Java and Windows grpc-dotnet services with a PQ-capable proxy until they are upgraded or the SChannel hybrid groups are enabled.
5. Verify each hop with `openssl s_client -alpn h2 -tls1_3 -groups X25519MLKEM768` (see `pqc-security.md`).

## Verification gaps

- grpc.io does not state default or minimum TLS versions.
- The C-core default group list comes from the PR description; the release note is one line. Whether C-core exposes a public groups option: not stated.
- The first grpc-java release on Netty 4.2, and the first Node 24.x with OpenSSL 3.5: not confirmed.

## Sources

- https://grpc.io/docs/guides/auth/ (fetched 2026-12-05)
- https://github.com/grpc/grpc/releases/tag/v1.83.0 (fetched 2026-12-05)
- https://github.com/grpc/grpc/pull/42560 (fetched 2026-12-05)
- https://github.com/grpc/grpc-java/blob/master/SECURITY.md (fetched 2026-12-05)
- https://github.com/grpc/proposal/blob/master/A120-postquantum-cryptography.md (checked 2026-12-25)
- https://github.com/grpc/grpc-java/blob/v1.86.0/gradle/libs.versions.toml (checked 2026-12-25)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
- https://go.dev/doc/go1.24 (fetched 2026-12-04 by an earlier agent)
- https://openjdk.org/jeps/527 (fetched 2026-12-04 by an earlier agent)
- https://www.rfc-editor.org/info/rfc9964/ (fetched 2026-12-05)

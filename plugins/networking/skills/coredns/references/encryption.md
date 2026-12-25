# CoreDNS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running binary (`go version -m`). PQC detail: `pqc-security.md`.

## Storage encryption

- CoreDNS has no at-rest encryption of its own. It holds a Corefile, zone files (`file`/`auto`), `hosts` entries, TLS certificate/key files and `dnssec` signing key files as plain files.
- In Kubernetes these come from the `coredns` ConfigMap and mounted Secrets: protection is the cluster's etcd encryption at rest and RBAC (see the `kubernetes` skill). Mount TLS and DNSSEC private keys from Secrets, never from the ConfigMap.
- Cache contents live only in memory.

## Transport encryption

- **Without the `tls` plugin, nothing is encrypted**: plain DNS on UDP/TCP 53 is the default listener.
- **`tls CERT KEY [CA]`** turns on DoT (`tls://`), DoH (`https://`) and DNS-over-gRPC (`grpc://`) listeners. CoreDNS sets the **minimum TLS version to 1.2**; maximum version, TLS 1.2 cipher suites and key exchange use Go `crypto/tls` defaults, and there is no directive for curves/groups.
- **Client auth**: `client_auth` accepts `nocert` (default), `request`, `require`, `verify_if_given`, `require_and_verify`. Use `require_and_verify` with a CA for mTLS.
- **`keylog FILE`** exports TLS secrets; it is debugging-only and compromises every session it records.
- **Upstreams**: `forward . tls://<ip>` with `tls_servername` gives DoT; `https://` (DoH, 1.14.5+) and `quic://` (DoQ, 1.15.0+) also encrypt. Plain-IP upstreams are unencrypted. DoQ is TLS 1.3 only.
- **DoQ and DoH3** (`quic://`, `https3://`; DoH3 from 1.13.2) listeners use QUIC; their TLS follows Go via quic-go [UNVERIFIED].

## Post-quantum status

- No CoreDNS PQC statement. TLS listeners and DoT upstreams leave `CurvePreferences` nil, so Go defaults apply: hybrid `X25519MLKEM768` when built with Go 1.24+ and a go.mod `go` line >= 1.24 (else `GODEBUG=tlsmlkem=1`).
- CoreDNS 1.15.0 is built with Go 1.27.3 and declares `go 1.26.0`; for other releases and distro images, check the binary.
- `dnssec` plugin signing is classical only (no ML-DSA-44 algorithm 18). Details: `pqc-security.md`.

## Actions

1. Encrypt every leg that leaves the cluster: `forward . tls://...` with `tls_servername`, to PQ-capable upstreams.
2. Run `go version -m /coredns`; require go1.24+ and no `tlsmlkem=0`, or set `GODEBUG=tlsmlkem=1`.
3. For DoT/DoH listeners, use `client_auth require_and_verify` where clients are known, and never ship `keylog`.
4. Store TLS and DNSSEC keys in Kubernetes Secrets with etcd encryption at rest; rotate via Secret updates.
5. Keep `dnssec` keys ECDSA P-256 or ED25519.

## Verification gaps

- Not stated in CoreDNS docs: whether official images use the Go FIPS 140-3 module, TLS settings of the DoQ/DoH3 listeners.

## Sources

- https://coredns.io/plugins/tls/ (fetched 2026-12-05)
- https://github.com/coredns/coredns (source; located via GitHub code search 2026-12-04, not fetched)
- https://go.dev/doc/go1.24 (fetched 2026-12-04 by a sibling agent; reused)
- https://go.dev/doc/godebug (fetched 2026-12-04 by a sibling agent; reused)

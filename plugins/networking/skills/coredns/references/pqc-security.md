# CoreDNS Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

CoreDNS is a Go program. All of its TLS (DoT `tls://`, DoH `https://`, DoH3 `https3://`, DoQ `quic://`, gRPC `grpc://`, `forward` to `tls://` upstreams, the `kubernetes` plugin's API client, `etcd`) uses Go's `crypto/tls`. PQC key exchange is therefore decided by the **Go toolchain and go.mod `go` line the CoreDNS binary was built with**, not by any Corefile directive.

## Quantum exposure inventory

| Use of crypto | Corefile / component | Quantum risk | Urgency |
|---|---|---|---|
| DoT / DoH / DoQ / gRPC listeners | `tls://.:853`, `https://.:443`, `https3://.:443`, `quic://.:853`, `grpc://` + `tls` plugin | Harvest-now-decrypt-later (HNDL) of client queries | **Urgent** where exposed beyond the node/cluster |
| Encrypted forwarding | `forward . tls://9.9.9.9 { tls_servername ... }` | HNDL of the aggregated upstream leg | **Urgent** -- carries every pod's external lookups |
| Kubernetes API watch | `kubernetes` plugin (client-go) | HNDL of Service/Endpoint data; inherits cluster TLS | Medium; follows the cluster's Go/API-server versions |
| etcd backend | `etcd` plugin with TLS | HNDL of records | Medium |
| DNSSEC on-the-fly signing | `dnssec` plugin (key files) | Signature forgery later | Lower |
| Zone transfer | `transfer` plugin (plain AXFR) | No crypto; restrict by IP | n/a -- protect at network layer |
| Classic DNS on :53 inside the cluster | default server block | Unencrypted; no PQC question, but visible to any on-path observer | Use a service mesh or NetworkPolicy if needed |

## Vendor PQC status

- **No PQC statement found in CoreDNS documentation or release notes as of 2026-12-04.**
- CoreDNS's shared TLS helper leaves `tls.Config.CurvePreferences` **nil "to use Go defaults"** (CoreDNS test `plugin/pkg/tls/tls_test.go`), so Go's default group list applies.
- **Go 1.24+** `crypto/tls` enables hybrid `X25519MLKEM768` by default, **but only if the main module's go.mod `go` line is >= 1.24** (otherwise GODEBUG `tlsmlkem=0` is the default). Go 1.26 [UNVERIFIED for CoreDNS builds] continues this default.
- CoreDNS 1.15.0 is built with Go 1.27.3 (release notes) and declares `go 1.26.0` in go.mod, so the hybrid default is active; 1.14.7 was built with Go 1.26.6. For other releases and distro images, check the binary (below). Kubernetes 1.33+ control-plane components are PQ by default (see the `kubernetes` skill); the CoreDNS image shipped with the cluster is versioned separately.
- **DNSSEC**: the `dnssec` plugin signs with classical keys (RSA, ECDSA, ED25519 key files). The plugin supports no PQC algorithm. ML-DSA-44 DNSSEC (algorithm 18) exists elsewhere (BIND 9.21 development branch; see the `bind` and `dns` skills), not in CoreDNS.
- **FIPS**: Go 1.24+ has a native FIPS 140-3 module (`GOFIPS140`); whether a CoreDNS build uses it is a build decision [UNVERIFIED for official images].

## Configuration

There is no Corefile knob for groups. Make sure the binary is built so Go's PQ default is active:

```bash
# Custom build: go.mod must declare go >= 1.24
grep '^go ' go.mod                      # e.g. "go 1.24.0"
go build -o coredns
```

If you inherit an image whose go.mod is older, `GODEBUG=tlsmlkem=1` in the container environment re-enables the hybrid group [verify on your build]:

```yaml
# CoreDNS Deployment snippet
env:
  - name: GODEBUG
    value: "tlsmlkem=1"
```

Server and forwarder example (TLS 1.3 is Go's default maximum and the only version with ML-KEM groups):

```
tls://.:853 {
    tls /etc/coredns/tls.crt /etc/coredns/tls.key
    forward . tls://9.9.9.9 tls://149.112.112.112 {
        tls_servername dns.quad9.net
    }
    cache 30
}
```

Note: `tls_servername` only takes effect for `tls://` upstreams; with plain-IP upstreams the forward leg is unencrypted.

## Verification

```bash
go version -m /coredns | grep -E '^\s*go|GODEBUG|tlsmlkem'
#   "go1.24.x" or later, and no "DefaultGODEBUG=...tlsmlkem=0" line
kubectl -n kube-system exec deploy/coredns -- /coredns -version   # CoreDNS + Go version (if the image has no shell, copy the binary out)
openssl s_client -connect coredns.example.net:853 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null | grep -i group
# expect: Negotiated TLS1.3 group: X25519MLKEM768   (client needs OpenSSL 3.5+)
```

For the forward leg, capture on port 853 from the CoreDNS pod and check the ServerHello `key_share` group (X25519MLKEM768 = 0x11EC); the upstream resolver must support ML-KEM too.

## Interim hardening

- Encrypt any CoreDNS leg that leaves the cluster (`forward . tls://...`) and pick PQ-capable upstreams.
- Rebuild custom CoreDNS images with a current Go toolchain and `go` line >= 1.24; track the image the Kubernetes distro ships.
- Never expose `:53` or DoT listeners publicly without need; restrict `transfer` by IP.
- Keep `dnssec` keys ECDSA P-256 or ED25519 and short-lived; rotate via ConfigMap/Secret updates.
- Use a service mesh with PQ mTLS for in-cluster confidentiality if DNS privacy inside the cluster matters (see the `istio`/`linkerd` skills).

## Gaps and roadmap

- No CoreDNS-level PQC documentation or group configuration.
- DoQ/DoH3 use quic-go, which uses Go `crypto/tls`; PQ status follows Go [UNVERIFIED].
- No PQC DNSSEC in the `dnssec` plugin.

## Sources

- CoreDNS 1.15.0 release notes and go.mod: https://github.com/coredns/coredns/tree/v1.15.0 (fetched 2026-12-25)
- CoreDNS source, `plugin/pkg/tls/tls_test.go` ("want nil to use Go defaults") and `core/dnsserver/tlsconfig.go`, https://github.com/coredns/coredns (located via GitHub code search 2026-12-04, not fetched)
- Go 1.24 release notes: https://go.dev/doc/go1.24 (fetched 2026-12-04 by a sibling agent; reused)
- Go GODEBUG history (`tlsmlkem`): https://go.dev/doc/godebug (fetched 2026-12-04 by a sibling agent; reused)
- CoreDNS `tls` plugin (minimum TLS 1.2; max version, ciphers and key exchange use Go defaults; no curve option): https://coredns.io/plugins/tls/ (fetched 2026-12-05)
- NIST FIPS 203/204: https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (fetched 2026-12-04 by a sibling agent; reused)
- IETF draft-ietf-tls-ecdhe-mlkem: https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/ (fetched 2026-12-04 by a sibling agent; reused)

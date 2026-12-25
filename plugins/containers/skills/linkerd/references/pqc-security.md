# Linkerd: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Linkerd's data plane, linkerd2-proxy (Rust), handles all meshed TLS. Since 2.19 its core cryptographic module is `aws-lc` (previously `ring`), and PQ key exchange is on by default. The control plane components (identity, destination, proxy-injector) are Go, and the trust anchor and issuer certificates are classical ECDSA.

## Quantum exposure inventory

| Channel | Crypto | Risk | Priority |
|---|---|---|---|
| Meshed pod <-> pod mTLS (linkerd2-proxy, inbound/outbound) | TLS 1.3 key exchange + X.509 workload identity certs | Harvest-now-decrypt-later (HNDL) of east-west traffic | Urgent; covered by 2.19+ |
| Proxy -> identity (CSR) and destination (discovery) controllers | mTLS (proxy client side) | HNDL of discovery and identity data | Urgent; the docs state control-plane communication is meshed and mTLS'd [UNVERIFIED that PQ applies to the first CSR connection] |
| Multi-cluster gateway traffic (cross-cluster mTLS) | Proxy-to-gateway mTLS | HNDL over WAN | Urgent [UNVERIFIED coverage; it is proxy-to-proxy, so likely covered] |
| Ingress controller -> meshed pods | The ingress pod's own injected proxy handles the mesh hop. Client -> ingress TLS is the ingress controller's own stack | HNDL on the internet edge | Urgent; not decided by Linkerd |
| Trust anchor (default 1-year lifetime with the CLI) and issuer certificate | ECDSA signatures | Forgery once a CRQC exists | Medium; rotation discipline matters |
| Workload certs (24h, auto-rotated) | ECDSA | Short-lived | Low |
| Kubernetes API (control plane -> apiserver) | Go `crypto/tls` | See the `kubernetes` skill | Inherited |

## Vendor PQC status

- **Linkerd 2.19** (announced 2025-10-31): "modernized TLS stack that uses post-quantum key exchange algorithms by default". It adds the ML-KEM-768 key exchange and the AES_256_GCM cipher suite for "all communication between meshed pods". The proxy's core crypto module moved from `ring` to `aws-lc`.
- **Hybrid**: the Linkerd mTLS feature page (2-edge docs, fetched 2026-12-05) states TLS 1.3 with "Key exchange via hybrid ML-KEM-768 + X25519" and the `AES_128_GCM` cipher suite. The exact codepoint name (`X25519MLKEM768`) is not printed there.
- **Observability**: 2.19 exports the negotiated TLS cipher, key exchange, and signature algorithms in the standard proxy metrics.
- **Current**: 2.20 is the latest version as of 2026-12 (stable builds from vendors; open source ships edge releases).
- **Earlier versions (2.18 and below)**: classical key exchange only.
- **Signatures/certificates**: unchanged in 2.19; trust anchor and issuer remain ECDSA (P-256). No ML-DSA support was announced.
- **FIPS**: the open-source announcement does not discuss FIPS. Buoyant Enterprise for Linkerd 2.19 advertises FIPS 140-3 and post-quantum cryptography together [UNVERIFIED whether ML-KEM runs inside the FIPS-validated boundary or in FIPS mode].

## Configuration

- None required. Upgrading to 2.19+ enables PQ key exchange by default. The announcement names no PQC-specific setting.
- Upgrade order: CLI -> CRDs -> control plane -> **restart every meshed workload** so it gets a 2.19+ proxy (`kubectl rollout restart deploy -n <ns>`). Pods still running old proxies keep classical key exchange with their peers.
- Inherited from: linkerd2-proxy built on `aws-lc` (via rustls). There is no OpenSSL or Go dependency on the data path.

## Verification

```bash
linkerd version                        # client, control plane
linkerd check --proxy                  # every proxy at the control-plane version
kubectl get pods -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name}{"\t"}{.spec.initContainers[?(@.name=="linkerd-proxy")].image}{.spec.containers[?(@.name=="linkerd-proxy")].image}{"\n"}{end}' | sort -k2   # spot proxies older than 2.19

# Proxy metrics: supported cipher suites and key exchange groups
linkerd diagnostics proxy-metrics -n <ns> po/<pod> | grep rustls_info   # labels tls_suites, tls_kx_groups, tls_fips
```

`rustls_info` shows what the proxy offers, not what a connection negotiated; check the TLS labels on connection metrics for that [UNVERIFIED exact label names]. A packet capture between two meshed pods shows group `0x11ec` (X25519MLKEM768) in the ClientHello if the hybrid codepoint is used.

## Interim hardening (pre-2.19 or for links Linkerd does not cover)

- Upgrade to 2.19+. It is the only Linkerd PQC path.
- Automate trust-anchor and issuer rotation with cert-manager. Keep the issuer short-lived (for example 48h to 7 days) and the anchor at 1 year or less, so a future ML-DSA anchor can be introduced through the documented anchor-bundle rotation.
- Mesh the ingress controller, and use a PQC-capable ingress or cloud load balancer for client -> ingress TLS.
- Use `config.linkerd.io/opaque-ports` only where needed. Opaque traffic is still mTLS'd, but skip-ports bypass the mesh entirely and get no Linkerd TLS.

## Gaps and roadmap

- No PQ signatures (ML-DSA) for identity certificates [UNVERIFIED roadmap].
- Exact negotiated group name and control-plane link coverage are not documented [UNVERIFIED].
- PQ covers only proxy-to-proxy traffic. Skip-ports, non-meshed pods, and external clients are out of scope.

## Sources

- Linkerd proxy metrics reference (`rustls_info`): https://linkerd.io/2-edge/reference/proxy-metrics/
- Releases and versions: https://linkerd.io/releases/
- Linkerd blog, "Announcing Linkerd 2.19: Post-quantum cryptography": https://linkerd.io/2025/10/31/announcing-linkerd-2.19 (fetched 2026-12-05)
- Linkerd docs, "Automatic mTLS" (hybrid ML-KEM-768 + X25519, TLS 1.3): https://linkerd.io/2-edge/features/automatic-mtls/ (fetched 2026-12-05)
- Buoyant Enterprise for Linkerd 2.19.0 release notes: https://docs.buoyant.io/release-notes/buoyant-enterprise-linkerd/enterprise-2.19.0/ (listed; not fetched)
- Buoyant blog, "Linkerd Enterprise 2.19: ... post-quantum cryptography, supply chain security, FIPS 140-3 ...": https://buoyant.io/blog/linkerd-enterprise-2-19-windows-service-mesh-post-quantum-cryptography-supply-chain-security-fips-140-3-and-a-new-on-cluster-dashboard (listed; not fetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not re-fetched in this pass)

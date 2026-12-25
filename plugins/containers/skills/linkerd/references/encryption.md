# Linkerd Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. The mTLS feature page fetched is the `2-edge` docs; check the stable docs for your release.

## Storage encryption

- Linkerd stores no application data. Its secrets are Kubernetes objects: "The issuer certificate and private key are stored in a Kubernetes Secret"; the trust anchor certificate is distributed to proxies. At-rest protection is therefore the cluster's etcd encryption (see the `kubernetes` skill; KMS v2 recommended), or an external issuer (cert-manager with Vault/HSM) so the key never sits in etcd.
- Default lifetimes from `linkerd install`: trust anchor 365 days, issuer certificate and key one year, workload certificates 24 hours with automatic rotation.

## Transport encryption

- mTLS is automatic "for all TCP traffic between meshed pods". TLS 1.3. Key exchange "via hybrid ML-KEM-768 + X25519"; the feature page lists the `AES_128_GCM` cipher suite.
- Not covered: traffic to or from non-meshed pods (e.g. kubelet health checks) and skip-ported traffic, which bypasses the proxy.
- Known insecure default: "by default Linkerd will accept plaintext traffic from non-meshed sources". Use authorization policy to require meshed (mTLS) clients on sensitive servers.
- Proxy TLS: Rust proxy; 2.19 moved its core crypto module from `ring` to `aws-lc`. Control plane (identity, destination) is Go.

## Post-quantum status

- Linkerd 2.19+ (October 2025) uses ML-KEM-768 hybrid key exchange by default for all meshed pod-to-pod traffic, and adds the AES_256_GCM cipher suite. Cipher, key-exchange and signature algorithms are exported as standard proxy metrics; `rustls_info` lists the proxy's `tls_suites`, `tls_kx_groups` and `tls_fips`.
- Not documented: behavior with pre-2.19 peers, coverage of proxy-to-control-plane links, FIPS interplay. No ML-DSA certificates.
- Details: `pqc-security.md`.

## Actions

1. Run the control plane and every proxy on 2.19+ (latest is 2.20 as of 2026-12), then confirm the negotiated key exchange from proxy metrics.
2. Require mTLS for sensitive workloads with authorization policy; do not rely on the plaintext-accepting default.
3. Move the issuer key out of a plain Secret (cert-manager with an external CA or HSM) or ensure etcd encryption with KMS v2.
4. Automate trust-anchor and issuer rotation before the one-year expiry.

## Verification gaps

- Cipher suite: the 2-edge mTLS page names `AES_128_GCM` while the 2.19 announcement says AES_256_GCM support was added; which is preferred is not stated.
- Trust-anchor/issuer key algorithm not stated on the pages read.

## Sources

- https://linkerd.io/2-edge/features/automatic-mtls/ (fetched 2026-12-05)
- https://linkerd.io/2025/10/31/announcing-linkerd-2.19 (fetched 2026-12-05)
- https://linkerd.io/docs/tasks/automatically-rotating-control-plane-tls-credentials/ (located via search 2026-12-05, not fetched)
- https://linkerd.io/2-edge/tasks/generate-certificates/ (located via search 2026-12-05, not fetched)

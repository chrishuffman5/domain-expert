# Kubernetes: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Kubernetes has no PQC switch of its own. Every control-plane component (kube-apiserver, kubelet, kube-scheduler, kube-controller-manager, kube-proxy) and kubectl is a Go binary that uses Go's `crypto/tls`, so PQC behavior is decided by the **Go toolchain the binary was built with**. Kubernetes does not set `tls.Config.CurvePreferences`, so it gets whatever Go enables by default.

## Quantum exposure inventory

| Channel | Crypto | Quantum risk | Priority |
|---|---|---|---|
| kubectl / clients -> kube-apiserver (HTTPS, TLS 1.2/1.3) | ECDHE key exchange, X.509 server + client certs | Harvest-now-decrypt-later (HNDL) of Secrets, tokens, manifests in transit | Urgent: key exchange |
| kube-apiserver -> kubelet (logs, exec, port-forward) | mTLS | HNDL of exec sessions and logs | Urgent |
| kube-apiserver -> etcd (gRPC/TLS) and etcd peer replication | mTLS | HNDL of the full cluster state, including every Secret | Urgent, and lags (see etcd below) |
| kube-apiserver -> admission/conversion webhooks, aggregated APIs | TLS | HNDL of admitted objects | Urgent |
| Cluster CA, front-proxy CA, etcd CA, kubelet serving/client certs | RSA/ECDSA signatures | Forgery once a CRQC exists; long-lived CAs (kubeadm default 10 years) matter most | Medium |
| ServiceAccount token signing (`--service-account-signing-key-file`, JWT RS256/ES256) | RSA/ECDSA signatures | Token forgery later; tokens are short-lived (bound tokens) | Medium |
| Secrets at rest (EncryptionConfiguration: aescbc, aesgcm, secretbox, KMS v2) | Symmetric (AES) plus KMS key wrapping | Symmetric AES-256 is not materially weakened; the KMS plugin's own transport/wrapping is the exposure | Check the KMS provider |
| Image pulls by the container runtime | TLS to registries (containerd/CRI-O) | HNDL of private image content | See the `containerd` skill |

## Vendor PQC status

| Kubernetes | Go toolchain | Hybrid PQ key exchange (Go default) |
|---|---|---|
| v1.32 | Go 1.23 | `X25519Kyber768Draft00` (pre-standard draft Kyber) |
| v1.33 (April 2025) | Go 1.24 | `X25519MLKEM768` (standard ML-KEM, FIPS 203) |
| v1.34, v1.35 | Go 1.24 or later [UNVERIFIED exact minor per release; check `kubectl version -o yaml` `goVersion`] | `X25519MLKEM768` |

- Source: the Kubernetes blog "Post-Quantum Cryptography in Kubernetes" (2025-07-18) states v1.33 uses Go 1.24, that Go 1.24 enables `X25519MLKEM768` by default when `CurvePreferences` is nil, and that Kubernetes does not set it, so v1.33+ negotiates hybrid PQ TLS by default.
- **Version-skew downgrade**: Go 1.23 (draft Kyber) and Go 1.24 (ML-KEM) share no PQ group. A v1.32 API server with a v1.33 kubectl, or the reverse, **silently** falls back to classical `X25519`. No warning is logged.
- **ClientHello size**: an ML-KEM-768 key share is about 1.2 KB, pushing the ClientHello past one 1500-byte frame. Middleboxes, load balancers, and old TLS stacks that mishandle split ClientHellos cause connection failures.
- **Signatures/certificates**: no ML-DSA or SLH-DSA certificate support in Kubernetes. The blog notes the Go team targeted ML-DSA no earlier than Go 1.26; even with Go support, kubeadm, the certificates API signers, and ServiceAccount JWT signing have no ML-DSA option [UNVERIFIED for releases after the blog].
- **etcd**: Red Hat's OpenShift 4.20 PQC post states etcd stable branches were still built with Go 1.23, so etcd links were **not** PQC-protected and needed a Go upgrade first. Check your etcd's `etcd --version` Go version; etcd built with Go 1.24+ gets `X25519MLKEM768` by default [UNVERIFIED that every etcd release line has moved].
- **FIPS**: upstream Kubernetes ships no FIPS-validated build. Vendor FIPS builds (OpenShift, RKE2, EKS/AKS/GKE FIPS node images) use different crypto modules and may not offer ML-KEM. See each distro skill.
- **Roadmap**: no Kubernetes KEP for PQC signatures was found as of 2026-12-04 [UNVERIFIED].

## Configuration

There is no Kubernetes flag that names a curve or group. You control PQC through:

1. **Build/version**: run Kubernetes v1.33+ and etcd built with Go 1.24+ on every component. Upgrade kubectl and every client (controllers, operators, CI tools, client-go apps) to a Go 1.24+ build.
2. **TLS version**: hybrid groups exist only in TLS 1.3. Do not pin TLS 1.2:
   ```
   kube-apiserver --tls-min-version=VersionTLS13
   kubelet        --tls-min-version=VersionTLS13   # or tlsMinVersion: VersionTLS13 in KubeletConfiguration
   etcd           --tls-min-version=TLS1.3
   ```
   Raise the minimum only after confirming every client (webhooks, metrics scrapers, legacy tools) supports TLS 1.3. `--tls-cipher-suites` applies only to TLS 1.2 and has no effect on TLS 1.3 key exchange.
3. **Go runtime knob (custom builds only)**: Go's `GODEBUG=tlsmlkem=0` disables ML-KEM and leaves classical curves (documented by Mirantis for its Go-based runtime). Never set it on Kubernetes components unless you are working around a broken middlebox, and remove it after.
4. **Secrets at rest**: prefer KMS v2 with a provider whose transport and key wrapping are PQC-capable (cloud KMS endpoints with hybrid TLS; see the security plugin's KMS and `pki` skills). Use `aesgcm`/`aescbc` with 32-byte keys if you encrypt locally.
5. **Front doors**: if clients reach the API through a cloud load balancer or reverse proxy that terminates TLS, that hop decides PQC. Configure its TLS policy for hybrid ML-KEM, or use TCP passthrough so the API server negotiates directly.

## Verification

```bash
# Go version of every component (PQC needs Go 1.24+)
kubectl version -o yaml | grep -i goVersion
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.nodeInfo.kubeletVersion}{"\n"}{end}'
etcd --version          # prints "Go Version"

# Negotiated group against the API server (OpenSSL 3.5+ client)
kubectl config view --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d > ca.crt
openssl s_client -connect <apiserver>:6443 -CAfile ca.crt -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i 'group'
# Expect: "Negotiated TLS1.3 group: X25519MLKEM768"

# Kubelet (10250) and etcd (2379) need client certs; reuse the apiserver client certs on a control-plane node:
openssl s_client -connect <node>:10250 -tls1_3 -groups X25519MLKEM768 \
  -cert /etc/kubernetes/pki/apiserver-kubelet-client.crt -key /etc/kubernetes/pki/apiserver-kubelet-client.key </dev/null 2>&1 | grep -i group
openssl s_client -connect 127.0.0.1:2379 -tls1_3 -groups X25519MLKEM768 \
  -cert /etc/kubernetes/pki/apiserver-etcd-client.crt -key /etc/kubernetes/pki/apiserver-etcd-client.key \
  -CAfile /etc/kubernetes/pki/etcd/ca.crt </dev/null 2>&1 | grep -i group
```

A handshake failure with `-groups X25519MLKEM768` alone means that endpoint has no ML-KEM support. Packet capture (Wireshark `tls.handshake.extensions_supported_group == 0x11ec`) confirms what real clients offer.

## Interim hardening (where PQC is not yet available)

- Treat etcd traffic as the highest-value HNDL target: keep etcd on a private network or loopback, encrypt Secrets at rest (KMS v2), so a captured etcd stream holds ciphertext.
- Enforce TLS 1.3 everywhere you can; it removes non-forward-secret options and is the only path to hybrid groups.
- Shorten certificate lifetimes and automate rotation (kubelet `rotateCertificates: true`, `serverTLSBootstrap: true`, `kubeadm certs renew`). Plan a CA rotation runbook now; replacing the cluster CA is the long pole for a future ML-DSA migration.
- Use bound, short-lived ServiceAccount tokens (default `TokenRequest`), never legacy long-lived token Secrets.
- Keep the Go version uniform across control plane, nodes, and clients to avoid silent classical fallback.
- Inventory every TLS endpoint (webhooks, aggregated APIs, ingress, metrics) and which library terminates it.

## Gaps and roadmap

- No ML-DSA/SLH-DSA certificates or ServiceAccount JWT algorithms in Kubernetes [UNVERIFIED for 1.35+].
- No per-component curve configuration flag; Go defaults only.
- etcd PQC depends on its Go toolchain upgrade.
- No warning or metric reports classical fallback; you must measure it.

## Sources

- Kubernetes blog, "Post-Quantum Cryptography in Kubernetes": https://www.kubernetes.dev/blog/2025/07/18/pqc-in-k8s/ (fetched 2026-12-04)
- Red Hat blog, "A deeper look at post-quantum cryptography support in Red Hat OpenShift 4.20 control plane" (etcd Go 1.23 note): https://www.redhat.com/en/blog/deeper-look-post-quantum-cryptography-support-red-hat-openshift-420-control-plane (fetched 2026-12-04)
- Mirantis MCR 29 docs, Post-Quantum Cryptography (Go `GODEBUG=tlsmlkem=0`): https://docs.mirantis.com/mcr/29/security/post-quantum-cryptography.html (fetched 2026-12-04)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not re-fetched in this pass)
- NIST IR 8547 (transition timeline): https://csrc.nist.gov/pubs/ir/8547/ipd (standard; not re-fetched in this pass)

# Rancher / RKE2 / K3s: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Rancher Manager, RKE2, K3s, the Rancher agents, and Fleet are all Go programs. Their TLS, and the Kubernetes components they embed (kube-apiserver, kubelet, etcd, containerd), use Go `crypto/tls`, so PQ key exchange follows the **Go toolchain of each build**. RKE2's FIPS story changes that picture, because its FIPS builds use a validated Go crypto module (see Vendor PQC status).

## Quantum exposure inventory

| Channel | Crypto | Risk | Priority |
|---|---|---|---|
| Browser/CLI -> Rancher server UI/API (ingress or LB in front) | TLS at ingress-nginx, Traefik, or the cloud LB | Harvest-now-decrypt-later (HNDL) of admin tokens, kubeconfigs | Urgent: decided by the ingress |
| Rancher agent (cattle-cluster-agent, node agent) -> Rancher server WebSocket tunnel | Go TLS | HNDL of every proxied kubectl/API call to downstream clusters | Urgent |
| Rancher -> downstream kube-apiserver through the tunnel; authorized cluster endpoint (ACE) | Go TLS | HNDL | Urgent |
| RKE2/K3s supervisor (9345/6443), apiserver, kubelet, etcd peer/client | Go TLS mTLS | HNDL of cluster state and Secrets | Urgent |
| Fleet agent -> Git/Helm/OCI sources, Fleet controller | Go TLS; SSH for Git | HNDL of manifests and credentials | Urgent |
| RKE2/K3s self-generated CAs (default 10-year CAs, 1-year leaf certs auto-rotated), Rancher's self-signed CA (or cert-manager/Let's Encrypt) | ECDSA/RSA signatures | Forgery later; long-lived CAs | Medium |
| Etcd snapshots to S3 | TLS to S3; snapshot contents unencrypted unless Secrets encryption is on | HNDL of backups | Urgent |

## Vendor PQC status

- No SUSE/Rancher PQC statement or roadmap was found in vendor documentation as of 2026-12-04 [UNVERIFIED absence; vendor pages could not be re-fetched in this pass].
- **Inherited non-FIPS behavior**: Kubernetes v1.33+ is built with Go 1.24, which enables `X25519MLKEM768` by default because Kubernetes leaves `CurvePreferences` unset. RKE2/K3s v1.33+ releases embed these components. That RKE2/K3s use the same Go major for their supervisor and agents is [UNVERIFIED].
- **etcd**: etcd stable branches were reported still on Go 1.23 (no ML-KEM) in late 2025 [UNVERIFIED in a SUSE or etcd source]. Check the etcd Go version in your RKE2/K3s release.
- **RKE2 FIPS mode**: RKE2's FIPS 140-2 claim rests on Go that "replaces the standard Go crypto libraries with the FIPS validated BoringCrypto module" (NIST certificate 4407, per docs.rke2.io, fetched 2026-12-05); the page does not mention TLS curves or ML-KEM. That module's validated algorithms predate ML-KEM, so expect **no hybrid ML-KEM on FIPS-mode RKE2** until SUSE ships a module and policy that allow it [UNVERIFIED].
- **Signatures**: no ML-DSA certificates for Rancher, RKE2, or K3s CAs.

## Configuration

- No Rancher/RKE2/K3s option selects TLS groups. Use v1.33+ RKE2/K3s for downstream and local clusters, and a current Rancher release on a v1.33+ cluster.
- Enforce TLS 1.3 where clients allow it. In RKE2 `config.yaml`, pass component args:
  ```yaml
  kube-apiserver-arg:
    - "tls-min-version=VersionTLS13"
  kubelet-arg:
    - "tls-min-version=VersionTLS13"
  ```
  Validate that every integration (monitoring scrapers, webhooks, the Rancher agent) still connects before rolling out.
- Rancher UI/API ingress: PQC is decided by the ingress controller or LB. Use one with OpenSSL 3.5+ (or a cloud LB with a hybrid ML-KEM TLS policy), and set TLS 1.3 in its config.
- Enable Secrets encryption (`secrets-encryption: true` in RKE2, the default in recent releases [UNVERIFIED]), so etcd traffic and snapshots carry ciphertext.

## Verification

```bash
rke2 --version; k3s --version                 # prints the go version of the build
kubectl version -o yaml | grep -i goVersion
openssl s_client -connect <node>:6443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group     # OpenSSL 3.5+
openssl s_client -connect <node>:9345 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group     # RKE2 supervisor
openssl s_client -connect rancher.example.com:443 -servername rancher.example.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
```

If the `-groups X25519MLKEM768` handshake fails while `-groups X25519` succeeds, that endpoint has no ML-KEM.

## Interim hardening

- Restrict Rancher server ingress to admin networks. Use short-lived Rancher API tokens (token TTL settings) and short kubeconfig token lifetimes.
- Prefer authorized cluster endpoints over long tunnel chains only if the ACE path is PQC-capable. Otherwise keep traffic on private networks.
- Rotate RKE2/K3s CAs on a schedule (`rke2 certificate rotate-ca` / `k3s certificate rotate-ca`), and rehearse it so a future ML-DSA CA swap is routine.
- Encrypt etcd snapshots at rest in S3 with SSE-KMS.

## Gaps and roadmap

- No vendor PQC documentation for Rancher, RKE2, K3s, or Fleet [UNVERIFIED absence].
- FIPS-mode RKE2 and ML-KEM are likely mutually exclusive today [UNVERIFIED].
- etcd PQC depends on upstream etcd's Go upgrade.

## Sources

- Kubernetes blog, "Post-Quantum Cryptography in Kubernetes": https://www.kubernetes.dev/blog/2025/07/18/pqc-in-k8s/ (fetched 2026-12-04)
- RKE2 docs, FIPS 140-2 enablement: https://docs.rke2.io/security/fips_support (fetched 2026-12-05)
- RKE2 docs, Secrets Encryption: https://docs.rke2.io/security/secrets_encryption (fetched 2026-12-05)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not re-fetched in this pass)

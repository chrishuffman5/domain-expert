# GKE Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running cluster version. Upstream Kubernetes encryption mechanics (EncryptionConfiguration, KMS v2): see the `kubernetes` skill.

## Storage encryption

- **Default**: customer content is encrypted at the file-system layer by default, including the infrastructure hosting the etcd- or Spanner-based cluster state database.
- **Application-layer secrets encryption**: Secrets are additionally envelope-encrypted with a Cloud KMS key you own before storage.
- **Control plane authority**: encrypt etcd and control plane boot disks with your own Cloud KMS keys, and rotate those keys.
- **Node boot disks / persistent disks**: Google-default encryption; CMEK is a separate option (not on the pages read, see gaps).
- **Cloud KMS** has GA ML-KEM, ML-DSA and SLH-DSA key types (repo-wide verified fact).

## Transport encryption

- **Node <-> API server**: TLS. Each cluster has its own root CA (keys managed by an internal Google service) and a separate CA for the etcd API.
- **etcd peers**: on regional clusters, traffic on port 2380 uses mutual TLS.
- **Credential rotation** rotates the cluster CA, TLS certificates and the API server IP.
- **Google network**: VM-to-VM traffic in VPC and peered VPC networks is encrypted on internal IPs. Traffic over external IPs is not encrypted automatically; you must configure it.
- **ALTS** (Google internal service-to-service): hybrid key exchange that includes ML-KEM; records default to AES-128-GCM (BoringSSL or PSP).
- **Workload mTLS**: Google recommends Cloud Service Mesh for GKE workloads.
- **Load balancers** (GKE Gateway/Ingress): Application/proxy LBs offer `X25519MLKEM768` by default since October 2026; an SSL policy with `post-quantum-key-exchange: DEFERRED` turns it off until October 2027 (repo-wide verified fact).
- **Upstream components**: Kubernetes 1.33 was built with Go 1.24.0 and its `go.mod` sets `go 1.24.0` / `godebug default=go1.24`, so they offer hybrid `X25519MLKEM768` by default.

## Post-quantum status

- `*.googleapis.com`, Google LBs and ALTS use hybrid ML-KEM. The GKE control plane security page does not mention PQC, so the cluster API endpoint has no documented PQ status: measure it.
- **Binary Authorization** PKIX attestors accept `ML_DSA_65` ("ML-DSA-65 Post-Quantum Cryptography signature algorithm") per the v1 API `SignatureAlgorithm` enum.
- See the SKILL.md PQC section for roadmap items (GKE service mesh PQC).

## Actions

1. Test the cluster endpoint with `openssl s_client -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+) and keep gcloud/kubectl current.
2. Audit SSL policies on GKE Gateway/Ingress LBs for `DEFERRED` post-quantum key exchange.
3. Enable application-layer secrets encryption; for regulated clusters, use control plane authority CMEK for etcd and boot disks.
4. Plan Binary Authorization attestors with ML-DSA-65 Cloud KMS keys once your signing tooling produces them.
5. Use internal IPs or Cloud Service Mesh mTLS for cross-cluster traffic; external-IP paths are not auto-encrypted.

## Verification gaps

- GKE API endpoint TLS versions and PQ behavior: not stated in GKE docs as of 2026-12-05.
- Node boot disk CMEK and Confidential GKE Nodes: not read in this pass.

## Sources

- https://docs.cloud.google.com/kubernetes-engine/docs/concepts/control-plane-security (fetched 2026-12-05)
- https://docs.cloud.google.com/kubernetes-engine/docs/how-to/encrypting-secrets (located via search 2026-12-05, not fetched)
- https://docs.cloud.google.com/kubernetes-engine/docs/how-to/encrypt-etcd-control-plane-disks (located via search 2026-12-05, not fetched)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (fetched 2026-12-05)
- https://docs.cloud.google.com/python/docs/reference/binaryauthorization/latest/google.cloud.binaryauthorization_v1.types.PkixPublicKey.SignatureAlgorithm (fetched 2026-12-05)
- https://github.com/kubernetes/kubernetes/blob/master/CHANGELOG/CHANGELOG-1.33.md ("Kubernetes is now built with go 1.24.0"; fetched 2026-12-05)
- https://github.com/kubernetes/kubernetes/blob/release-1.33/go.mod (`go 1.24.0`, `godebug default=go1.24`; fetched 2026-12-05)

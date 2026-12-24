# EKS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running cluster version. Upstream Kubernetes encryption mechanics (EncryptionConfiguration, KMS v2): see the `kubernetes` skill.

## Storage encryption

- **Default envelope encryption** (EKS 1.28+): all Kubernetes API data (Secrets, ConfigMaps, everything in etcd) is encrypted, not only Secrets. It does not cover node data or EBS volumes.
- **Mechanism**: KMS v2 (Kubernetes KMS provider v2). The API server asks KMS to encrypt a DEK seed at startup and on KEK rotation. Single-use DEKs are derived from the cached seed with a KDF, one per resource written to etcd. Plaintext exists only in kube-apiserver memory on the Nitro system.
- **KEK**: an AWS owned key by default (no cost, no permissions needed). Optionally a customer managed KMS key; a CMK already set for Secrets encryption becomes the KEK for all API data. `EncryptionConfig.resources` is deprecated; if set it must be `["secrets"]`.
- **CMK failure modes**: disabling the key degrades the cluster (`KMS_KEY_DISABLED`). Deleting it (`KMS_KEY_NOT_FOUND`, `KMS_GRANT_REVOKED`) may be unrecoverable.
- **Nodes**: EBS volume and instance-store encryption are configured on the node group / launch template / Karpenter `EC2NodeClass`, not by EKS envelope encryption.

## Transport encryption

- **API endpoint**: TLS (public, private, or both). TLS versions and front-end stack are not stated on the pages read.
- **Upstream components**: Kubernetes 1.33 was built with Go 1.24.0 and its `go.mod` sets `go 1.24.0` / `godebug default=go1.24`, so kubelet, kubectl and controllers built from it offer hybrid `X25519MLKEM768` by default.
- **AWS service endpoints used by pods** (ECR, STS, KMS, Secrets Manager): hybrid PQ only when the SDK/CLI offers it. ECR control-plane endpoints launched hybrid PQ key exchange in commercial and GovCloud Regions.
- **Load balancers** (AWS Load Balancer Controller): ALB and NLB listeners offer PQ-preferring TLS policies, opt-in per listener. Classic Load Balancer: "No PQC plan".

## Post-quantum status

- AWS's PQ readiness page (updated 2026-11-24) does not list EKS, so the managed API endpoint has no documented PQ status. Measure it.
- ECR control plane: hybrid PQ available. ALB/NLB: opt-in `ELBSecurityPolicy-TLS13-*-PQ-*` policies. CLB: none planned.
- KMS (the envelope KEK service) accepts hybrid ML-KEM TLS and offers ML-DSA keys (repo-wide verified fact). ML-DSA certificates are not supported for cluster PKI.

## Actions

1. Run EKS 1.33+ with Go 1.24+ kubectl, controllers and add-ons, then test the endpoint with `openssl s_client -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+).
2. Set a PQ TLS policy on every ALB/NLB listener (`alb.ingress.kubernetes.io/ssl-policy` or the NLB service annotation). Migrate off CLB.
3. Use a customer managed KMS key as the envelope KEK where you need key control, and alarm on key disable/delete.
4. Update AWS SDKs/CLI in pods and on admin hosts to PQ-capable versions (see the AWS SDK PQ TLS page).
5. Encrypt node EBS volumes with a CMK in launch templates or `EC2NodeClass`.

## Verification gaps

- EKS API endpoint TLS versions and PQ behavior: not stated in EKS docs or the AWS PQ readiness page as of 2026-12-05.
- The cipher used for DEK encryption is not named on the envelope encryption page.

## Sources

- https://docs.aws.amazon.com/eks/latest/userguide/envelope-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/eks/latest/userguide/enable-kms.html (located via search 2026-12-05, not fetched)
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/ (fetched 2026-12-05)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (repo-wide verified 2026-12-04; not re-fetched)
- https://github.com/kubernetes/kubernetes/blob/master/CHANGELOG/CHANGELOG-1.33.md ("Kubernetes is now built with go 1.24.0"; fetched 2026-12-05)
- https://github.com/kubernetes/kubernetes/blob/release-1.33/go.mod (`go 1.24.0`, `godebug default=go1.24`; fetched 2026-12-05)

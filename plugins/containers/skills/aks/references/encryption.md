# AKS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running cluster version. Upstream Kubernetes encryption mechanics (EncryptionConfiguration, KMS v2): see the `kubernetes` skill.

## Storage encryption

- **etcd (Secrets)**: always encrypted at rest by Azure platform encryption (Azure Storage, 256-bit AES). This layer is on by default and needs no setup.
- **KMS provider (envelope layer; optional below 1.37)**: new clusters on 1.37+ enable platform-managed keys by default unless infrastructure encryption is explicitly configured (AKS release notes v20261025). With KMS, secrets are encrypted before they reach etcd. A DEK encrypts each secret, and a KEK in Azure Key Vault wraps the DEK.
  - **New KMS experience** (Kubernetes 1.33+, managed-identity clusters only): platform-managed keys (AKS creates and rotates them, no Key Vault) or customer-managed keys (your Key Vault, your rotation; public or private vault via the trusted-services firewall exception; Private Link is not supported yet).
  - Once enabled, it cannot be disabled. Deleting the key or vault makes secrets unrecoverable.
  - The older flow is documented as "legacy" (`use-kms-etcd-encryption`).
- **Node disks**: Azure Managed Disks are encrypted at rest automatically. Customer-managed disk keys and host-based encryption are not covered on the pages read (see gaps).
- **Secrets on nodes**: mounted Secrets live in `tmpfs` and are removed when the last pod using them on that node is deleted.
- **Confidential Containers (preview)**: SEV-SNP memory encryption for container memory.

## Transport encryption

- **API server**: TLS endpoint; default NSG rules allow TLS traffic to it. TLS versions and the front-end TLS stack are not stated on the pages read.
- **kubelet**: Node authorization (on by default in AKS 1.24+) limits kubelet API requests. Kubernetes 1.33 was built with Go 1.24.0 and its `go.mod` sets `go 1.24.0` / `godebug default=go1.24`, so upstream components offer hybrid `X25519MLKEM768` by default.
- **Ingress**: Application Gateway, Azure Front Door, or an in-cluster ingress terminates client TLS; each decides its own groups.
- **FIPS node pools** (`--enable-fips-image` on `az aks create` / `az aks nodepool add` / `update`): disabled by default on Linux (Ubuntu 20.04/22.04, Azure Linux 3.0, Azure Container Linux on 1.34+). Enabled by default on Windows Server 2022, and enabled and not removable on Windows Server 2025. Updating a Linux pool reimages it.

## Post-quantum status

- Microsoft publishes no AKS-specific PQC statement as of 2026-12-05. Upstream Kubernetes 1.33+ Go builds default to hybrid ML-KEM, but the managed API front end decides what is negotiated: measure it.
- The AKS FIPS page does not mention ML-KEM or TLS groups. Windows nodes use SChannel, whose ML-KEM groups are off by default (Microsoft Learn: TLS supported groups in Windows 11 24H2 and later).
- ML-DSA certificates are not supported for cluster PKI. Key Vault has no PQC key types (repo-wide verified fact).

## Actions

1. Run AKS 1.33+ and current kubectl/kubelogin, then test the API FQDN with `openssl s_client -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+).
2. Enable the new KMS experience with customer-managed keys for regulated workloads, and protect the Key Vault from deletion (soft delete, purge protection).
3. Test each ingress hop separately. Azure Front Door Standard/Premium offers hybrid ML-KEM on the client leg; Application Gateway documents none (repo-wide verified facts).
4. Do not assume FIPS node pools or Windows nodes negotiate ML-KEM. Test them.

## Verification gaps

- Not stated on the pages read: API server TLS versions, customer-managed keys for node OS disks, host-based encryption, and the cipher of the KMS layer.
- FIPS node pool crypto module and its PQC support: not stated in the AKS FIPS doc as of 2026-12-05 [UNVERIFIED].

## Sources

- https://learn.microsoft.com/en-us/azure/aks/kms-data-encryption-concepts (fetched 2026-12-05)
- https://github.com/Azure/AKS/blob/master/CHANGELOG.md (release v20261025; read 2026-12-25)
- https://learn.microsoft.com/en-us/azure/aks/concepts-security (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/aks/enable-fips-nodes (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/aks/use-kms-etcd-encryption (legacy KMS; located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (repo-wide verified 2026-12-05; not re-fetched)
- https://github.com/kubernetes/kubernetes/blob/master/CHANGELOG/CHANGELOG-1.33.md ("Kubernetes is now built with go 1.24.0"; fetched 2026-12-05)
- https://github.com/kubernetes/kubernetes/blob/release-1.33/go.mod (`go 1.24.0`, `godebug default=go1.24`; fetched 2026-12-05)

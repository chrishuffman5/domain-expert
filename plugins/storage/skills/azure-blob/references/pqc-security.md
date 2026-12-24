# Azure Blob Storage: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass. The Azure-wide facts below were verified by sibling research passes on 2026-12-04. No Azure Storage page about PQC was checked.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Client to `*.blob.core.windows.net` / `*.dfs.core.windows.net` | TLS key exchange | Harvest-now-decrypt-later (HNDL) on blob contents, SAS tokens, and customer-provided keys | Urgent |
| Customer-provided keys (CPK, `x-ms-encryption-key` header) | None of its own. The AES-256 key is protected only by TLS | HNDL exposes the data key | High |
| Encryption at rest (Microsoft-managed or CMK) | AES-256 | Not quantum-vulnerable | None |
| CMK in Key Vault / Managed HSM (key wrapping of the account encryption key) | RSA key wrap (Key Vault keys are RSA/EC) | Wrapping happens inside Azure. A captured wrapped key would need the RSA private key, which never leaves the HSM. This is lower risk than transport | Medium |
| Microsoft Entra ID tokens, user delegation SAS | RSA-signed JWTs (Entra), HMAC-SHA256 (SAS) | Entra token forgery is possible later. SAS uses HMAC and is not exposed | Low |
| Object replication, GRS/GZRS geo-replication | Azure-internal transport | Microsoft-managed [UNVERIFIED] | Unknown |
| Azure Front Door in front of Blob static website/origin | Client-leg TLS | Front Door Standard/Premium offers hybrid ML-KEM by default on the client leg (sibling verification) | Covered if used |

## Vendor PQC status

- **Storage endpoints:** Azure Storage supports TLS 1.3, and clients "automatically negotiate to use TLS 1.3 if available" (https://learn.microsoft.com/en-us/azure/storage/common/transport-layer-security-configure-minimum-version, fetched 2026-12-05). No PQC statement was found in Azure Storage documentation or the Microsoft post-quantum tech blog as of 2026-12-05. Assume classical ECDHE until a handshake test shows otherwise.
- **Key Vault / Managed HSM:** no PQC key types (sibling verification 2026-12-04). CMK wrapping stays RSA.
- **Front Door:** hybrid ML-KEM by default on the client leg for Standard/Premium. App Gateway has no documented PQ support.
- **Windows clients (SChannel):** hybrid groups (`x25519_mlkem768` and others) arrived in 2026 Windows updates and are **off by default**. On Windows, .NET (which uses SChannel) offers them only when enabled. AzCopy is a Go program and uses Go `crypto/tls`, not SChannel, on every OS. CNG ML-KEM/ML-DSA reached GA in November 2025 with KB5068861 (https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c).
- **Linux/macOS clients:** PQ is decided by the client's TLS library. OpenSSL 3.5+ (Python SDK, az CLI on Linux, curl) offers `X25519MLKEM768` by default. Go 1.24+ offers `X25519MLKEM768` by default when the module's go.mod `go` line is 1.24 or later. AzCopy's go.mod declares `go 1.25.11` (https://github.com/Azure/azure-storage-azcopy/blob/main/go.mod, checked 2026-12-05), so current AzCopy builds offer the hybrid group. On Linux, .NET uses OpenSSL.
- Microsoft's Quantum Safe Program goal is 2029 (sibling verification).

## Configuration

No storage-account setting selects key-exchange groups. The only server-side setting is `minimumTlsVersion`:

```bash
az storage account update -n <acct> -g <rg> --min-tls-version TLS1_2 --https-only true
az storage account show -n <acct> --query "{tls:minimumTlsVersion,https:enableHttpsTrafficOnly}"
```

Azure Storage "doesn't currently support enforcing TLS 1.3 as the minimum TLS version" (https://learn.microsoft.com/en-us/azure/storage/common/transport-layer-security-configure-minimum-version, fetched 2026-12-05). Never script `TLS1_3` as a minimum. Hybrid ML-KEM requires TLS 1.3 on both ends. Storage accounts cannot block specific cipher suites.

To enable hybrid groups on Windows clients, follow the Microsoft "TLS supported groups" page (Sources) for the 2026 update that adds `X25519_MLKEM768`. Test before you roll it out widely.

## Verification

```bash
openssl s_client -connect <acct>.blob.core.windows.net:443 \
  -servername <acct>.blob.core.windows.net -groups X25519MLKEM768 -brief </dev/null
# "Negotiated TLS1.3 group: X25519MLKEM768" = endpoint supports hybrid PQ.
# Handshake failure = endpoint did not accept the hybrid group (classical only).
```

Storage resource logs (`StorageBlobLogs`) record `TlsVersion`. The TLS docs mention no cipher or key-exchange field (fetched 2026-12-05). Use the client-side test above, or a packet capture of ServerHello `key_share` (group 0x11EC).

## Interim hardening

- Replace customer-provided keys (CPK) with CMK or encryption scopes, so data keys never cross the wire.
- Enforce HTTPS-only and the highest `minimumTlsVersion` that your clients support. Use private endpoints to reduce exposure on the public path.
- For blobs that must stay confidential for 10+ years, encrypt them client-side with AES-256 (Azure Storage client-side encryption v2 uses AES-GCM) before upload.
- Serve public or static content through Front Door Standard/Premium to get hybrid ML-KEM on the client leg.
- Prefer user-delegation SAS (HMAC, short-lived) over long-lived account keys. Rotate keys.

## Gaps and roadmap

- No PQC statement found in Azure Storage documentation as of 2026-12-05.
- TLS 1.3 cannot be enforced as the minimum version on storage accounts.
- Key Vault has no PQC key types, so CMK wrapping stays RSA.
- Geo-replication internal transport is not documented here [UNVERIFIED].

## Sources

- Microsoft Learn, TLS supported groups (SChannel hybrid ML-KEM, off by default): https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (replaces the old .../tls-supported-groups URL, 404 on 2026-12-05; confirmed working by the orchestrator 2026-12-05, not refetched here)
- Azure Front Door hybrid ML-KEM, Key Vault without PQC key types, Quantum Safe Program 2029: sibling verification 2026-12-04, per the batch spec (not refetched)
- Microsoft Learn, Enforce a minimum required version of TLS (Azure Storage TLS 1.3, `TlsVersion` log field): https://learn.microsoft.com/en-us/azure/storage/common/transport-layer-security-configure-minimum-version (fetched 2026-12-05)
- AzCopy go.mod (`go 1.25.11`): https://github.com/Azure/azure-storage-azcopy/blob/main/go.mod (checked 2026-12-05)
- Go 1.24 release notes (X25519MLKEM768 default): https://go.dev/doc/go1.24 (not fetched in this pass)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)

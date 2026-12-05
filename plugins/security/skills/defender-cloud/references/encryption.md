# Microsoft Defender for Cloud Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant. Defender for Cloud is SaaS: you control where its data lands (workspace, region, keys), not the service's own crypto.

## Storage encryption

- **Collected machine data** goes to a workspace you choose; by default the nearest workspace geography (US, Europe, UK, Asia Pacific, India, Japan, China, Australia). Data is tagged per organization and kept logically separate at every layer.
- **Log Analytics workspaces:** all data and saved queries are encrypted at rest with Microsoft-managed keys, the same way Azure Storage encryption works.
  - **Customer-managed keys** only on **dedicated clusters** (commitment tier of at least 100 GB/day). The key lives in Azure Key Vault or Managed HSM in the same region and tenant, with soft delete and purge protection enabled.
  - **Double encryption** (infrastructure level, two algorithms and keys) is automatic for clusters created since October 2020 in supported regions. You cannot change it after cluster creation; check `isDoubleEncryptionEnabled`.
- **Service-held data:** cloud security graph data is retained 14 days (calculated attack paths may be kept 14 more). AI threat protection stores prompts and responses for 30 days. Defender for Storage malware scanning keeps artifacts in the resource's region.
- **Defender XDR sharing:** data shared with Defender XDR is stored under Microsoft 365 data handling (see `defender-endpoint` for XDR geography and retention).
- Microsoft does not state the at-rest algorithm or a CMK option for the service's own stores (security graph, recommendations, Resource Graph) on the data security page.

## Transport encryption

- The Defender for Cloud data security page does not describe transport encryption.
- **Defender for Servers** uses the MDE sensor: TLS is inherited from the OS stack (SChannel on Windows), and `*.endpoint.security.microsoft.com` must be excluded from TLS inspection. See `defender-endpoint`.
- **Azure Arc** connects non-Azure machines (`azcmagent`); its TLS requirements are not covered here (see the `azure` skill in the cloud-platforms plugin).
- **Multicloud connectors** (AWS, GCP) read cloud APIs over each provider's TLS endpoints.

## Post-quantum status

- No PQC recommendation, standard or crypto inventory in Defender for Cloud as of 2026-12-05.
- Windows SChannel ML-KEM hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are TLS 1.3 only and disabled by default; Server 2025 needs build 29550+ (Learn, fetched 2026-12-05).
- Azure Front Door Standard/Premium offers hybrid ML-KEM by default on the client leg (see the `azure` skill in the cloud-platforms plugin); Application Gateway and Key Vault have no documented PQC (see `azure-key-vault`).

## Actions

1. For regulated data, route Defender for Cloud data to a dedicated Log Analytics cluster with a customer-managed key in Key Vault Premium or Managed HSM, and confirm `isDoubleEncryptionEnabled`.
2. Pin the workspace region to your residency requirement before enabling plans; the default follows VM geography.
3. Build a custom Azure Policy initiative for crypto posture: Key Vault RSA/EC keys and certificates, App Gateway listeners, VMs lacking OpenSSL 3.5+ or the SChannel ML-KEM builds.
4. Exclude MDE endpoints from TLS inspection exactly as Microsoft lists them, and no more.
5. Never read "latest TLS version" recommendations as PQC coverage; they check protocol version, not key-exchange group.

## Verification gaps

- At-rest algorithm and key ownership for Defender for Cloud's own service stores: not stated on the data security page as of 2026-12-05.
- Transport TLS versions for Defender for Cloud endpoints and the Arc agent: not stated in pages read.

## Sources

- https://learn.microsoft.com/en-us/azure/defender-for-cloud/data-security (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/azure-monitor/logs/customer-managed-keys (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/defender-endpoint/configure-environment (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)

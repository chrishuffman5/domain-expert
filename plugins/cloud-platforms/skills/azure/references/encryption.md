# Azure Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the subscription, region and service SKUs in use. Service depth: `azure-key-vault`, `azure-appgw` and the os plugin's `windows-server` skill.

Read this for: platform-wide at-rest defaults, Key Vault/Managed HSM key types, CMK/BYOK/HYOK options, TLS defaults on Azure endpoints and Front Door, VPN/ExpressRoute encryption, client runtime requirements for PQ.

## Storage encryption

- **On by default, AES-256.** Azure Storage encryption uses 256-bit AES; managed disks, snapshots and images are encrypted by default with service-managed keys; TDE is on by default for new Azure SQL databases; Cosmos DB encrypts at rest by default. Never tell a user to "turn on" basic storage encryption; the decisions are key ownership and scope.
- **Key models:** service-managed keys (default); customer-managed keys in Key Vault or Managed HSM (BYOK or generated); service-managed keys in customer-controlled hardware (HYOK); client-side encryption where Azure never sees keys. Managed HSM uses a customer-owned security domain Microsoft cannot access.
- **VMs:** prefer **encryption at host** (covers temp disks and caches). Azure Disk Encryption (BitLocker/dm-crypt in guest) retires 2028-09-15 and has no planned PQC support: never start new ADE deployments.
- **Key types:** Key Vault/Managed HSM offer RSA, EC and (HSM) symmetric `oct-HSM` AES keys; no ML-KEM, ML-DSA or SLH-DSA key types as of 2026-12-05. Key Vault Premium AES keys with AES-KW wrapping are in public preview; SQL TDE with AES keys is announced GA (located via search). Many CMK integrations (Storage, Disk Encryption Sets) still wrap with RSA keys: treat those as the quantum-exposed link in the hierarchy.

## Transport encryption

- **Datacenter links:** Azure applies IEEE 802.1AE MACsec to customer traffic between datacenters outside Microsoft-controlled physical boundaries, on by default within and between regions.
- **Service endpoints:** Azure requires TLS 1.2+ for connections to Azure services (most services completed the transition by 2025-08-31). Enforce HTTPS on storage accounts (secure transfer required); Azure Files SMB supports AES-256-GCM channel encryption.
- **Front Door Standard/Premium:** the default "Standard" TLS key exchange policy offers `SecP256r1MLKEM768` and `X25519MLKEM768` first, with classical fallbacks; "Enhanced" drops X25519; "Custom" adds `SecP384r1MLKEM1024`. Client-to-Front Door only; the origin leg is not covered. Hybrid groups need TLS 1.3.
- **App Service/Functions:** platform-managed opportunistic `X25519MLKEM768` rolling out from late 2026. Application Gateway, API Management, Azure Firewall, Storage/ARM endpoints: no PQ statement found.
- **Private connectivity:** site-to-site VPN uses IPsec/IKE; point-to-site uses OpenVPN, SSTP or IKEv2. ExpressRoute encryption is not covered by the encryption overview; MACsec (ExpressRoute Direct) or IPsec over the circuit are the usual options [UNVERIFIED in this pass]. No PQ (ML-KEM IKEv2) option documented for VPN Gateway.

## Post-quantum status

- Front Door is the only documented hybrid ML-KEM edge (on by default); App Service is rolling out; everything else is classical or undocumented.
- Keys: no PQ key types in Key Vault/Managed HSM; prefer AES wrapping where offered.
- Windows: CNG ML-KEM/ML-DSA GA (KB5068861, Nov 2025); SChannel hybrid groups `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` are off by default.
- Client runtimes: .NET 10 (Windows SChannel once enabled; OpenSSL 3.5+ on Linux), Go 1.24+ with go.mod `go` >= 1.24 (Azure SDK for Go, Terraform azurerm, azcopy), OpenSSL 3.5+ (Python/az CLI on Linux), Node 22.20+/24.9+; Java pending JEP 527 (Candidate, unscheduled).
- Program: Microsoft Quantum Safe Program targets PQC across products and services by 2029. Detail: `references/pqc-security.md`.

## Actions

1. Put internet-facing web workloads behind Front Door Standard/Premium on the Standard or Custom PQ policy, and lock origins to Front Door.
2. Move CMK wrapping to AES keys where the service supports it; inventory RSA-wrapped CMKs as HNDL exposure.
3. Replace Azure Disk Encryption with encryption at host before 2028-09-15.
4. Enforce TLS 1.2+ (TLS 1.3 where offered) via Azure Policy and secure-transfer settings.
5. Enable SChannel hybrid groups on Windows VMs and keep client runtimes at the versions above.
6. Encrypt ExpressRoute (MACsec or IPsec) and track VPN Gateway for ML-KEM.

## Verification gaps

- Front Door key exchange policy GA status and az CLI/ARM property name not stated on the Learn page (2026-12-05).
- VPN Gateway, ExpressRoute MACsec, API Management, Application Gateway, ARM/data-plane endpoint PQ: not documented.
- Which CMK integrations accept Key Vault AES keys beyond SQL TDE: not stated in the fetched excerpt.

## Sources

- https://learn.microsoft.com/en-us/azure/security/fundamentals/encryption-overview (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/frontdoor/tls-key-exchange-policy (fetched 2026-12-05)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/azure-key-vault-premium-and-aes-kw-post-quantum-resistant-key-wrapping-in-public/4544358 (fetched 2026-12-05; excerpt only)
- https://techcommunity.microsoft.com/blog/azuresqlblog/transparent-data-encryption-in-azure-sql-database-now-supports-aes-keys-generall/4523240 (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/azure/key-vault/managed-hsm/about-keys (fetched 2026-12-04)
- https://azure.github.io/AppService/2026/11/09/post-quantum-tls-app-service-azure-functions.html (fetched 2026-12-04)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (verified 2026-12-05, earlier round)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (Microsoft Learn; SChannel groups)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04)

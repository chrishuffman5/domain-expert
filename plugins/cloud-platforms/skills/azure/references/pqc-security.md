# Azure Platform: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

> Research note: this file reuses Microsoft/Azure facts verified on 2026-12-04 by other skills in this marketplace (`azure-appgw`, `azure-key-vault`, `windows-server`, `hyper-v`). New web research was not possible in this pass (shared fetch/search budget exhausted); anything beyond those facts is marked [UNVERIFIED]. Service depth: `azure-key-vault`, `entra-id` (security plugin), `azure-appgw` (networking plugin), `windows-server` (os plugin).

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| Internet clients to Front Door, Application Gateway, App Service/Functions, API Management | TLS key exchange | Harvest-now-decrypt-later (HNDL) | Urgent |
| Clients/SDKs to Azure Resource Manager and data-plane endpoints (Storage, Key Vault, SQL, Service Bus, ...) | TLS key exchange | HNDL | Urgent (Microsoft-controlled server side) |
| Front Door/App Gateway to origin/backends | TLS key exchange | HNDL | High |
| VPN Gateway (IKEv2), Point-to-site, ExpressRoute MACsec | IKE / TLS / MKA | HNDL if classical | High [UNVERIFIED PQ status] |
| Key Vault / Managed HSM RSA keys wrapping DEKs (Storage, SQL TDE, Disk Encryption Sets CMK) | RSA-OAEP | HNDL on stored wrapped keys | Urgent for long-lived data |
| Platform-managed encryption at rest (Storage, Managed Disks) | AES-256 | Not quantum-vulnerable | None |
| Entra ID token signing, App Service/Key Vault certificates, AD CS on Azure VMs | RSA/ECDSA signatures | Forgery later | Medium |
| Windows/Linux VMs (RDP, SSH, guest TLS) | Guest OS stacks | HNDL | Per guest |

## Vendor PQC status

**Microsoft program** — Quantum Safe Program (Aug 2025): early adoption by 2029, completion by 2033, in three phases (foundational components such as SymCrypt; core infrastructure including key and secret management; all services and endpoints). The June 30, 2026 update accelerated the goal to transition products and services to PQC by 2029. [Microsoft Security Blog]

**Edge and web endpoints**
- Azure Front Door Standard/Premium: TLS key exchange policy (GA). **Standard** (default for new and existing profiles and `*.azurefd.net`): `SecP256r1MLKEM768`, `X25519MLKEM768`, `prime256v1`, `secp384r1`, `secp521r1`. **Enhanced**: `SecP256r1MLKEM768`, `prime256v1`, `secp384r1`, `secp521r1`. **Custom** may include `SecP384r1MLKEM1024`. Client leg only; origin leg PQ not stated. [Front Door docs]
- App Service / Functions: opportunistic, platform-managed `X25519MLKEM768` for inbound TLS rolling out from late 2026; no customer setting. [App Service blog, 2026-11-09]
- Application Gateway: no PQC support or roadmap in its SSL policy documentation as of 2026-12-04. [App Gateway docs]
- API Management, Azure Firewall Premium TLS inspection, VPN Gateway, Azure Bastion, Storage/ARM endpoints: no PQ statement found [UNVERIFIED].

**Keys and certificates**
- Key Vault / Managed HSM: no ML-KEM, ML-DSA, SLH-DSA key types; Microsoft documents oct-HSM AES-256 keys as quantum-resistant. No hybrid PQ TLS documented on vault endpoints. [Managed HSM docs]
- Windows CNG/SymCrypt: ML-KEM and ML-DSA APIs GA (Nov 2025). Schannel hybrid groups (`X25519_MLKEM768`, `SecP256r1_MLKEM768`, `SecP384r1_MLKEM1024`) arrived in 2026 updates and are **off by default** (Windows Server 2025: KB5099536, July 2026). AD CS issues ML-DSA certificates from KB5087539 (2026-05). [Windows docs]
- SymCrypt-OpenSSL 1.9.0 added TLS hybrid key exchange for Linux. [Microsoft blog, Aug 2025]

## Configuration

```bash
# Front Door: confirm/choose the TLS key exchange policy on custom domains (Standard is PQ by default).
# Use the portal/ARM "TLS key exchange policy" setting; choose Custom with SecP384r1MLKEM1024 for CNSA 2.0-oriented endpoints,
# always keeping one classical group. Exact az CLI/ARM property name: see Front Door docs [UNVERIFIED in this pass].

# Lock App Gateway / App Service origins to Front Door only, so clients cannot bypass the PQ edge
#   (Private Link origin on Premium, or X-Azure-FDID header check + service tag AzureFrontDoor.Backend)

# Prefer symmetric wrapping keys where the integration allows (Managed HSM / Premium oct-HSM)
az keyvault key create --hsm-name MyHSM --name dek-wrap --kty oct-HSM --size 256 --ops wrapKey unwrapKey
```

```powershell
# Windows VMs / self-hosted Windows workloads (Schannel hybrid groups are off by default)
Enable-TlsEccCurve -Name "X25519_MLKEM768" -Position 0
Get-TlsEccCurve
```

Inherited client stacks: .NET 10 (Windows Schannel once enabled; OpenSSL 3.5+ on Linux), Go 1.24+ (Azure SDK for Go, Terraform azurerm provider, `azcopy`), OpenSSL 3.5+ (Python/Node/az CLI on Linux; Node 22.20+/24.9+ bundles it), JDK 27+ for Java hybrid TLS. Never pin classical-only group lists in clients.

## Verification

```bash
# Front Door custom domain (expect X25519MLKEM768)
openssl s_client -connect www.example.com:443 -servername www.example.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group

# Other Azure endpoints: probe and record what is negotiated (classical today unless documented otherwise)
for h in management.azure.com myacct.blob.core.windows.net myvault.vault.azure.net; do
  printf '%s: ' "$h"; openssl s_client -connect "$h:443" -tls1_3 -groups X25519MLKEM768:X25519 </dev/null 2>&1 | grep -m1 -iE 'Negotiated TLS1.3 group|Server Temp Key'; done

# CMK integrations still wrapping with RSA (HNDL candidates)
az keyvault key list --vault-name MyVault --query "[?kty=='RSA' || kty=='RSA-HSM'].name" -o tsv
```

## Interim hardening

- Always front internet-facing web apps with Front Door Standard/Premium (PQ by default) and restrict origins to Front Door.
- Keep backend legs on Private Link/private endpoints so classical hops do not cross untrusted networks.
- Prefer oct-HSM AES-256 wrapping; record RSA-only CMK integrations (Storage, SQL TDE, Disk Encryption Sets) as accepted risk until Azure ships PQ key types. Never treat larger RSA as a PQC fix.
- Enforce TLS 1.2+ minimums (Azure Policy) and move to TLS 1.3 wherever offered; hybrid ML-KEM requires TLS 1.3.
- Carry site-to-site traffic over ExpressRoute with MACsec or private peering plus encryption, and track VPN Gateway for IKEv2 ML-KEM [UNVERIFIED].
- Keep certificate validity short with automated rotation (Key Vault certificate policies, App Service managed certificates).

## Gaps and roadmap

- No PQ key types in Key Vault/Managed HSM; key and secret management sits in Quantum Safe Program phase 2 with no service date.
- Application Gateway, API Management, VPN Gateway, Azure Firewall and ARM/data-plane endpoint PQ status not documented [UNVERIFIED].
- Front Door origin leg and App Service front-end-to-worker hop are not covered by PQ statements.
- No ML-DSA certificates on Azure TLS terminators; public CAs cannot issue PQC TLS certificates yet.

## Sources

- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04, wave-1 research)
- https://www.microsoft.com/security/blog/2025/08/20/quantum-safe-security-progress-towards-next-generation-cryptography/ (fetched 2026-12-04, wave-1 research)
- https://docs.azure.cn/en-us/frontdoor/tls-key-exchange-policy (fetched 2026-12-04, wave-1 research; Azure Front Door TLS key exchange policy)
- https://azure.github.io/AppService/2026/11/09/post-quantum-tls-app-service-azure-functions.html (fetched 2026-12-04, wave-1 research)
- https://learn.microsoft.com/azure/application-gateway/application-gateway-ssl-policy-overview (fetched 2026-12-04, wave-1 research)
- https://learn.microsoft.com/azure/key-vault/managed-hsm/about-keys (fetched 2026-12-04, wave-1 research)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups (fetched 2026-12-04, wave-1 research)
- https://techcommunity.microsoft.com/t5/microsoft-security-community/post-quantum-cryptography-apis-now-generally-available-on/ba-p/4469093 (fetched 2026-12-04, wave-1 research)
- https://learn.microsoft.com/windows-server/identity/ad-cs/post-quantum-cryptography-overview (fetched 2026-12-04, wave-1 research)
- https://mc.merill.net/message/AZ577668 (secondary mirror of Azure message center, Front Door PQ GA; located via search 2026-12-04, not fetched)
- https://csrc.nist.gov/pubs/fips/203/final (NIST ML-KEM; not re-fetched)

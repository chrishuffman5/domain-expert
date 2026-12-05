# Azure Virtual Network Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the deployed gateways, VM sizes and regions.

## Storage encryption

- A VNet stores configuration, not data: address spaces, NSG/route rules, gateway connections and their secrets (S2S pre-shared keys, P2S root CA certificates), Azure Firewall policy, and flow logs.
- VPN Gateway PSKs and P2S root certificates are held by the platform; Azure Firewall Premium's TLS-inspection intermediate CA lives in Key Vault (customer-controlled, software or HSM per vault).
- VNet flow logs and NSG/firewall logs land in a Storage account or Log Analytics; encryption at rest and CMK follow that destination service.
- At-rest protection of gateway secrets and any CMK option for them: not stated in the pages read (see Verification gaps).

## Transport encryption

- **Intra-VNet and peering (VNet encryption)**: optional feature that builds a **DTLS tunnel** between VMs/VMSS for private-IP traffic inside a VNet and across regional and global peering. Off until you enable it on the VNet; existing VMs need stop/start. Needs Accelerated Networking and supported sizes (v5+ D/E-series and listed others). Only `AllowUnencrypted` enforcement exists at GA; `DropUnencrypted` is future.
- VNet encryption does **not** cover ExpressRoute gateway, Private Link/Private Endpoint, Application Gateway, Azure Firewall Standard (Premium is covered), VPN Gateway or DNS Private Resolver traffic. Verify per flow with VNet flow logs.
- **S2S / VNet-to-VNet (VPN Gateway)**: IPsec/IKE; custom policy chooses IKE/IPsec cipher (AES/GCMAES), integrity and DH/PFS group (`DHGroup24`, `ECP384`, `ECP256`, `DHGroup14`, `DHGroup2048`, `DHGroup2`, `DHGroup1`). A custom policy replaces the default proposal list, so it is the only way to control exactly which groups are offered.
- **P2S**: IKEv2, OpenVPN (TLS) or SSTP; certificate or Entra ID auth. Cipher details not re-checked this pass.
- **ExpressRoute**: private circuit, not encrypted by default; add MACsec on ExpressRoute Direct or IPsec over private peering.
- **Private Endpoints**: no added encryption; protection is the PaaS service's own TLS end to end.

## Post-quantum status

- VPN Gateway lists classical DH groups only; no ML-KEM, RFC 9370 or RFC 8784 PPK (page updated 2026-08-19).
- VNet encryption (DTLS): cipher and key exchange not stated; no PQC mention.
- Azure Front Door is the documented PQ edge (hybrid `X25519MLKEM768`/`SecP256r1MLKEM768` by default, client leg only).
- Windows SChannel hybrid groups exist but are off by default (see the `windows-server` skill). Details and workarounds: `pqc-security.md`.

## Actions

1. Apply a custom IPsec/IKE policy on every S2S connection: IKEv2, `GCMAES256`, `SHA384`, `ECP384`, PFS on; remove `DHGroup1`/`DHGroup2`/`PFS1`/`PFS2`.
2. Enable VNet encryption on VNets with supported VM sizes for east-west and peering traffic, and confirm coverage in flow logs; remember it does not cover gateways, Private Endpoints or App Gateway.
3. Add MACsec on ExpressRoute Direct (or IPsec over ER) for any circuit carrying sensitive data.
4. For PQ-protected hybrid links now, terminate IPsec on a PQC-capable NVA in the hub; put Front Door in front of public apps.
5. Keep Firewall Premium's intermediate CA in an HSM-backed Key Vault and send logs to CMK-encrypted destinations where required.

## Verification gaps

- VNet encryption DTLS version, cipher suite and key management: not stated on the overview page (updated 2026-07-28) as of 2026-12-05.
- At-rest protection of VPN PSKs and P2S root certificates: not stated.
- P2S, Azure Firewall Premium TLS inspection and inter-region backbone PQ status: undocumented [UNVERIFIED] (see `pqc-security.md`).

## Sources

- https://learn.microsoft.com/en-us/azure/virtual-network/virtual-network-encryption-overview (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/vpn-gateway/vpn-gateway-about-compliance-crypto (fetched 2026-12-04; updated 2026-08-19)
- https://learn.microsoft.com/en-us/azure/frontdoor/tls-key-exchange-policy (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (not fetched this pass)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc8784 (IETF; not fetched)

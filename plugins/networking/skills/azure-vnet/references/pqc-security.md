# Azure VNet Networking Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Azure networking carries public-key crypto in the VPN Gateway (IKE for S2S and VNet-to-VNet; IKEv2/OpenVPN/SSTP for P2S), in Azure Firewall Premium TLS inspection, and in the TLS sessions that cross Private Endpoints, ExpressRoute and Front Door. Microsoft decides PQC per service, and only Azure Front Door documents hybrid ML-KEM today.

## Quantum exposure inventory

| Use of public-key crypto | VNet feature | Quantum risk | Urgency |
|---|---|---|---|
| IKEv1/IKEv2 (EC)DH key exchange | VPN Gateway S2S, VNet-to-VNet, vWAN VPN | Harvest-now-decrypt-later (HNDL) of recorded tunnels | **Urgent** |
| P2S VPN (IKEv2, OpenVPN TLS, SSTP) | VPN Gateway P2S, vWAN User VPN | HNDL of remote-access sessions | **Urgent** |
| P2S certificate / Entra ID auth | Root CA uploaded to the gateway | Forgery later; root CAs are long-lived | Medium |
| TLS through Private Endpoints / Private Link | PaaS service TLS (Storage, SQL, Key Vault...) | HNDL if the service negotiates classical ECDHE | Medium: private path, TLS still end to end |
| Azure Firewall Premium TLS inspection | Intermediate CA in Key Vault, re-terminated TLS | HNDL on both legs; intermediate CA forgery later | Medium |
| Front Door client TLS | Front Door Standard/Premium | Hybrid ML-KEM available | Covered by default |
| ExpressRoute | Private circuit, optional MACsec on ExpressRoute Direct, optional IPsec over ER | No encryption unless MACsec/IPsec is added; MACsec with pre-shared CAK is symmetric [UNVERIFIED] | Medium |

## Vendor PQC status

- **VPN Gateway (S2S/VNet-to-VNet)**: the IPsec/IKE cryptographic requirements page (updated 2026-08-19, fetched 2026-12-04) lists IKE DH groups `DHGroup24`, `ECP384`, `ECP256`, `DHGroup14`, `DHGroup2048`, `DHGroup2`, `DHGroup1`, PFS groups `PFS24`, `ECP384`, `ECP256`, `PFS2048`, `PFS2`, `PFS1`, and AES/GCMAES ciphers. It does not mention post-quantum, ML-KEM, RFC 9370 additional key exchanges, or RFC 8784 PPK. No PQC support or roadmap found in vendor documentation as of 2026-12-04.
- **P2S VPN**: no PQC statement found. [UNVERIFIED: P2S docs not checked this pass]
- **Azure Front Door Standard/Premium**: TLS key exchange policy "Standard" (default) offers `SecP256r1MLKEM768` and `X25519MLKEM768` plus classical curves. "Custom" adds `SecP384r1MLKEM1024`. Client leg only. See the `azure-appgw` skill.
- **Application Gateway**: no PQC documented. **Key Vault**: no PQC key types.
- **App Service / Functions** (common Private Endpoint targets): platform-managed opportunistic `X25519MLKEM768` rolling out from late 2026. Other PaaS services behind Private Endpoints: status not documented per service. [UNVERIFIED]
- **Windows SChannel** (Windows VMs, on-prem clients): hybrid groups such as `X25519_MLKEM768` arrived in 2026 updates and are off by default.
- Microsoft Quantum Safe Program: completion goal moved to 2029 (reused from an earlier agent; see the `pki` skill in the security plugin).

## Configuration

### S2S custom IPsec/IKE policy today (classical, hardened)

```bash
az network vpn-connection ipsec-policy add -g RG --connection-name s2s-onprem \
  --ike-encryption GCMAES256 --ike-integrity SHA384 --dh-group ECP384 \
  --ipsec-encryption GCMAES256 --ipsec-integrity GCMAES256 --pfs-group ECP384 \
  --sa-lifetime 3600 --sa-max-size 102400000
```

Set the connection protocol to IKEv2. Remove `DHGroup1`/`DHGroup2`/`PFS1`/`PFS2` from every policy. A custom policy replaces the default proposal list, so the on-prem device must match exactly.

### Getting PQ protection on hybrid links now

- **Terminate S2S on a PQC-capable NVA** in the hub VNet (strongSwan 6, FortiGate 7.6.1+, PAN-OS 11.1+/11.2+, Cisco virtual routers) using RFC 9370 hybrid ML-KEM or RFC 8784 PPK, with Route Server for BGP. See the `ipsec`, `vpn`, `fortios` and `panos` skills.
- **ExpressRoute**: add MACsec on ExpressRoute Direct, or IPsec over ER private peering terminated on a PQC-capable NVA.
- **Internet-facing apps**: put Azure Front Door in front so the client leg gets hybrid ML-KEM. Lock origins to Front Door (Private Link origin or `X-Azure-FDID` check).
- **Private Endpoints**: keep clients current (OpenSSL 3.5+, Go 1.24+ with `go` >= 1.24 in go.mod, .NET 10 on a Windows build with SChannel hybrids enabled). PQC only happens if the PaaS endpoint also offers it.

## Verification

```bash
# Confirm the policy applied to a connection
az network vpn-connection ipsec-policy list -g RG --connection-name s2s-onprem -o table

# Front Door client leg (OpenSSL 3.5+)
openssl s_client -groups X25519MLKEM768 -tls1_3 -connect www.example.com:443 \
  -servername www.example.com </dev/null 2>/dev/null | grep -i group
```

- VPN Gateway diagnostic logs (`IKEDiagnosticLog`) show IKE negotiation, including the proposals offered and selected.
- On the on-prem device, confirm the negotiated DH group on the IKE SA. Expect classical only.

## Interim hardening

- IKEv2 only; `GCMAES256` / `SHA384` / `ECP384` (CNSA 1.0-aligned) for IKE and IPsec, with PFS on.
- Short SA lifetimes and regular PSK rotation, or certificate authentication with short-lived certificates.
- Prefer ExpressRoute with MACsec for bulk data. Never send long-lived sensitive data over a classical S2S tunnel without PQ TLS inside it.
- Use Private Endpoints rather than public PaaS endpoints, and Front Door for public apps.
- Inventory every gateway connection, P2S client profile and Private Endpoint by data lifetime.

## Gaps and roadmap

- VPN Gateway / vWAN VPN: no ML-KEM, RFC 9370 or PPK; no roadmap published.
- P2S (OpenVPN/IKEv2/SSTP): PQ status undocumented. [UNVERIFIED]
- Azure Firewall Premium TLS inspection PQ groups: undocumented. [UNVERIFIED]
- Backbone/inter-region encryption key establishment: undocumented. [UNVERIFIED]

## Sources

- https://learn.microsoft.com/en-us/azure/vpn-gateway/vpn-gateway-about-compliance-crypto (fetched 2026-12-04; updated 2026-08-19; no PQC mention)
- https://learn.microsoft.com/en-us/azure/frontdoor/tls-key-exchange-policy (Front Door TLS key exchange policy; fetched 2026-12-05, updated 2026-11-04)
- https://azure.github.io/AppService/2026/11/09/post-quantum-tls-app-service-azure-functions.html (verified by the `azure-appgw` skill, reused)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (SChannel hybrid groups; replaces the dead .../tls-supported-groups URL; content verified by an earlier agent, not re-fetched 2026-12-05)
- https://www.rfc-editor.org/rfc/rfc9370 (IETF RFC 9370; not fetched)
- https://www.rfc-editor.org/rfc/rfc8784 (IETF RFC 8784; not fetched)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0 FAQ; not fetched this pass)

# VMware NSX Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note (2026-12-05): Broadcom TechDocs IKE profile (NSX 4.0) and API service configuration (NSX 4.2) pages were fetched; neither mentions PQC, PPK, RFC 9370 or ML-KEM. No NSX PQC roadmap was found. Re-check the NSX release notes for your version; NSX 9.x documentation has not been reviewed for PQC. "NSX ALB" is now VMware Avi Load Balancer.

## Quantum exposure inventory

| NSX surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| Edge IPsec VPN (policy- and route-based, T0/T1) | IKEv1/IKEv2 (EC)DH; PSK or certificate auth | Harvest-now-decrypt-later (HNDL) on inter-site / cloud traffic | **Urgent** |
| L2 VPN (over IPsec) between sites | IPsec as above | HNDL on stretched L2 segments | **Urgent** |
| Federation (Global Manager ↔ Local Managers, cross-site Edge RTEP) | TLS between managers; Geneve RTEP traffic between sites | HNDL on policy sync. Geneve itself is **unencrypted**, so protect inter-site links underneath | High |
| NSX Manager UI/API, Manager cluster, Manager ↔ transport nodes (control/management channels) | TLS + NSX certificates | HNDL on policy, credentials and topology | Medium |
| Geneve overlay inside a site | No encryption (cleartext encapsulation) | Not a quantum issue. It is unencrypted today; use segment encryption/MACsec/IPsec where confidentiality is required | Classical |
| NSX ALB (Avi) virtual services (TLS termination) | TLS ECDHE + application certificates | HNDL on application traffic | High; see below |
| NSX certificates (Manager, cluster, Federation, CA-signed or self-signed) | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium |
| vDefend TLS inspection | TLS on both legs | HNDL; client hybrid key shares | Medium |

## Vendor PQC status

- **NSX IPsec VPN ML-KEM / RFC 9370 / RFC 8784 PPK:** not offered. The NSX 4.0 IKE profile lists only classical options: IKEv1/IKEv2/IKE-Flex, AES 128/256 CBC and AES-GCM 128/192/256 (IKEv2 only), SHA1/SHA2-256/384/512, DH groups 2, 5, 14, 15, 16, 19, 20, 21 (Broadcom TechDocs, fetched 2026-12-05).
- **NSX Manager / Federation TLS hybrid ML-KEM:** not documented. The Manager API service (`/api/v1/cluster/api-service`) exposes only `protocol_versions` and `cipher_suites`; no key-exchange group setting is documented (NSX 4.2 TechDocs, fetched 2026-12-05).
- **NSX ALB (Avi):** no hybrid ML-KEM SSL profile documented in sources reached. [UNVERIFIED]
- **VMware Cloud Foundation / vSphere crypto roadmap:** not reached in this pass. [UNVERIFIED]

Short version: as of 2026-12-05, no NSX PQC support or roadmap was found in vendor documentation.

## Configuration (interim, classical best practice)

- **IKE profile:** use IKEv2, AES-256-GCM (or AES-256 + SHA-384), and DH group 20 or 21. Keep SA lifetimes short (IKE 8 h, tunnel 1 h). Disable IKEv1 and FLEX. The defaults are weaker: `nsx-default-l3vpn-ike-profile` / `nsx-default-l2vpn-ike-profile` use IKEv2, AES-128-CBC, SHA2-256, DH group 14 with a 24 h SA lifetime, so always create custom profiles (NSX 4.0 group list: 2, 5, 14, 15, 16, 19, 20, 21).
- **Tunnel (IPsec) profile:** enable PFS with group 20/21 and AES-256-GCM.
- **Peers needing PQ now:** terminate PQ IPsec on a PQ-capable gateway next to or in front of the NSX Edge, such as FortiOS 7.6.1+, PAN-OS 11.2+, IOS XE 26.1+ or strongSwan 6.x (see the `ipsec` skill). Route the inter-site prefixes through it instead of using NSX Edge IPsec.
- **Federation and RTEP links:** run them over private circuits protected by a PQ-capable IPsec underlay or MACsec. The Geneve RTEP traffic between sites is not encrypted by NSX.
- **Management API and UI access:** put NSX Manager behind a PQ-capable reverse proxy or jump host network for admin and automation traffic (Terraform, Ansible, vRA/Aria). Restrict direct access to a management network.
- **NSX ALB:** for public applications that need hybrid ML-KEM today, terminate TLS on a PQ-capable proxy or CDN in front, or check your Avi release notes for ML-KEM groups in SSL profiles.

## Verification

```sh
# Manager API/UI key exchange (OpenSSL 3.5+ client)
openssl s_client -connect nsx-mgr.example:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Protocol'
# Failure with only the hybrid group offered = no hybrid support.
```

- IPsec: in the NSX UI, check Networking > VPN > IPsec Sessions for the status and the negotiated algorithms. On the Edge CLI, `get ipsecvpn session` / `get ipsecvpn ikesa` show the session and IKE SA details [UNVERIFIED exact command set per version]. A PQ IKEv2 SA would show an additional key exchange (IKE_INTERMEDIATE in packet capture). None is expected on current NSX.
- Federation: verify that inter-site traffic rides an encrypted underlay (capture on the WAN side must show ESP or MACsec, not Geneve UDP 6081).

## Interim hardening

- Use IKEv2 only, with AES-256-GCM, DH 20/21, PFS and short lifetimes on every Edge VPN.
- Encrypt every inter-site path carrying Geneve/RTEP or L2 VPN under a PQ-capable underlay when one is available.
- Replace self-signed NSX certificates with enterprise-CA certificates on short, automated renewal (NSX 4.2.1+ auto-renewal applies to internal certificates). Keep the CA hierarchy re-issuable for a later ML-DSA move (see the `pki` skill).
- Restrict Manager UI/API to management networks, and use TLS 1.3 where the appliance allows it.
- Inventory VPN peers, Federation links and ALB virtual services by data sensitivity and lifetime.

## Gaps and roadmap

- No NSX PQC support or roadmap was found in Broadcom documentation as of 2026-12-05 (IKE profile and API service pages fetched; release notes not exhaustively searched).
- The NSX ALB (Avi) TLS group configuration for ML-KEM is [UNVERIFIED].

## Sources

- https://techdocs.broadcom.com/us/en/vmware-cis/nsx/vmware-nsx/4-0/administration-guide/virtual-private-network-vpn/adding-profiles/add-ike-profiles.html (fetched 2026-12-05)
- https://techdocs.broadcom.com/us/en/vmware-cis/nsx/vmware-nsx/4-2/administration-guide/operations-and-management/managing-the-nsx-manager-cluster/update-api-service-configuration-of-the-nsx-manager-cluster.html (fetched 2026-12-05)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem ; https://www.rfc-editor.org/rfc/rfc9370 ; https://www.rfc-editor.org/rfc/rfc8784 (IETF)
- Standards primer: see the `pki` and `overview` skills in the security plugin.

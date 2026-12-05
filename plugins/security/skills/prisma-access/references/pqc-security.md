# Prisma Access Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Prisma Access runs Palo Alto Networks' PAN-OS dataplane as a cloud service, so its PQC capabilities follow PAN-OS features that Palo Alto enables in the Prisma Access dataplane release. The PAN-OS feature matrix below was re-read on 2026-12-05: it lists NGFW and Panorama only and has no Prisma Access column. The Prisma Access release notes (6.1, fetched 2026-12-05) confirm PQC for TLS decryption; IKE/VPN PQC features are not mapped to Prisma Access anywhere read. See the `panos` skill in the networking plugin for the full NGFW procedure.

## Quantum exposure inventory

| Use of public-key crypto | Prisma Access component | Quantum risk | Urgency |
|---|---|---|---|
| GlobalProtect agent to gateway (IPsec/SSL tunnel, portal TLS) | Mobile Users | Harvest-now-decrypt-later (HNDL) of all user traffic | **Urgent** |
| Remote Network IPsec (branch routers, Prisma SD-WAN ION) | IKE/IPsec crypto profiles | HNDL of branch traffic | **Urgent** |
| Service Connection IPsec (data center / cloud VPC) | IKE/IPsec crypto profiles | HNDL of private-app traffic | **Urgent** |
| SSL Forward Proxy decryption (client leg and server leg) | Decryption policy and profile | HNDL on both legs; downgrade risk | **Urgent** |
| ZTNA Connector tunnels | ZTNA 2.0 | HNDL of private-app traffic | **Urgent** [UNVERIFIED tunnel crypto] |
| Forward Trust CA (decryption) and GlobalProtect certificates | Certificate management | Signature forgery later | Plan; long-lived CAs |
| Strata Cloud Manager / Panorama management, Strata Logging Service | Control plane | HNDL of admin sessions and logs | Medium |

## Vendor PQC status

PAN-OS feature support (from the Palo Alto "Support for Post-Quantum Features" matrix, re-read 2026-12-05; NGFW and Panorama only):

| Capability | PAN-OS version |
|---|---|
| PQC detection and control in decryption (block PQ key share so clients fall back) | 10.2+ |
| Post-quantum pre-shared keys for IKEv2 (RFC 8784 PPK) | 11.1+ |
| IKEv2 hybrid key exchange (RFC 9370 + RFC 9242), ML-KEM among KEMs | 11.2+ |
| PQC decryption and inspection, PQC Cipher Translation (PQ on one leg, classical on the other) | 12.1+ |
| Quantum-safe TLS on management plane | 12.1+ |

Prisma Access-specific status:

- **Confirmed:** Prisma Access release notes list "Post-Quantum Cryptography (PQC) Support for TLS Traffic" (March 2026): PQC-ready TLS handling and decryption combining ECC with ML-KEM, including inspection of hybrid PQ sessions. "Prisma Access Support for PAN-OS 12.1 Features" (November 2025) includes "PQC support for TLSv1.3 decryption". No dataplane version requirement is stated (fetched 2026-12-05).
- Palo Alto's "What's New in the NetSec Platform" also lists "Traceability and Control of Post-Quantum Cryptography in Decryption" (Nov 2023 / Feb 2024), "Post Quantum IKE VPN Support" (Nov 2023) and "Post Quantum Hybrid Key Exchange VPN" (May 2024). The Prisma Access 6.1 release notes mention no RFC 9370, PPK or IKE PQC feature, so availability of PQ IKE for Remote Networks and Service Connections is [UNVERIFIED].
- Prisma SD-WAN ION 6.8.1+ supports RFC 8784 PPK and RFC 9370/9242 additional key exchanges (ML-KEM-512/768/1024, up to 7 rounds; ML-KEM-768 recommended) in the IPsec profile of Standard VPN connections; FIPS mode is not available in 6.8.1, and downgrade requires removing the PQC config first (fetched 2026-12-05). The page names third-party peers and does not mention Prisma Access tunnels, so PQ on ION-to-Prisma Access remote networks remains [UNVERIFIED].
- GlobalProtect agent PQ key exchange for its IPsec/SSL tunnel: no PQC statement found in Palo Alto PQC feature docs or Prisma Access release notes as of 2026-12-05.
- ML-DSA certificates: not documented. FIPS 140-3 validation of ML-KEM: [UNVERIFIED].

## Configuration

Check the dataplane version first (Strata Cloud Manager > Prisma Access > Infrastructure/Settings, or Panorama > Cloud Services > Status) and compare it with the PAN-OS matrix above [UNVERIFIED UI path].

- **Remote Network / Service Connection IPsec.** Use IKEv2-only gateways. Where the crypto profile offers it, add a post-quantum additional key exchange (ML-KEM-768 or ML-KEM-1024; vendor recommends NIST level 3 or higher) and enable IKEv2 fragmentation, because ML-KEM key shares push IKE messages past typical MTUs. Where the peer cannot do RFC 9370, use an RFC 8784 PPK. Availability in the Prisma Access UI: [UNVERIFIED].
- **Decryption.** Prisma Access supports PQC TLS 1.3 decryption (March 2026 release note); enable the PQC KEM families in the decryption profile so both legs can be hybrid (profile option names follow PAN-OS 12.1; see the `panos` skill). On tenants not yet on that release, PQ ClientHellos cannot be decrypted: either block the PQ key share (clients fall back to classical; record the risk) or exclude the traffic from decryption so the end-to-end PQ handshake survives.
- **Third-party branch peers.** ML-KEM in IKEv2 still relies on draft-ietf-ipsecme-ikev2-mlkem transform IDs; confirm both sides use the same IDs before relying on interop.

## Verification

```bash
# From a GlobalProtect-connected endpoint with OpenSSL 3.5+
openssl s_client -connect pq.cloudflareresearch.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -E 'issuer=|Negotiated TLS1.3 group'
# Decrypted: issuer is your Forward Trust CA and the group is the client-to-Prisma leg.
# Not decrypted: origin issuer and X25519MLKEM768 end to end.

curl -s https://pq.cloudflareresearch.com/cdn-cgi/trace | grep -E '^(kex|tls)='
# Shows what the origin saw from the Prisma Access egress. [UNVERIFIED field name: confirm on your output]
```

- Remote network tunnels: `show vpn ike-sa` / `show tunnel ipsec` style output on the branch side (or the Prisma Access tunnel status view) should show the additional key exchange; Prisma Access does not give customers a CLI on its own dataplane.
- Decryption and Traffic logs (Strata Logging Service) include TLS cipher/key-exchange fields used by PQC visibility; filter for ML-KEM groups.

## Interim hardening

- Use AES-256-GCM and DH group 20/21 (or higher) in IKE and IPsec crypto profiles; drop IKEv1.
- Add RFC 8784 PPKs to tunnels that carry long-lived sensitive data when hybrid KEX is not available.
- Never silently downgrade PQ clients by blocking the PQ key share without recording it as an accepted risk.
- Keep private apps on their own TLS 1.3 with a PQ-capable stack so private traffic does not rely only on the tunnel.
- Issue the Forward Trust CA from your own PKI with a short lifetime (see the `pki` skill).

## Gaps and roadmap

- PQ IKE (RFC 9370 hybrid ML-KEM, RFC 8784 PPK) for Remote Networks and Service Connections: [UNVERIFIED]; not in Prisma Access release notes read. Ask Palo Alto support for your tenant.
- GlobalProtect tunnel PQ and ZTNA Connector PQ: no PQC statement found in Prisma Access release notes or the PAN-OS PQC matrix as of 2026-12-05.
- No ML-DSA certificate support documented.

## Sources

- https://docs.paloaltonetworks.com/content/techdocs/en_US/network-security/quantum-security/administration/quantum-security-concepts/support-for-quantum-features.html (fetched 2026-12-05)
- https://docs.paloaltonetworks.com/prisma-access/release-notes/6-1/prisma-access-about/new-features (Prisma Access 6.1 new features; fetched 2026-12-05)
- https://docs.paloaltonetworks.com/whats-new/new-features/february-2024/traceability-and-control-of-post-quantum-cryptography-pqc-in-decryption (located via search 2026-12-04, not fetched)
- https://docs.paloaltonetworks.com/whats-new/november-2023/post-quantum-ike-vpn-support (located via search 2026-12-04, not fetched)
- https://docs.paloaltonetworks.com/content/techdocs/en_US/whats-new/may-2024/post-quantum-hybrid-key-exchange-vpn.html (located via search 2026-12-04, not fetched)
- https://docs.paloaltonetworks.com/prisma-sd-wan/administration/prisma-sd-wan-sites-and-devices/prisma-sd-wan-ports-and-interfaces/post-quantum-cryptography-overview (fetched 2026-12-05)
- https://www.paloaltonetworks.com/resources/techbriefs/get-quantum-ready-post-quantum-cryptography-migration.viewer.html (located via search 2026-12-04, not fetched)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (IETF draft)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc8784 (IETF)

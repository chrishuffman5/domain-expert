# Prisma Access Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Prisma Access runs Palo Alto Networks' PAN-OS dataplane as a cloud service, so its PQC capabilities follow PAN-OS features that Palo Alto enables in the Prisma Access dataplane release. The PAN-OS feature matrix below was read from Palo Alto docs; whether and when each feature is exposed in Prisma Access (Strata Cloud Manager or Panorama-managed) is not stated there and is marked [UNVERIFIED]. The shared web-fetch budget was exhausted in this pass, so Prisma Access-specific pages were located by search but not read. See the `panos` skill in the networking plugin for the full NGFW procedure.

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

PAN-OS feature support (from the Palo Alto "Support for Post-Quantum Features" matrix, read by the `panos` skill on 2026-12-04):

| Capability | PAN-OS version |
|---|---|
| PQC detection and control in decryption (block PQ key share so clients fall back) | 10.2+ |
| Post-quantum pre-shared keys for IKEv2 (RFC 8784 PPK) | 11.1+ |
| IKEv2 hybrid key exchange (RFC 9370 + RFC 9242), ML-KEM among KEMs | 11.2+ |
| PQC decryption and inspection, PQC Cipher Translation (PQ on one leg, classical on the other) | 12.1+ |
| Quantum-safe TLS on management plane | 12.1+ |

Prisma Access-specific status:

- Palo Alto's "What's New in the NetSec Platform" lists "Traceability and Control of Post-Quantum Cryptography in Decryption" (Nov 2023 / Feb 2024), "Post Quantum IKE VPN Support" (Nov 2023) and "Post Quantum Hybrid Key Exchange VPN" (May 2024). The NetSec Platform release notes cover both NGFW and Prisma Access; which of these is available in your Prisma Access dataplane version is [UNVERIFIED].
- Prisma SD-WAN has its own "Post-Quantum Cryptography for Prisma SD-WAN" administration page (located via search), relevant to ION-to-Prisma Access remote network tunnels [UNVERIFIED details].
- GlobalProtect agent PQ key exchange for its IPsec/SSL tunnel: [UNVERIFIED].
- ML-DSA certificates: not documented. FIPS 140-3 validation of ML-KEM: [UNVERIFIED].

## Configuration

Check the dataplane version first (Strata Cloud Manager > Prisma Access > Infrastructure/Settings, or Panorama > Cloud Services > Status) and compare it with the PAN-OS matrix above [UNVERIFIED UI path].

- **Remote Network / Service Connection IPsec.** Use IKEv2-only gateways. Where the crypto profile offers it, add a post-quantum additional key exchange (ML-KEM-768 or ML-KEM-1024; vendor recommends NIST level 3 or higher) and enable IKEv2 fragmentation, because ML-KEM key shares push IKE messages past typical MTUs. Where the peer cannot do RFC 9370, use an RFC 8784 PPK. Availability in the Prisma Access UI: [UNVERIFIED].
- **Decryption.** On a 12.1-class dataplane, enable the PQC KEM families in the decryption profile so both legs can be hybrid. On older dataplanes, PQ ClientHellos cannot be decrypted: either block the PQ key share (clients fall back to classical; record the risk) or exclude the traffic from decryption so the end-to-end PQ handshake survives.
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

- Mapping of PAN-OS PQC features to Prisma Access dataplane releases: [UNVERIFIED]; ask Palo Alto support for your tenant.
- GlobalProtect tunnel PQ and ZTNA Connector PQ: [UNVERIFIED].
- No ML-DSA certificate support documented.

## Sources

- https://docs.paloaltonetworks.com/content/techdocs/en_US/network-security/quantum-security/administration/quantum-security-concepts/support-for-quantum-features.html (fetched 2026-12-04 by the `panos` skill research)
- https://docs.paloaltonetworks.com/whats-new/new-features/february-2024/traceability-and-control-of-post-quantum-cryptography-pqc-in-decryption (located via search 2026-12-04, not fetched)
- https://docs.paloaltonetworks.com/whats-new/november-2023/post-quantum-ike-vpn-support (located via search 2026-12-04, not fetched)
- https://docs.paloaltonetworks.com/content/techdocs/en_US/whats-new/may-2024/post-quantum-hybrid-key-exchange-vpn.html (located via search 2026-12-04, not fetched)
- https://docs.paloaltonetworks.com/prisma-sd-wan/administration/prisma-sd-wan-sites-and-devices/prisma-sd-wan-ports-and-interfaces/post-quantum-cryptography-overview (located via search 2026-12-04, not fetched)
- https://www.paloaltonetworks.com/resources/techbriefs/get-quantum-ready-post-quantum-cryptography-migration.viewer.html (located via search 2026-12-04, not fetched)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (IETF draft)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc8784 (IETF)

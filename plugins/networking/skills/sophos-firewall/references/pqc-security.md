# Sophos Firewall Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Site-to-site IPsec (IKEv1/IKEv2), RED tunnels | (EC)DH key exchange; PSK, RSA/ECDSA certificates | Harvest-now-decrypt-later (HNDL) | **Urgent** |
| Remote access (IPsec and SSL VPN with Sophos Connect), ZTNA gateway | IKE / TLS key exchange, certificates | HNDL | High |
| TLS inspection (Xstream TLS Inspection Lane, outbound decrypt; WAF inbound) | Firewall terminates both legs; signing CA re-signs leaf certs | HNDL on both legs; browsers offer hybrid ML-KEM groups | High |
| Web admin console, SSH, Sophos Central link, API | TLS, SSH | HNDL on admin sessions/config | Medium |
| Local CA, appliance and VPN certificates | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium |

## Vendor PQC status

| Capability | Version | Notes |
|---|---|---|
| IPS detection and blocking of pure and hybrid ML-KEM key exchange | v22 MR2 | "Detection and control of Post-Quantum Cryptography" |
| Web Protection prevents sessions from negotiating unsupported PQC algorithms | v22 MR2 | Keeps TLS inspection working by steering clients to classical groups |
| ML-KEM (or any PQC) in IPsec / IKEv2, RFC 8784 PPK, RFC 9370 | Roadmap: "In progress" | Not shipped as of 2026-12-05; Sophos PQC page lists ML-KEM for IPsec VPN as "In progress" (may require updating VPN profiles) |
| Hybrid ML-KEM in TLS inspection, SSL VPN, web admin | Roadmap: "In progress" | Sophos PQC page lists hybrid PQ TLS via OpenSSL 3.5+ and Sophos Connect client updates as "In progress"; admin console not mentioned |
| ML-DSA / SLH-DSA certificates | Not documented | |

Net effect: as of 2026-12, Sophos Firewall can see and control PQC, but does not itself negotiate it. Decrypted web sessions are re-encrypted with classical key exchange on both legs.

## Configuration

### PQC detection and control (v22 MR2+)

- Keep IPS signatures current and attach an IPS policy to rules carrying outbound web traffic. The MR2 PQC patterns identify pure and hybrid ML-KEM key exchanges but ship disabled by default: enable them in the IPS policy.
- In Web Protection / TLS inspection rules, the firewall prevents negotiation of PQC algorithms it cannot inspect. Decide per category:
  - **Inspect** (default behaviour): client is held to classical key exchange; accept that these sessions lose PQ protection.
  - **Do not decrypt**: lets browser-to-server hybrid ML-KEM survive end to end for categories where long-term confidentiality outweighs inspection (finance, health, legal).
- Record the decision; this is a deliberate trade-off, not a default to leave unexamined.

### IPsec and remote access

No PQ options exist. Configure the strongest classical profile (Site-to-site VPN > IPsec profiles):
- IKEv2 only; AES-256-GCM (or AES-256 + SHA-384); DH group 20 or 21; PFS enabled with group 20+.
- Shorter key lifetimes (IKE 8 h, IPsec 1 h); certificate authentication with short-lived certs.

## Verification

- Log viewer > IPS: filter for the PQC detection signatures to measure how much traffic already offers ML-KEM.
- Log viewer > Web filter / TLS inspection: check for sessions where PQC negotiation was blocked or downgraded.
- From a test client behind the firewall: `openssl s_client -connect pq.cloudflareresearch.com:443 -groups X25519MLKEM768` (OpenSSL 3.5+) -- if the session is decrypted the output shows the firewall's re-signing CA and a classical group; with Do-not-decrypt it shows the origin certificate and `X25519MLKEM768`.
- Log viewer and reports: compare decrypted and bypassed session counts.

## Interim hardening

- Front PQ-sensitive published applications with a PQC-capable reverse proxy or load balancer rather than WAF termination on the firewall.
- For site-to-site links that need PQ protection now, run the tunnel on a PQC-capable gateway (strongSwan 6, IOS XE, FortiGate 7.6.1+, PAN-OS 11.2+) behind the firewall, or layer an ML-KEM-capable overlay.
- TLS 1.3 only for the admin console where possible; restrict admin access to the LAN/management zone and Sophos Central.
- Inventory long-lived local CA and VPN certificates for later PQ signature migration.

## Gaps and roadmap

- Sophos targets "quantum ready by 2029" (NIST PQ or hybrid crypto in supported products); hybrid PQ TLS (OpenSSL 3.5+), ML-KEM for IPsec VPN and Sophos Connect updates are "In progress" with no release named; the admin console is not mentioned (Sophos PQC page, fetched 2026-12-05).
- Detection/control only; revisit at each MR release note.

## Sources

- https://www.sophos.com/en-us/trust/post-quantum-cryptography-at-sophos (fetched 2026-12-05; roadmap, quantum ready by 2029)
- https://www.sophos.com/en-us/blog/sophos-firewall-v22-mr2 (fetched 2026-12-04)
- https://www.sophos.com/en-us/partner-news/sophos-firewall-v22-mr2-is-now-available (title seen 2026-12-04)
- https://www.sophos.com/ja-jp/blog/sophos-firewall-v23-now-available (fetched 2026-12-04; no PQC items)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203)
- https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/ (IETF hybrid ML-KEM TLS groups)

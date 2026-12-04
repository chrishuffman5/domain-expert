# Cato Networks Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-fetch budget was exhausted during this pass. Cato's PQC knowledge-base article ("What is PQC for TLS Inspection") and its blog post ("The Post-Quantum Journey Begins", 2026-03-02) were located by search (titles, URLs and date confirmed) but their bodies were not read. Feature details below are marked [UNVERIFIED]; read the KB article in the Cato Knowledge Base before relying on a setting name.

## Quantum exposure inventory

Cato's single-pass engine does one TLS decrypt per flow at the PoP and re-encrypts toward the destination, so there are two key exchanges per inspected session.

| Use of public-key crypto | Where in Cato | Quantum risk | Urgency |
|---|---|---|---|
| Client/site to Cato PoP, inspected HTTPS | TLS Inspection presents a leaf from the Cato or customer CA | Harvest-now-decrypt-later (HNDL) on user traffic | **Urgent** |
| Cato PoP to origin (re-encrypted TLS) | Cato TLS client | HNDL on the internet leg | **Urgent** |
| TLS Inspection bypass traffic | End-to-end client-to-origin TLS inside the Cato tunnel | Depends on client and origin | Check bypass rules |
| Socket / vSocket tunnels to PoP (last mile) | Cato's own encrypted tunnel | HNDL of all site traffic, including internal protocols | **Urgent** [UNVERIFIED tunnel crypto] |
| Cato Client tunnel (mobile users, ZTNA) | Client to PoP | HNDL of user and private-app traffic | **Urgent** [UNVERIFIED tunnel crypto] |
| IPsec sites and cloud IPsec connections (IKEv1/IKEv2) | Third-party routers/firewalls, cloud VPN gateways | HNDL if IKE is classical | **Urgent** |
| TLS Inspection CA (Cato default or customer-uploaded) | Security settings | Signature forgery later; impersonation of every site | Plan; long-lived |
| CMA admin, API, SAML/SCIM, event export | Control plane | HNDL of admin sessions and logs | Medium |

## Vendor PQC status

| Claim | Status | Source |
|---|---|---|
| Cato documents "PQC for TLS Inspection" in its Knowledge Base | Confirmed (title/URL) | Cato KB (located via search) |
| Cato began its post-quantum rollout publicly in March 2026 ("The Post-Quantum Journey Begins") | Confirmed (title/date) | Cato blog (located via search) |
| TLS Inspection negotiates hybrid `X25519MLKEM768` with clients and/or origins | [UNVERIFIED] | Not read in vendor text |
| Whether PQC for TLS Inspection is on by default or a toggle | [UNVERIFIED] | |
| PQ key exchange for Socket, vSocket, Cato Client tunnels | [UNVERIFIED] | No source read |
| PQ (RFC 9370 / ML-KEM) IKE for IPsec sites | [UNVERIFIED] | No source located |
| ML-DSA inspection CA / PQC certificates | Not found | Public WebPKI does not allow PQC TLS certificates yet |

## Configuration

- **TLS Inspection policy (CMA > Security > TLS Inspection).** Read the "What is PQC for TLS Inspection" article for the PQC behaviour and any account-level control; record which legs are PQ for your account [UNVERIFIED setting name].
- **Bypass rules.** Bypassed destinations keep the client's end-to-end handshake (current browsers offer hybrid ML-KEM by default). Bypass the highest-sensitivity categories if inspection is not PQ on both legs.
- **Sockets and Cato Client.** Keep Socket firmware and Cato Client current; Cato pushes Socket software from the cloud, so ask Cato support for the PQ status of the tunnel on your current version [UNVERIFIED].
- **IPsec sites.** Prefer Sockets over third-party IPsec where you need vendor-managed crypto upgrades; for IPsec sites use IKEv2, AES-256-GCM and DH group 20/21, and check whether Cato's IPsec site settings list any post-quantum additional key exchange [UNVERIFIED].
- **Private apps.** Keep TLS 1.3 on the applications themselves (OpenSSL 3.5+, Go 1.24+, rustls) so private traffic is PQ end-to-end regardless of the tunnel.

## Verification

From an endpoint behind a Socket or with Cato Client connected, using OpenSSL 3.5+:

```bash
# Inspected path: issuer is the Cato/customer inspection CA; group is the client-to-PoP leg
openssl s_client -connect pq.cloudflareresearch.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -E 'issuer=|Negotiated TLS1.3 group'

# Origin leg as seen by the destination (Cato PoP is the TLS client)
curl -s https://pq.cloudflareresearch.com/cdn-cgi/trace | grep -E '^(kex|tls)='
# kex=X25519MLKEM768 -> the PoP negotiated hybrid PQ to the origin. [UNVERIFIED field name: confirm on your output]
```

- Compare with a bypassed destination: the origin's issuer and the browser's default hybrid group should appear.
- CMA Events (Security, TLS Inspection) record inspection outcomes; whether they record the key-exchange group is [UNVERIFIED].

## Interim hardening

- Never let inspection silently downgrade clients from hybrid to classical key exchange; document it or bypass sensitive categories.
- Use a customer-uploaded inspection CA issued from your own PKI with a short lifetime, so a later ML-DSA hierarchy is a re-issue (see the `pki` skill).
- Use TLS 1.3 on origins you control; hybrid ML-KEM exists only in TLS 1.3.
- For IPsec sites, prefer AES-256 and IKEv2 and move high-sensitivity sites to Sockets or to peers that support RFC 9370 / RFC 8784 PPK once Cato documents it.

## Gaps and roadmap

- Exact algorithms, legs and defaults of PQC for TLS Inspection: [UNVERIFIED] pending a read of the KB article.
- Tunnel (Socket, Cato Client) and IPsec PQ status: [UNVERIFIED].
- Next phases of the "post-quantum journey" were not read: [UNVERIFIED].

## Sources

- https://support.catonetworks.com/hc/en-us/articles/34309562891037 "What is PQC for TLS Inspection" (located via search 2026-12-04, not fetched)
- https://knowledge.catonetworks.com/docs/what-is-pqc-for-tls-inspection (located via search 2026-12-04, not fetched)
- https://www.catonetworks.com/blog/the-post-quantum-journey-begins (2026-03-02; located via search 2026-12-04, not fetched)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203, ML-KEM)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc8784 (IETF)

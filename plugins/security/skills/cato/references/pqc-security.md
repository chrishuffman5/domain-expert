# Cato Networks Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: Cato's KB article "What is PQC for TLS Inspection", the blog posts "The Post-Quantum Journey Begins" (2026-03-02) and "Cato's Path to Post-Quantum Readiness" (2026-12-03), and the Socket/SDP cipher-suite KB were read on 2026-12-05. The 2026-12-03 post names `X25519MLKEM768` for the Cato Client and Sockets, but not for TLS Inspection.

## Quantum exposure inventory

Cato's single-pass engine does one TLS decrypt per flow at the PoP and re-encrypts toward the destination, so there are two key exchanges per inspected session.

| Use of public-key crypto | Where in Cato | Quantum risk | Urgency |
|---|---|---|---|
| Client/site to Cato PoP, inspected HTTPS | TLS Inspection presents a leaf from the Cato or customer CA | Harvest-now-decrypt-later (HNDL) on user traffic | **Urgent** |
| Cato PoP to origin (re-encrypted TLS) | Cato TLS client | HNDL on the internet leg | **Urgent** |
| TLS Inspection bypass traffic | End-to-end client-to-origin TLS inside the Cato tunnel | Depends on client and origin | Check bypass rules |
| Socket / vSocket tunnels to PoP (last mile) | Cato's own encrypted tunnel | HNDL of all site traffic, including internal protocols. Today DTLS 1.2 with PSK suites (`PSK-AES128-GCM-SHA256` default); PSK provisioning not documented | **Urgent** |
| Cato Client tunnel (mobile users, ZTNA) | Client to PoP | HNDL of user and private-app traffic. DTLS 1.2 `ECDHE-RSA-AES128-GCM-SHA256` (classical); Windows v6.0+ hybrid TLS 1.3 where enabled | **Urgent** |
| IPsec sites and cloud IPsec connections (IKEv1/IKEv2) | Third-party routers/firewalls, cloud VPN gateways | HNDL if IKE is classical | **Urgent** |
| TLS Inspection CA (Cato default or customer-uploaded) | Security settings | Signature forgery later; impersonation of every site | Plan; long-lived |
| CMA admin, API, SAML/SCIM, event export | Control plane | HNDL of admin sessions and logs | Medium |

## Vendor PQC status

| Claim | Status | Source |
|---|---|---|
| PQC for TLS Inspection is an optional feature, disabled by default; enable it by contacting feature-releases@catonetworks.com | Confirmed | Cato KB 34309562891037 (fetched 2026-12-05) |
| When enabled, TLS Inspection logs PQC handshake parameters (key exchange and signature algorithms) for both client and server connections | Confirmed | Cato KB (fetched 2026-12-05) |
| Enforcement is per TLS Inspection rule, configured separately for Client and Server sides; requires TLS 1.3 and an Inspect action. Modes: **Standard (Recommended)** = PQC and Hybrid-PQC key exchange; **Advanced** = PQC-only key exchange | Confirmed | Cato KB (fetched 2026-12-05) |
| Exact groups offered by TLS Inspection (for example `X25519MLKEM768`) | [UNVERIFIED]: the TLS Inspection KB names ML-KEM (FIPS 203) but no group identifiers | Cato KB and blogs (fetched 2026-12-05) |
| Cato's stated scope ("Quantum-Safe SASE") covers the ZTNA client-to-PoP connection and the PoP-to-destination leg | Stated as direction, no feature detail or date | Cato blog 2026-03-02 (fetched 2026-12-05) |
| Cato Client: Windows v6.0+ negotiates `X25519MLKEM768` over TLS 1.3 to compatible PoPs when enabled for the account; DTLS 1.3 with hybrid key exchange coming (Windows/macOS first, then mobile) | Available (Windows TLS 1.3); DTLS rollout announced, no dates | Cato blog 2026-12-03 (fetched 2026-12-05) |
| Sockets/vSockets: DTLS 1.3 with `X25519MLKEM768` in upcoming releases, rolled out gradually; CMA will show the negotiated tunnel type. Today DTLS 1.2 with PSK suites | Announced, no dates | Cato blog 2026-12-03 (fetched 2026-12-05); Cato cipher-suite KB (fetched 2026-12-05) |
| IPsec IKEv2: RFC 8784 post-quantum PPK (same PPK on both peers, AES-256-GCM) available where enabled; RFC 9370 ML-KEM additional key exchange announced | PPK available; RFC 9370 announced, no dates | Cato blog 2026-12-03 (fetched 2026-12-05) |
| PoP-to-PoP backbone DTLS 1.3 hybrid; CMA browser/API PQ TLS by default when the client supports it | Announced, no dates | Cato blog 2026-12-03 (fetched 2026-12-05) |
| ML-DSA inspection CA / PQC certificates | Not found; the blog notes signatures follow a slower ecosystem curve | Cato blog (fetched 2026-12-05) |

## Configuration

- **TLS Inspection policy.** After Cato enables the feature (email feature-releases@catonetworks.com), go to **Security > TLS Inspection**, open an Inspect rule, set the PQC **Client** and **Server** settings (Standard = PQC plus hybrid, recommended; Advanced = PQC-only, which will break classical-only peers), then **Save** and **Publish**. Start with Standard on both sides; reserve Advanced for rules whose clients and destinations you know are PQ-capable.
- **Bypass rules.** Bypassed destinations keep the client's end-to-end handshake (current browsers offer hybrid ML-KEM by default). Bypass the highest-sensitivity categories if inspection is not PQ on both legs.
- **Sockets and Cato Client.** Keep Socket firmware and Cato Client current; Cato pushes Socket software from the cloud. Upgrade Windows Clients to v6.0+ and ask Cato to enable PQ for the account; for supported tunnels PQ key exchange is a tunnel requirement with no separate opt-in (Cato blog 2026-12-03). Check the negotiated tunnel type in the CMA once it is shown.
- **IPsec sites.** Prefer Sockets over third-party IPsec where you need vendor-managed crypto upgrades; for IPsec sites use IKEv2, AES-256-GCM and DH group 20/21, and configure an RFC 8784 post-quantum PPK on both peers where Cato has enabled it. RFC 9370 ML-KEM is announced without a date.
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
- With the feature enabled, TLS Inspection events record client-side and server-side key exchange and signature algorithms (fetched 2026-12-05); exact event field names [UNVERIFIED].

## Interim hardening

- Never let inspection silently downgrade clients from hybrid to classical key exchange; document it or bypass sensitive categories.
- Use a customer-uploaded inspection CA issued from your own PKI with a short lifetime, so a later ML-DSA hierarchy is a re-issue (see the `pki` skill).
- Use TLS 1.3 on origins you control; hybrid ML-KEM exists only in TLS 1.3.
- For IPsec sites, prefer AES-256 and IKEv2 and add an RFC 8784 PPK now where enabled, and move to RFC 9370 ML-KEM when Cato ships it.

## Gaps and roadmap

- Exact ML-KEM group identifiers for TLS Inspection: [UNVERIFIED]; not named in the KB.
- Socket DTLS 1.3 PQ, Cato Client DTLS PQ, RFC 9370 IKE, PoP-to-PoP and CMA PQ: announced 2026-12-03 as rolling out "in the coming weeks", with no dates.
- How Socket DTLS PSKs are provisioned and rotated: not stated in the cipher-suite KB as of 2026-12-05.

## Sources

- https://support.catonetworks.com/hc/en-us/articles/34309562891037 "What is PQC for TLS Inspection" (fetched 2026-12-05)
- https://knowledge.catonetworks.com/docs/what-is-pqc-for-tls-inspection (located via search 2026-12-04, not fetched)
- https://www.catonetworks.com/blog/the-post-quantum-journey-begins (2026-03-02; fetched 2026-12-05)
- https://www.catonetworks.com/blog/the-joint-statement-and-catos-path-to-post-quantum-readiness/ (2026-12-03; fetched 2026-12-05)
- https://support.catonetworks.com/hc/en-us/articles/115005910469-Cipher-Suites-Used-by-the-Cato-Socket-and-SDP-Client (fetched 2026-12-05)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203, ML-KEM)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc8784 (IETF)

# Zscaler Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: on 2026-12-05 the two Zscaler PQC blogs (2026-02-17 launch, 2026-11-12 governance) were read. They are product-marketing posts, not Help Center configuration pages, so menu paths and exact field names below are still marked [UNVERIFIED] where noted.

## Quantum exposure inventory

Zscaler is a TLS-terminating proxy, so it decides the key exchange on two separate legs. Your browser's default hybrid ML-KEM protects only the leg it negotiates with Zscaler.

| Use of public-key crypto | Where in Zscaler | Quantum risk | Urgency |
|---|---|---|---|
| Client to ZIA, inspected HTTPS | ZIA presents a forged leaf from the Zscaler or custom intermediate CA; ZIA's TLS server stack picks the group | Harvest-now-decrypt-later (HNDL) on user traffic | **Urgent** |
| ZIA to origin (re-originated TLS) | ZIA's TLS client stack | HNDL on the internet leg, which is the leg most exposed to capture | **Urgent** |
| Bypassed (not inspected) HTTPS | End-to-end client-to-origin TLS inside the Zscaler tunnel | Depends on the client and origin only | Check the bypass list |
| Z-Tunnel 2.0 (DTLS) and Z-Tunnel 1.0 (HTTP CONNECT/TLS) from Client Connector | ZCC to ZIA service edge | HNDL of tunnel metadata and any non-TLS traffic carried inside | High |
| ZPA microtunnels (Client Connector and App Connector to ZPA broker, TLS/DTLS on 443) | ZPA cloud | HNDL of private-app traffic, including plaintext internal protocols | **Urgent** for internal apps without their own TLS |
| Office IPsec tunnels (IKEv1/IKEv2) to ZIA | Location tunnels | HNDL if the IKE exchange is classical | **Urgent** |
| Office GRE tunnels to ZIA | Location tunnels | GRE is not encrypted; only inner TLS protects the traffic | Treat as cleartext |
| SSL inspection CA (Zscaler root or custom intermediate) | ZIA policy | Signature forgery later; a forged inspection CA would let an attacker impersonate every site to every user | Plan; long-lived |
| Admin portal, API, SAML/SCIM, log streaming (NSS/Cloud NSS) | Zscaler control plane | HNDL of admin sessions and logs | Medium |

## Vendor PQC status

| Claim | Status | Source |
|---|---|---|
| ZIA inline inspection supports hybrid PQC (ML-KEM) key exchange in TLS 1.3, announced 2026-02-17; existing SSL inspection policies apply "without any configuration changes" | Confirmed | Quantum-ready SSE blog (fetched 2026-12-05) |
| Negotiation is client-driven: if the ClientHello offers a hybrid group, ZIA uses it on the client leg independent of the server, and ZIA's own ClientHello to the origin offers PQC; each leg is negotiated independently | Confirmed | Both blogs (fetched 2026-12-05) |
| Hybrid groups supported by ZIA: `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024` (Zscaler cites the IETF hybrid ML-KEM draft, now published as an RFC per the blog) | Confirmed | Govern-and-inspect blog, 2026-11-12 (fetched 2026-12-05) |
| Compact groups `SecP256r1MLKEM512` and `MLKEM512X25519` (Zscaler-registered at IANA) are only "targeted for upcoming support in OpenSSL 4.2"; not a shipping option | Roadmap | Govern-and-inspect blog (fetched 2026-12-05) |
| Custom Crypto Profiles let admins govern allowed PQ and hybrid key-exchange mechanisms, separately for source (client) and destination (origin) traffic | Confirmed (feature name); exact menu path [UNVERIFIED] | Govern-and-inspect blog (fetched 2026-12-05) |
| Web Insights logs carry six dedicated PQC fields (classical vs PQC, client-proposed groups, negotiated client and server key exchange, signature schemes), streamable via NSS, with a "Post Quantum Cryptography Visibility" report | Confirmed; exact field names [UNVERIFIED] | Govern-and-inspect blog (fetched 2026-12-05) |
| Office IPsec tunnels: IKEv2 post-quantum pre-shared keys (PPK, RFC 8784) mixed into IKE key derivation; not ML-KEM in IKE (no RFC 9370 option stated) | Confirmed | Both blogs (fetched 2026-12-05) |
| PQ key exchange for Z-Tunnel 2.0, ZPA microtunnels or App Connector | No PQC statement found in Zscaler PQC blogs as of 2026-12-05 | Both blogs (fetched 2026-12-05) |
| ML-DSA / SLH-DSA inspection CA or ML-DSA certificates | Not found | No source located; public WebPKI does not allow PQC TLS certificates yet |
| FIPS 140-3 validation of an ML-KEM implementation (including ZIA/ZPA for government clouds) | [UNVERIFIED] | Check the CMVP listing |

## Configuration

PQ inspection needs no switch: existing SSL inspection policy applies, and ZIA mirrors what the client offers (fetched 2026-12-05). Work the problem from both ends:

- **Inspection policy and Custom Crypto Profiles.** Use Custom Crypto Profiles to restrict or require PQ/hybrid key exchange separately for client-side and origin-side traffic. The Admin Portal menu path is not given in the blogs [UNVERIFIED]; confirm availability on your cloud (zscaler.net, zscalerone.net, zscalertwo.net, zscloud.net, zscalergov.net, etc.) with Zscaler support, especially government clouds [UNVERIFIED].
- **Bypass rules.** Traffic you bypass (certificate-pinned apps, finance/health categories) keeps the end-to-end key exchange of the client and origin. Bypass is the way to preserve a client's PQ handshake if inspection is not yet PQ on both legs.
- **Client Connector.** Keep ZCC current and use Z-Tunnel 2.0 so all traffic (not only HTTP) is carried in the tunnel; no PQC statement for the tunnel itself was found in Zscaler PQC blogs as of 2026-12-05.
- **Office tunnels.** Prefer IPsec over GRE where confidentiality on the underlay matters. Zscaler's PQ option for IPsec is IKEv2 PPK (RFC 8784) from PPK-ready customer endpoints; configure a PPK on both the CPE and the ZIA VPN credential (exact ZIA field name [UNVERIFIED]). No ML-KEM-in-IKE (RFC 9370) option was stated.
- **ZPA.** For internal applications, keep application-layer TLS on the app itself so private-app confidentiality does not depend only on the ZPA tunnel.

## Verification

Run from a managed endpoint with Client Connector on and OpenSSL 3.5+:

```bash
# Inspected path: issuer should be the Zscaler/custom inspection CA; the group is the client-to-ZIA leg
openssl s_client -connect pq.cloudflareresearch.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -E 'issuer=|Negotiated TLS1.3 group'
# If the handshake fails only with -groups X25519MLKEM768, the client leg is classical-only.

# Origin leg: Cloudflare's trace endpoint reports what the connecting client (here, ZIA) negotiated
curl -s https://pq.cloudflareresearch.com/cdn-cgi/trace | grep -E '^(kex|tls)='
# kex=X25519MLKEM768 means ZIA spoke hybrid PQ to the origin. [UNVERIFIED field name: confirm on your output]
```

- Browser check: Chrome/Edge DevTools > Security shows the key exchange of the client-to-ZIA leg for inspected sites.
- Compare an inspected URL against a bypassed one; the bypassed one should show the origin's certificate and the browser's default hybrid group.
- ZIA Web Insights records the negotiated client-side and server-side key exchange per transaction in dedicated PQC fields, and the "Post Quantum Cryptography Visibility" report summarizes them (fetched 2026-12-05). Exact column names [UNVERIFIED].

## Interim hardening

- Never let inspection silently downgrade users: if ZIA is classical on either leg, record the downgrade as an accepted risk, or bypass the highest-sensitivity categories so the end-to-end PQ handshake survives.
- Always use IPsec rather than GRE for office tunnels that cross untrusted networks; GRE gives no confidentiality at all.
- Keep internal apps behind ZPA on their own TLS 1.3 (with an OpenSSL 3.5+/Go 1.24+ stack where possible) so private traffic is PQ end-to-end regardless of the tunnel.
- Use a custom intermediate inspection CA from your own PKI with a short lifetime, so moving to an ML-DSA hierarchy later is a re-issue, not a rebuild (see the `pki` skill).
- Prefer TLS 1.3 on origins you control; hybrid ML-KEM exists only in TLS 1.3.

## Gaps and roadmap

- Groups are documented (above); Custom Crypto Profile menu path and Web Insights field names: [UNVERIFIED].
- PQ protection of Z-Tunnel 2.0, ZPA microtunnels and App Connector: no PQC statement found in Zscaler PQC blogs as of 2026-12-05. IPsec is PPK (RFC 8784) only.
- Compact ML-KEM-512 hybrid groups are roadmap (OpenSSL 4.2).
- PQC inspection CA (ML-DSA) is blocked on browser and OS trust support; nothing announced.

## Sources

- https://www.zscaler.com/blogs/product-insights/future-proofing-enterprise-traffic-how-govern-and-inspect-post-quantum (fetched 2026-12-05)
- https://www.zscaler.com/blogs/product-insights/leading-security-service-edge-now-quantum-ready (fetched 2026-12-05)
- https://www.zscaler.com/blogs/product-insights/future-proof-security-first-quantum-ready-security-service-edge-sse (located via search 2026-12-04, not fetched)
- https://www.zscaler.com/resources/brochures/post-quantum-cryptography-inspection.pdf (located via search 2026-12-04, not fetched)
- https://www.zscaler.com/resources/solution-briefs/post-quantum-cryptography.pdf (located via search 2026-12-04, not fetched)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203, ML-KEM)
- https://www.rfc-editor.org/rfc/rfc8784 (IETF, IKEv2 post-quantum preshared keys)
- https://www.rfc-editor.org/rfc/rfc9370 (IETF, multiple key exchanges in IKEv2)

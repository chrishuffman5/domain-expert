# Zscaler Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-fetch budget was exhausted during this pass. Zscaler's PQC pages were located by search (titles and URLs confirmed) but their bodies were not read, so every feature detail below is marked [UNVERIFIED]. Re-verify against the Zscaler Help Center before relying on a specific setting name.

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
| Zscaler markets the Zero Trust Exchange / SSE as "quantum-ready" | Vendor blog titles | Zscaler blogs (located via search) |
| ZIA can inspect post-quantum TLS 1.3 traffic and apply policy to it ("govern and inspect post-quantum traffic", "Post-Quantum TLS 1.3 Inspection: Closing the PQC Gap") | Vendor blog and brochure titles | Zscaler blog, PQC inspection brochure (located via search) |
| Hybrid group offered on client and origin legs is `X25519MLKEM768` | [UNVERIFIED] | Not read in vendor text |
| Policy control to allow, block or force classical fallback for PQ handshakes | [UNVERIFIED] | Implied by "govern"; setting name not confirmed |
| PQ key exchange for Z-Tunnel 2.0, ZPA microtunnels, or IKE on office IPsec tunnels | [UNVERIFIED] | No source located |
| ML-DSA / SLH-DSA inspection CA or ML-DSA certificates | Not found | No source located; public WebPKI does not allow PQC TLS certificates yet |
| FIPS 140-3 validation of an ML-KEM implementation (including ZIA/ZPA for government clouds) | [UNVERIFIED] | Check the CMVP listing |

## Configuration

There is no customer-side PQC switch documented in the material reviewed [UNVERIFIED]. Work the problem from both ends:

- **Inspection policy (ZIA Admin Portal > Policy > SSL Inspection).** Confirm with Zscaler support that your cloud (zscaler.net, zscalerone.net, zscalertwo.net, zscloud.net, zscalergov.net, etc.) runs the PQ-capable inspection release, and whether a PQ allow/block control exists for your tenant [UNVERIFIED].
- **Bypass rules.** Traffic you bypass (certificate-pinned apps, finance/health categories) keeps the end-to-end key exchange of the client and origin. Bypass is the way to preserve a client's PQ handshake if inspection is not yet PQ on both legs.
- **Client Connector.** Keep ZCC current and use Z-Tunnel 2.0 so all traffic (not only HTTP) is carried in the tunnel; PQ status of the tunnel itself is [UNVERIFIED].
- **Office tunnels.** Prefer IPsec over GRE where confidentiality on the underlay matters. Zscaler's supported IKE proposals are documented per data center; no RFC 9370 / ML-KEM IKE option was found [UNVERIFIED].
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
- ZIA Web Insights logs record SSL/TLS details for inspected transactions; whether they record the key-exchange group is [UNVERIFIED].

## Interim hardening

- Never let inspection silently downgrade users: if ZIA is classical on either leg, record the downgrade as an accepted risk, or bypass the highest-sensitivity categories so the end-to-end PQ handshake survives.
- Always use IPsec rather than GRE for office tunnels that cross untrusted networks; GRE gives no confidentiality at all.
- Keep internal apps behind ZPA on their own TLS 1.3 (with an OpenSSL 3.5+/Go 1.24+ stack where possible) so private traffic is PQ end-to-end regardless of the tunnel.
- Use a custom intermediate inspection CA from your own PKI with a short lifetime, so moving to an ML-DSA hierarchy later is a re-issue, not a rebuild (see the `pki` skill).
- Prefer TLS 1.3 on origins you control; hybrid ML-KEM exists only in TLS 1.3.

## Gaps and roadmap

- Exact groups, defaults and policy controls of PQ inspection: [UNVERIFIED].
- PQ protection of Z-Tunnel 2.0, ZPA microtunnels and IPsec IKE: [UNVERIFIED].
- PQC inspection CA (ML-DSA) is blocked on browser and OS trust support; nothing announced.

## Sources

- https://www.zscaler.com/blogs/product-insights/future-proofing-enterprise-traffic-how-govern-and-inspect-post-quantum (located via search 2026-12-04, not fetched)
- https://www.zscaler.com/blogs/product-insights/leading-security-service-edge-now-quantum-ready (located via search 2026-12-04, not fetched)
- https://www.zscaler.com/blogs/product-insights/future-proof-security-first-quantum-ready-security-service-edge-sse (located via search 2026-12-04, not fetched)
- https://www.zscaler.com/resources/brochures/post-quantum-cryptography-inspection.pdf (located via search 2026-12-04, not fetched)
- https://www.zscaler.com/resources/solution-briefs/post-quantum-cryptography.pdf (located via search 2026-12-04, not fetched)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203, ML-KEM)
- https://www.rfc-editor.org/rfc/rfc9370 (IETF, multiple key exchanges in IKEv2)

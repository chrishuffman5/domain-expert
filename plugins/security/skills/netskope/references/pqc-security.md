# Netskope Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the Netskope docs page "Post-Quantum Cryptography Support" was read on 2026-12-05 and settles the SWG claims below. The press release and white paper were not re-read.

## Quantum exposure inventory

The Netskope SWG is an active TLS proxy: it terminates the client's TLS and re-originates TLS to the destination, so each leg has its own key exchange.

| Use of public-key crypto | Where in Netskope | Quantum risk | Urgency |
|---|---|---|---|
| Client to NewEdge SWG, decrypted HTTPS | Netskope presents a leaf signed by the tenant's SSL decryption CA | Harvest-now-decrypt-later (HNDL) on user traffic | **Urgent** |
| NewEdge to origin (re-originated TLS) | Netskope proxy TLS client | HNDL on the internet leg | **Urgent** |
| SSL Bypass (not decrypted) traffic | End-to-end client-to-origin TLS inside the steering tunnel | Depends on client and origin | Check bypass list |
| Netskope Client tunnel (DTLS/TLS to NewEdge PoP) | Client steering | HNDL of tunnel content that is not itself TLS | High |
| Netskope Private Access (NPA) Client-to-Publisher path | NPA tunnels via NewEdge | HNDL of private-app traffic, including plaintext internal protocols | **Urgent** for apps without their own TLS |
| IPsec / GRE steering from offices | IKE for IPsec; GRE has no encryption | HNDL (IPsec), cleartext (GRE) | **Urgent** |
| SSL decryption CA (Netskope-generated or customer-provided) | Tenant settings | Signature forgery later; impersonation of every site | Plan; long-lived |
| API-based CASB (OAuth to SaaS APIs), REST API, Cloud Exchange, log streaming | Control plane | HNDL of tokens and data pulled from SaaS | Medium to high |

## Vendor PQC status

| Claim | Status | Source |
|---|---|---|
| NG-SWG supports hybrid `X25519MLKEM768` in TLS 1.3, Beta starting in NG-SWG Release 137; it is the only PQC group (`p256_mlkem512`, `p256_mlkem768`, `x25519_mlkem512` are not supported) | Confirmed | PQC Support docs page (fetched 2026-12-05) |
| Front-end (client to proxy) and back-end (proxy to destination) legs are negotiated independently, each behind its own per-tenant feature flag that Netskope Support enables; no self-service UI toggle | Confirmed | PQC Support docs page (fetched 2026-12-05) |
| Works with Netskope Client, Explicit Proxy, Proxy Chaining, GRE, IPsec and Secure Forwarder steering, in commercial and compliance environments | Confirmed | PQC Support docs page (fetched 2026-12-05) |
| Falls back to classical (X25519, P-256) if the peer lacks the hybrid group; no sessions are dropped; TLS 1.2 stays classical; PQ handshakes cost more CPU | Confirmed | PQC Support docs page (fetched 2026-12-05) |
| PQ for the Netskope Client tunnel itself, NPA, or IKE on IPsec steering | No PQC statement found in the Netskope PQC docs page as of 2026-12-05 | |
| ML-DSA decryption CA / PQC certificates | Not supported: ML-DSA is explicitly out of this release | PQC Support docs page (fetched 2026-12-05) |
| FIPS 140-3 validation of ML-KEM | Not claimed by the docs page (it cites FIPS 203 only); check the CMVP listing | PQC Support docs page (fetched 2026-12-05) |

Netskope also published a 2025 white paper, "Preparing for a Future with Post Quantum Cryptography" (located via search), which is guidance rather than a feature reference.

## Configuration

- **Enablement.** Open a Netskope Support case to enable the front-end and/or back-end PQC feature flags for the tenant (Beta from NG-SWG Release 137); there is no admin-console toggle. Enabling one leg first is supported. Record which legs are on, and watch proxy CPU after enablement.
- **SSL Bypass.** Bypassed traffic keeps the client's own end-to-end handshake (Chrome, Edge, Firefox and Safari offer hybrid ML-KEM by default). Use bypass for the most sensitive categories until both proxy legs are confirmed PQ.
- **Netskope Client.** Keep the client current and steer all traffic through the tunnel rather than PAC/explicit proxy, so the steering path is consistent and auditable.
- **IPsec steering.** Prefer IPsec over GRE across untrusted networks; the SWG PQC feature covers the inner TLS on these access methods, and no ML-KEM IKE proposal was found in the PQC docs page as of 2026-12-05.
- **NPA.** Keep TLS 1.3 on the private apps themselves (OpenSSL 3.5+, Go 1.24+, rustls) so private traffic is PQ end-to-end whatever the tunnel does.

## Verification

From a steered endpoint with OpenSSL 3.5+:

```bash
# Decrypted path: issuer should be the Netskope decryption CA; the group is the client-to-Netskope leg
openssl s_client -connect pq.cloudflareresearch.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -E 'issuer=|Negotiated TLS1.3 group'

# Origin leg as seen by the destination (Netskope is the TLS client here)
curl -s https://pq.cloudflareresearch.com/cdn-cgi/trace | grep -E '^(kex|tls)='
# kex=X25519MLKEM768 -> Netskope negotiated hybrid PQ to the origin. [UNVERIFIED field name: confirm on your output]
```

- Repeat with a bypassed destination: you should see the origin's real issuer and the browser's default hybrid group.
- Skope IT / transaction events carry TLS fields for decrypted traffic; the PQC docs page documents no key-exchange logging field as of 2026-12-05, so rely on the handshake tests above.

## Interim hardening

- Never let decryption silently downgrade users to classical key exchange; if a leg is classical, document it or bypass high-sensitivity categories.
- Always use IPsec rather than GRE where the underlay is untrusted.
- Use a customer-provided intermediate decryption CA from your own PKI with a short lifetime so a later ML-DSA hierarchy is a re-issue (see the `pki` skill).
- Prefer TLS 1.3 on origins you control; hybrid ML-KEM requires TLS 1.3.
- Inventory API-CASB connections and Cloud Exchange integrations; their TLS stacks are Netskope's and the SaaS vendor's, not yours.

## Gaps and roadmap

- SWG PQC is Beta and Support-enabled only; GA date and self-service controls not published.
- Tunnel (DTLS, IPsec IKE) and NPA PQ status: no PQC statement found in the Netskope PQC docs page as of 2026-12-05.
- PQC decryption CA: ML-DSA explicitly not in the current release; nothing announced.

## Sources

- https://docs.netskope.com/en/post-quantum-cryptography-support (fetched 2026-12-05)
- https://docs.netskope.com/en/ssl-decryption (located via search 2026-12-04, not fetched)
- https://www.netskope.com/?p=76630 "Netskope Adds PQC Key Exchange to Next Gen SWG" (located via search 2026-12-04, not fetched)
- https://www.netskope.com/wp-content/uploads/2025/05/2025-06-Preparing-for-a-Future-with-Post-Quantum-Cryptography-WP-828-2.pdf (located via search 2026-12-04, not fetched)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203, ML-KEM)
- https://www.rfc-editor.org/rfc/rfc9370 (IETF, multiple key exchanges in IKEv2)

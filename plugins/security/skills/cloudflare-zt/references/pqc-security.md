# Cloudflare Zero Trust (Cloudflare One) Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: Cloudflare's edge and origin PQ behaviour below was read from Cloudflare's SSL/TLS PQC docs on 2026-12-04 (shared research with other skills in this marketplace). The shared web-fetch and search budgets were exhausted before the Cloudflare One-specific pages (WARP, Gateway, Tunnel, Cloudflare WAN) could be read; those rows are marked [UNVERIFIED] and must be checked in developers.cloudflare.com before you quote a version number.

## Quantum exposure inventory

| Use of public-key crypto | Cloudflare One component | Quantum risk | Urgency |
|---|---|---|---|
| Browser to Cloudflare edge for Access-protected apps (clientless) | Edge TLS termination | Harvest-now-decrypt-later (HNDL) | **Urgent** (PQ by default, see below) |
| WARP client to Cloudflare (device tunnel) | WireGuard or MASQUE tunnel | HNDL of all device traffic | **Urgent** |
| Gateway HTTP inspection: client leg and Cloudflare-to-origin leg | Gateway TLS decryption | HNDL on both legs; downgrade risk | **Urgent** |
| Cloudflare to origin for public hostnames | Edge-to-origin TLS | HNDL on the origin leg | **Urgent** |
| Cloudflare Tunnel (`cloudflared` to edge) | QUIC or HTTP/2 over TLS | HNDL of private-app traffic | **Urgent** |
| Cloudflare WAN (Magic WAN) IPsec / GRE on-ramps | IKE; GRE unencrypted | HNDL (IPsec), cleartext (GRE) | **Urgent** |
| Gateway inspection CA (Cloudflare-managed or customer-uploaded) | Zero Trust certificates | Signature forgery later | Plan; long-lived |
| Access JWTs (`CF_Authorization`), service tokens, mTLS client certificates | Access | Forgery later (signatures) | Lower; short-lived tokens |
| Dashboard, API tokens, Logpush | Control plane | HNDL of admin and log traffic | Medium |

## Vendor PQC status

| Claim | Status | Source |
|---|---|---|
| All websites and APIs served through Cloudflare over TLS 1.3 support hybrid post-quantum key agreement (`X25519MLKEM768`); PQ only if the client also offers it | Verified | Cloudflare SSL/TLS docs, "Post-quantum cryptography" |
| Cloudflare prefers PQ key agreement to origins that support it (automatic, on by default) | Verified | Cloudflare docs, "PQC to origin" |
| Access-protected web apps therefore get PQ on the browser leg with current Chrome/Edge/Firefox/Safari | Follows from the edge behaviour | Cloudflare SSL/TLS docs |
| WARP client is PQ when using the MASQUE tunnel protocol; WireGuard mode is not PQ | [UNVERIFIED] | Cloudflare One docs not read in this pass |
| Gateway HTTP inspection negotiates PQ with clients and with origins | [UNVERIFIED] | |
| `cloudflared` supports a post-quantum mode for Tunnel connections to the edge | [UNVERIFIED] | |
| Cloudflare WAN IPsec with hybrid ML-KEM IKE | [UNVERIFIED] | |
| ML-DSA certificates / PQC inspection CA | Not supported for public TLS: CA/B Forum allows no PQC TLS certs | `pki` skill research |

## Configuration

- **Access (clientless).** Nothing to enable; the edge offers `X25519MLKEM768` on TLS 1.3. Set the zone's minimum TLS version and enable TLS 1.3 (SSL/TLS > Edge Certificates) so PQ-capable clients can use it.
- **WARP client.** Set the device profile's tunnel protocol to MASQUE (Settings > WARP Client > Device settings > profile) and keep WARP current; MASQUE is the path Cloudflare positions for PQ [UNVERIFIED minimum WARP version]. Treat WireGuard-mode devices as classical.
- **Gateway TLS decryption.** Keep inspection enabled for policy, but confirm PQ on both legs with the tests below; for destinations where PQ end-to-end matters more than inspection, add a Do Not Inspect rule.
- **Cloudflare Tunnel.** Run current `cloudflared` with the QUIC transport; check `cloudflared tunnel run --help` on your version for a post-quantum option [UNVERIFIED flag name] and prefer it where available.
- **Origins.** Run TLS 1.3 with an OpenSSL 3.5+, BoringSSL, AWS-LC, Go 1.24+ or rustls stack on origins so Cloudflare's automatic PQ-to-origin can negotiate `X25519MLKEM768`.
- **Cloudflare WAN.** Use IPsec rather than GRE over untrusted networks; check Cloudflare WAN docs for a PQ IKE option [UNVERIFIED].

## Verification

```bash
# Client-to-edge leg (OpenSSL 3.5+)
openssl s_client -connect app.example.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -E 'issuer=|Negotiated TLS1.3 group'

# What the edge saw from the connecting client (from a WARP device with Gateway inspection on,
# this is Gateway's egress, i.e. the origin leg)
curl -s https://pq.cloudflareresearch.com/cdn-cgi/trace | grep -E '^(kex|tls|warp|gateway)='
# kex=X25519MLKEM768 confirms hybrid PQ. [UNVERIFIED field names: confirm on your output]

# Origin readiness for PQ-to-origin
openssl s_client -connect origin.internal.example:443 -tls1_3 -groups X25519MLKEM768 </dev/null
```

- WARP: `warp-cli settings` shows the active tunnel protocol (MASQUE or WireGuard) [UNVERIFIED output field].
- Browser: DevTools > Security shows `X25519MLKEM768` for an Access app or an inspected site.

## Interim hardening

- Move every WARP device profile to MASQUE and retire WireGuard-mode profiles once validated [UNVERIFIED PQ claim; harmless if wrong].
- Upgrade origins to a PQ-capable TLS stack; Cloudflare already offers PQ to them, so the origin is usually the missing half.
- Use short-lived Access JWTs and service tokens; signatures are a forgery-later risk only, but short lifetimes make the later algorithm swap a rotation.
- Upload a customer inspection CA from your own PKI with a short lifetime (see the `pki` skill).
- Never use GRE on-ramps across untrusted networks.

## Gaps and roadmap

- Cloudflare One component-level PQ details (WARP MASQUE minimum version, Gateway legs, `cloudflared` flag, Cloudflare WAN IPsec): [UNVERIFIED] in this pass.
- PQ certificates on the public edge wait on CA/B Forum; Cloudflare and Let's Encrypt are pursuing Merkle Tree Certificates (see the `pki` skill).

## Sources

- https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (fetched 2026-12-04 via cloudflare-docs GitHub source, shared marketplace research)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/ (fetched 2026-12-04 via cloudflare-docs GitHub source, shared marketplace research)
- https://pq.cloudflareresearch.com/ (Cloudflare Research PQ test endpoint)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203, ML-KEM)

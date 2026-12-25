# Cloudflare Zero Trust (Cloudflare One) Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: Cloudflare's edge and origin PQ behaviour below was read from Cloudflare's SSL/TLS PQC docs on 2026-12-04 (shared research with other skills in this marketplace). The Cloudflare One-specific pages ("PQC and Zero Trust", "PQC in Cloudflare products", Tunnel cipher suites, the post-quantum WARP blog) were read on 2026-12-05.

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
| Cloudflare One Client (formerly WARP) uses MASQUE over TLS 1.3 with hybrid ML-KEM (`X25519MLKEM768`), protecting any protocol in the tunnel. PQ key agreement first shipped in desktop 2025.5.893.0, iOS 1.11, Android 2.4.2; MDM override `enable_post_quantum` | Confirmed | PQC and Zero Trust; PQC in Cloudflare products; post-quantum WARP blog (fetched 2026-12-05) |
| WireGuard tunnel mode is not PQ | No PQC statement for WireGuard mode found in Cloudflare PQC docs as of 2026-12-05 (PQ is documented only for MASQUE) | |
| Gateway TLS decryption: no client-side TLS leg of its own; the client leg is protected by the PQ on-ramp (One Client MASQUE or Cloudflare IPsec). Origin leg uses `X25519MLKEM768` when the origin supports it | Confirmed | PQC and Zero Trust; PQC in Cloudflare products (fetched 2026-12-05) |
| Cloudflare Tunnel: "All tunnel connections use TLS 1.3 and post-quantum encryption by default" (`X25519MLKEM768`); no flag needed | Confirmed | Tunnel cipher suites page; PQC in Cloudflare products (fetched 2026-12-05) |
| Cloudflare WAN (Magic WAN) IPsec: IKEv2 with ML-KEM-768/1024 as an additional key exchange alongside DH group 20 (RFC 9370, draft-ietf-ipsecme-ikev2-mlkem); downgrade protection (`IKE_SA_INIT_FULL_TRANSCRIPT_AUTH`) in beta. Cloudflare One Appliance 2026.2.0+ keys IPsec over TLS 1.3 with hybrid ML-KEM | Confirmed | PQC and Zero Trust; PQC in Cloudflare products (fetched 2026-12-05) |
| Access for Infrastructure (SSH proxy) uses `mlkem768x25519-sha256` on ingress and egress SSH by default | Confirmed | PQC in Cloudflare products (fetched 2026-12-05) |
| Logpush / Log Explorer field `ClientTLSKeyExchangeGroup` records the negotiated client key exchange | Confirmed | Cloudflare blog "Is your domain using post-quantum encryption?" 2026-09-29 (fetched 2026-12-05) |
| ML-DSA certificates / PQC inspection CA | Not supported for public TLS: CA/B Forum allows no PQC TLS certs | `pki` skill research |

## Configuration

- **Access (clientless).** Nothing to enable; the edge offers `X25519MLKEM768` on TLS 1.3. Set the zone's minimum TLS version and enable TLS 1.3 (SSL/TLS > Edge Certificates) so PQ-capable clients can use it.
- **Cloudflare One Client (WARP).** Set the device profile's tunnel protocol to MASQUE (Team & Resources > Devices, device profile; MASQUE is the default) and keep clients at or above desktop 2025.5.893.0 / iOS 1.11 / Android 2.4.2; MDM deployments can force PQ with `enable_post_quantum` set to true. PQ is documented only for MASQUE, so treat WireGuard-mode devices as classical.
- **Gateway TLS decryption.** Keep inspection enabled for policy. The client leg is only as PQ as the on-ramp (use MASQUE or Cloudflare IPsec; PAC/proxy-endpoint on-ramps are not covered in the PQC docs); the origin leg is PQ only if the origin offers `X25519MLKEM768`.
- **Cloudflare Tunnel.** Tunnel connections are PQ by default; nothing to enable. Keep `cloudflared` current (minimum PQ-default version is not stated in the docs read).
- **Origins.** Run TLS 1.3 with an OpenSSL 3.5+, BoringSSL, AWS-LC, Go 1.24+ or rustls stack on origins so Cloudflare's automatic PQ-to-origin can negotiate `X25519MLKEM768`.
- **Cloudflare WAN.** Use IPsec rather than GRE over untrusted networks. For third-party IPsec peers, configure IKEv2 with an RFC 9370 additional key exchange of ML-KEM-768 or ML-KEM-1024 plus DH group 20; check Cloudflare's tested-vendor list for your router. Cloudflare One Appliances on 2026.2.0+ are PQ without IKE.

## Verification

```bash
# Client-to-edge leg (OpenSSL 3.5+)
openssl s_client -connect app.example.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -E 'issuer=|Negotiated TLS1.3 group'

# What the edge saw from the connecting client (from a WARP device with Gateway inspection on,
# this is Gateway's egress, i.e. the origin leg)
curl -s https://pq.cloudflareresearch.com/cdn-cgi/trace | grep -E '^(kex|tls|warp|gateway)='
# kex=X25519MLKEM768 confirms hybrid PQ. [UNVERIFIED field names: confirm on your output]
# For your own zones, the Logpush/Log Explorer field ClientTLSKeyExchangeGroup is the documented record.

# Origin readiness for PQ-to-origin
openssl s_client -connect origin.internal.example:443 -tls1_3 -groups X25519MLKEM768 </dev/null
```

- Cloudflare One Client: `warp-cli tunnel stats` shows the ciphersuite in use, with and without PQC (post-quantum WARP blog, fetched 2026-12-05); exact output fields [UNVERIFIED].
- Browser: DevTools > Security shows `X25519MLKEM768` for an Access app or an inspected site.

## Interim hardening

- Move every WARP device profile to MASQUE and retire WireGuard-mode profiles once validated; MASQUE is the only documented PQ tunnel.
- Upgrade origins to a PQ-capable TLS stack; Cloudflare already offers PQ to them, so the origin is usually the missing half.
- Use short-lived Access JWTs and service tokens; signatures are a forgery-later risk only, but short lifetimes make the later algorithm swap a rotation.
- Upload a customer inspection CA from your own PKI with a short lifetime (see the `pki` skill).
- Never use GRE on-ramps across untrusted networks.

## Gaps and roadmap

- PQ signatures: "not yet" for the One Client, Tunnel, IPsec and SSH host keys/short-lived certificates (PQC in Cloudflare products, fetched 2026-12-05).
- IPsec downgrade protection (`IKE_SA_INIT_FULL_TRANSCRIPT_AUTH`) is still beta/in progress; minimum PQ-default `cloudflared` version not published.
- PQ certificates on the public edge wait on CA/B Forum; Cloudflare and Let's Encrypt are pursuing Merkle Tree Certificates (see the `pki` skill).

## Sources

- https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (fetched 2026-12-04 via cloudflare-docs GitHub source, shared marketplace research)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/ (fetched 2026-12-04 via cloudflare-docs GitHub source, shared marketplace research)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-and-zero-trust/ (fetched 2026-12-05)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/ (fetched 2026-12-05)
- https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/configure-tunnels/cipher-suites/ (fetched 2026-12-05)
- https://blog.cloudflare.com/post-quantum-warp (2025-09-24; fetched 2026-12-05)
- https://blog.cloudflare.com/post-quantum-visibility/ (2026-09-29; fetched 2026-12-05)
- https://pq.cloudflareresearch.com/ (Cloudflare Research PQ test endpoint)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203, ML-KEM)

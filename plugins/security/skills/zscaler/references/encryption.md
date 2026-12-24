# Zscaler Encryption and Post-Quantum Status

> Baseline from vendor documentation 2026-12-05 (PQC blogs fetched 2026-12-05 in the prior pass; at-rest and FIPS pages located via search only). Documentation baseline, not a runtime audit: verify against your cloud (zscaler.net, zscalertwo.net, zscalergov.net, ...).

## Storage encryption

- SaaS. Zscaler logs (Nanolog) and policy are vendor-held; the vendor's at-rest algorithm, key hierarchy and any customer-managed key option were not confirmed on a fetched page. [UNVERIFIED]
- Customer-held secrets: SSL inspection intermediate CA private key (if you use a custom CA), API keys/OAuth clients, App Connector provisioning keys, IPsec PSKs/PPKs, SAML/SCIM signing material. Keep them in your own HSM/vault.
- NSS / Cloud NSS feeds deliver logs to your SIEM; at-rest protection is then yours.

## Transport encryption

- **ZIA SSL inspection** terminates TLS: client-to-ZIA and ZIA-to-origin are separate TLS sessions with independently negotiated key exchange. Custom Crypto Profiles govern allowed key-exchange mechanisms per leg.
- **Client Connector:** Z-Tunnel 2.0 (DTLS/TLS) or Z-Tunnel 1.0 (HTTP CONNECT) to ZIA; ZPA microtunnels (TLS on 443) from Client Connector and App Connector to the ZPA broker.
- **Office tunnels:** IPsec (IKEv1/IKEv2) or GRE. GRE is unencrypted.
- **Control plane:** admin portal, APIs (e.g. ZDX API), SAML/SCIM, NSS streaming over TLS. TLS versions per channel not stated on pages read.
- FIPS: Zscaler announced FIPS 140-2 validation for its security cloud (investor-relations release located via search, not fetched); module scope and current 140-3 status [UNVERIFIED].

## Post-quantum status

- ZIA inspection supports hybrid ML-KEM in TLS 1.3 (`X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`) on both legs, client-driven, no configuration change needed; office IPsec offers IKEv2 PPK (RFC 8784). No PQC statement for ZPA or Z-Tunnel 2.0.
- Full detail, verification commands and gaps: `pqc-security.md`.

## Actions

1. Test both inspection legs for hybrid ML-KEM; use Custom Crypto Profiles to require it where policy demands.
2. Replace GRE with IPsec on untrusted underlays; configure PPK where CPE supports it.
3. Issue the inspection intermediate from your own PKI with a short lifetime; keep its key in an HSM.
4. Keep internal apps behind ZPA on their own TLS 1.3 so confidentiality does not rest on the tunnel alone.
5. Request Zscaler's at-rest encryption, key-management and FIPS documentation (trust portal) for compliance evidence.

## Verification gaps

- At-rest algorithm and key management for Nanolog and configuration; BYOK availability; TLS versions per control-plane channel; FIPS 140-3 scope: not confirmed on a fetched vendor page as of 2026-12-05.

## Sources

- https://www.zscaler.com/blogs/product-insights/future-proofing-enterprise-traffic-how-govern-and-inspect-post-quantum (fetched 2026-12-05)
- https://www.zscaler.com/blogs/product-insights/leading-security-service-edge-now-quantum-ready (fetched 2026-12-05)
- https://help.zscaler.com/zia/understanding-zscaler-cloud-architecture (located via search 2026-12-05, not fetched)
- https://help.zscaler.com/zia/nss-feed-output-format-web-logs (located via search 2026-12-05, not fetched)
- https://ir.zscaler.com/news-releases/news-release-details/zscaler-security-cloud-receives-fips-140-2-validation-encryption (located via search 2026-12-05, not fetched)

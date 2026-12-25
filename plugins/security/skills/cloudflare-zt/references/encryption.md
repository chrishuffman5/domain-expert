# Cloudflare Zero Trust (Cloudflare One) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your account and client versions.

## Storage encryption

- SaaS: Cloudflare holds policies, device/identity state, Gateway/Access logs and DLP matches. "All Cloudflare logs are encrypted at rest"; algorithm and key hierarchy are not stated on the pages read.
- **DLP payload logging (all plans):** matched data is encrypted with a customer-provided public key; "Cloudflare does not have access to your private key and cannot decrypt your logs" and does not store the key or decrypted payload. Off until enabled per policy; default masking is Full Mask.
- **DLP forensic copies (Enterprise, up to four Logpush jobs):** "encrypted in transit only"; at rest they rely on the destination's encryption.
- Gateway inspection CA private key: Cloudflare-managed, or upload your own (see `pki`). No customer-managed KMS option for Zero Trust data is stated.

## Transport encryption

- Browser to Access apps: Cloudflare edge TLS (zone Minimum TLS / TLS 1.3 settings; see the `cloudflare-waf` skill's `references/encryption.md`).
- Cloudflare One Client (formerly WARP): MASQUE (default) over TLS 1.3 (PQ) or WireGuard (classical).
- Cloudflare Tunnel: "All tunnel connections use TLS 1.3 and post-quantum encryption by default."
- Cloudflare WAN: IPsec (IKEv2, optional ML-KEM additional key exchange); GRE is unencrypted.
- Access for Infrastructure SSH: `mlkem768x25519-sha256` on both legs by default.
- Gateway origin leg: TLS to the origin, PQ when the origin offers it.

## Post-quantum status

- Hybrid ML-KEM by default on the edge, Tunnel, MASQUE client, IPsec (with peer support) and infrastructure SSH; PQ signatures "not yet". WireGuard-mode devices and GRE are the classical gaps.
- Full inventory, versions and verification commands: `references/pqc-security.md`.

## Actions

1. Move every device profile to MASQUE and keep clients at or above desktop 2025.5.893.0.
2. Replace GRE on-ramps over untrusted networks with IPsec.
3. Upgrade origins and `cloudflared` hosts to a PQ-capable TLS stack.
4. Enable DLP payload logging only with an offline-generated key pair; keep the private key in your secrets manager.
5. Send forensic copies and Logpush only to destinations encrypted at rest.

## Verification gaps

- At-rest algorithm and key custody for Zero Trust configuration and logs; customer-managed key support: not stated in the pages read (2026-12-05).

## Sources

- https://developers.cloudflare.com/cloudflare-one/data-loss-prevention/dlp-policies/logging-options/ (fetched 2026-12-05)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-and-zero-trust/ (fetched 2026-12-05)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/ (fetched 2026-12-05)
- https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/configure-tunnels/cipher-suites/ (fetched 2026-12-05)
- https://developers.cloudflare.com/ssl/edge-certificates/additional-options/minimum-tls/ (fetched 2026-12-05)

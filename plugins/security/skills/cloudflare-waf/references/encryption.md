# Cloudflare WAF Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the zone's current settings.

## Storage encryption

- The WAF is SaaS at Cloudflare's edge; it stores rules, configuration, security events and logs. Cloudflare states "All Cloudflare logs are encrypted at rest" (DLP logging-options page); algorithm and key hierarchy are not stated on the pages read.
- **Payload logging (Enterprise only, Super Administrator role):** matched request payloads are "encrypted with a customer-provided public key". If you generate the key pair in the dashboard, Cloudflare saves only the public key; "Cloudflare cannot decrypt encrypted payloads". Lose the private key and old payloads are unreadable; set a new public key to continue. Off until a public key is configured.
- No customer-managed key option for WAF configuration or event storage is stated in the pages read.
- Edge certificate private keys: Geo Key Manager (Data Localization Suite) restricts where keys are held; see the `cloudflare-zt` skill and Cloudflare SSL/TLS docs for Keyless SSL.

## Transport encryption

- Client to edge: zone **Minimum TLS Version** (Free through Enterprise; per-hostname via Advanced Certificate Manager, API only). TLS 1.3 is a separate zone toggle; the minimum can be 1.3 only "if enabled". Neither default is stated on the pages read.
- Edge cipher suites default to the "Legacy" security level (includes older algorithms for compatibility). Restricting suites per hostname needs Advanced Certificate Manager; TLS 1.3 suites cannot be picked individually.
- Edge to origin: governed by the SSL/TLS encryption mode (use Full (strict)) and a separate Origin server > Cipher suites setting. Minimum TLS does not apply to origin, Pages hostnames or R2 custom domains.
- Logpush delivers logs encrypted in transit only; at rest they follow the destination's encryption.

## Post-quantum status

- Every proxied hostname offers hybrid `X25519MLKEM768` on TLS 1.3, and Cloudflare prefers PQ key agreement to origins that support it (automatic). WAF rules do not change the key exchange.
- The origin leg stays classical until the origin stack offers ML-KEM (OpenSSL 3.5+, Go 1.24+, rustls). Edge certificates remain RSA/ECDSA (see the `pki` skill). Details in SKILL.md's PQC section.

## Actions

1. Enable TLS 1.3 and set Minimum TLS Version to 1.2 (1.3 where clients allow) on every zone; check both in SSL/TLS > Edge Certificates.
2. Use Full (strict) and upgrade origins to a PQ-capable TLS stack.
3. Enterprise payload logging: generate the key pair offline, store the private key in your secrets manager, and restrict Super Administrator.
4. With Advanced Certificate Manager, move PCI-scoped hostnames off the Legacy cipher level.
5. Point Logpush only at destinations with encryption at rest enabled.

## Verification gaps

- Default Minimum TLS Version, default TLS 1.3 state, payload-logging algorithm, and the at-rest algorithm for logs/config: not stated in the pages read (2026-12-05).

## Sources

- https://developers.cloudflare.com/waf/managed-rules/payload-logging/ (fetched 2026-12-05)
- https://developers.cloudflare.com/cloudflare-one/data-loss-prevention/dlp-policies/logging-options/ (fetched 2026-12-05)
- https://developers.cloudflare.com/ssl/edge-certificates/additional-options/minimum-tls/ (fetched 2026-12-05)
- https://developers.cloudflare.com/ssl/edge-certificates/additional-options/cipher-suites/ (fetched 2026-12-05)
- https://developers.cloudflare.com/ssl/edge-certificates/geokey-manager/ (located via search 2026-12-05, not fetched)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (fetched 2026-12-04)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/ (fetched 2026-12-04)

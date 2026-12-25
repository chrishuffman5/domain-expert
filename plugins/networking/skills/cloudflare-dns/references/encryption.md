# Cloudflare DNS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: Cloudflare is SaaS and changes without customer action; re-check the linked pages.

## Storage encryption

- Cloudflare stores zone records, DNSSEC signing keys and API tokens. Authoritative zone data is public once published, so the confidential assets are API tokens, Secondary DNS TSIG secrets and DNSSEC private keys.
- DNSSEC keys are generated and held by Cloudflare (ECDSA P-256; Foundation DNS can use keys that are unique to the account). There is no customer-managed-key option for DNSSEC signing in this skill's scope; use pre-signed Secondary DNS if you must hold your own keys. With multi-signer DNSSEC, Cloudflare still signs with its own keys.
- Cloudflare's at-rest encryption statement for DNS zone data and any BYOK option was not checked in this pass (see Verification gaps).
- 1.1.1.1 resolver: Cloudflare states it does not sell data and deletes public resolver logs within 25 hours (see `architecture.md`).

## Transport encryption

- **Dashboard and `api.cloudflare.com`**: served by the Cloudflare edge; every hostname served over TLS 1.3 supports post-quantum hybrid key agreement (Cloudflare states this since October 2022; `X25519MLKEM768` is the current recommended group). PQ is used only when the client offers it.
- **Proxied records (visitor to edge)**: same edge PQ support. **Edge to origin**: "Automatic key exchange" is on for all existing and new zones and prefers `X25519MLKEM768` when the origin supports it; an optional "Post-quantum hybrid" compliance requirement returns HTTP 525 if the origin cannot do PQ (TLS 1.3 only). The older Origin Post-Quantum Encryption API is deprecated.
- **1.1.1.1**: DoH (`cloudflare-dns.com/dns-query`), DoT (`one.one.one.one:853`), ODoH. Cloudflare's encryption page does not list DoQ (read 2026-12-24). Whether these negotiate ML-KEM is not stated in the PQC product matrix [UNVERIFIED]; test with an OpenSSL 3.5+ client.
- **DNS-only records and plain UDP/TCP 53**: unencrypted by design (DNSSEC gives integrity only).
- **Secondary DNS**: AXFR/IXFR authenticated with TSIG (HMAC) but not encrypted.

## Post-quantum status

- Key agreement: hybrid ML-KEM at the edge for dashboard/API/proxied traffic, and to origins by default (Automatic key exchange). Signatures: ML-DSA only for Authenticated Origin Pulls and Custom Origin Trust Store (manual setup); visitor-facing PQ certificates still in development.
- DNSSEC: IANA assigned ML-DSA-44 algorithm number 18; since 2026-09-10 the 1.1.1.1 resolver validates ML-DSA-44-signed zones. Cloudflare authoritative DNS does not sign with it yet (named as the next step). Keys remain ECDSA P-256.
- 1.1.1.1 DoH/DoT key exchange: [UNVERIFIED].

## Actions

1. Run API/Terraform clients on PQ-capable TLS stacks (OpenSSL 3.5+, Go 1.24+ with go.mod `go` >= 1.24) so token-bearing management traffic uses the hybrid group.
2. Use scoped, short-lived API tokens; never Global API Keys in IaC.
3. Keep TSIG on Secondary DNS. AXFR itself is not encrypted, so keep confidential names out of transferred zones; Internal DNS answers only through Gateway.
4. Leave Automatic key exchange on; set the Post-quantum hybrid requirement only after confirming origins negotiate `X25519MLKEM768`.
5. Do not plan ML-DSA DNSSEC signing on Cloudflare authoritative until Cloudflare ships it; watch the Cloudflare DNSSEC docs.

## Verification gaps

- Not stated in pages read: 1.1.1.1 DoH/DoT PQ key exchange, DNS zone data at-rest encryption and BYOK, minimum TLS version for `api.cloudflare.com`.

## Sources

- https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (fetched 2026-12-05)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/ (fetched 2026-12-05)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/ (fetched 2026-12-05)
- https://blog.cloudflare.com/post-quantum-dnssec-1111 (2026-09-10; fetched 2026-12-05)
- https://developers.cloudflare.com/1.1.1.1/encryption/ (read 2026-12-24)
- https://developers.cloudflare.com/1.1.1.1/privacy/public-dns-resolver/ (read 2026-12-24)
- https://developers.cloudflare.com/dns/dnssec/multi-signer-dnssec/about/ (read 2026-12-24)

Fetched: 2026-12-24 (post-quantum pages 2026-12-05)

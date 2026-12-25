# Google Workspace Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your edition and tenant.

## Storage encryption

- Google encrypts customer data at rest on disks, SSDs and backup media; data is split into chunks with random names and replicated across data centers. Google-managed keys, always on, no admin setting. The security whitepaper page read names no algorithm or key hierarchy (it defers to the separate Workspace Encryption whitepaper).
- **Client-side encryption (CSE)** is the customer-key option: your keys, held in a third-party key service or one you build on the CSE API, behind an identity provider you control. Google servers cannot access the keys.
  - Editions: Frontline Plus, Enterprise Plus, Education Standard and Education Plus.
  - Encrypted: Drive/Docs file content (titles, metadata, labels are not); Gmail bodies, inline images and attachments (subject, recipients, timestamps are not); Calendar event descriptions; Meet audio/video/screen share and chat.
  - Gmail CSE builds on S/MIME and can use hardware keys (separate setup guides).

## Transport encryption

- All customer data in transit between the internet and Google data centers is encrypted.
- Gmail uses STARTTLS to any receiving server that supports it (opportunistic); admins can restrict sending to specific domains to TLS only. MTA-STS is supported for receiving-domain enforcement.
- Admin SDK, Gmail API and Drive API (googleapis.com) are HTTPS; client-leg TLS depends on the tool's runtime (GAM: Python/OpenSSL; GCDS: Java).

## Post-quantum status

- Google states googleapis.com endpoints negotiate hybrid ML-KEM (Google Cloud PQC roadmap), so API and admin-tool traffic is PQ when the client runtime supports it. No admin PQC setting.
- Gmail MX-to-MX STARTTLS PQ behaviour and CSE/S/MIME key algorithms: no Google statement found; treat CSE-wrapped content as classical (harvest-now-decrypt-later exposed).

## Actions

1. Require TLS for partner domains and publish an MTA-STS policy for your own domains.
2. Run GAM and scripts on PQ-capable runtimes (OpenSSL 3.5+, Go 1.24+ with `go.mod` `go` >= 1.24; your own Java tools on JDK 27+ or 25.0.5+ (JEP 527)). GCDS bundles a Java 8 runtime, so its connections stay classical until Google changes that.
3. Use CSE for regulated data on eligible editions, with a key service under your control.
4. Test inbound MX: `openssl s_client -starttls smtp -connect smtp.google.com:25 -groups X25519MLKEM768`.

## Verification gaps

- At-rest algorithm and key hierarchy: not stated on the whitepaper page read as of 2026-12-05.
- Gmail SMTP TLS versions and any hybrid ML-KEM on MX: not stated.
- CSE key-wrapping algorithms: not stated on the CSE admin page.

## Sources

- https://workspace.google.com/learn-more/security/security-whitepaper/page-4/ (fetched 2026-12-05)
- https://support.google.com/a/answer/14326936 (fetched 2026-12-05; redirects to knowledge.workspace.google.com)
- https://support.google.com/mail/answer/13317990 (located via search 2026-12-05, not fetched)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent)

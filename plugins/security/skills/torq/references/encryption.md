# Torq Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Torq is SaaS. Its Trust Center lists "Disk Encryption" and "Data Security" controls, but the public page does not state the algorithm, key management or BYOK options [UNVERIFIED: request the detail through the Trust Center].
- Integration secrets belong in Torq's secrets store (Custom Secrets) and are referenced from steps; never paste keys into step inputs or outputs.
- Self-hosted runners hold step data and cached secrets on hosts you run; encrypt those volumes.

## Transport encryption

- Public endpoints `torq.io`, `app.torq.io` and `api.torq.io` use certificates that chain to Google Trust Services and Let's Encrypt (Trust Center notice).
- TLS versions are not stated on the Trust Center page; a "How Torq protects data in transit" answer exists behind the Trust Center.
- Integrations: outbound HTTPS from Torq's cloud or from self-hosted runners to target APIs; runner TLS follows its container image's TLS library.

## Post-quantum status

- No Torq PQC statement found (torq.io / kb.torq.io / Trust Center, 2026-12-05). Platform TLS is vendor-controlled.
- Runners can negotiate hybrid ML-KEM only when their image's TLS library does (OpenSSL 3.5+ or Go 1.24+) and the target API offers it.

## Actions

1. Request Torq's data-at-rest and data-in-transit answers from the Trust Center and file them with your vendor review.
2. Keep all integration credentials in Torq secrets; prefer short-lived OAuth over static keys.
3. Keep self-hosted runners on current images and encrypt runner host storage.
4. Never disable certificate verification on HTTP steps.

## Verification gaps

- At-rest algorithm, key management, hosting provider and TLS versions not shown on the public Trust Center page as of 2026-12-05.

## Sources

- https://securitytrust.torq.io/ (fetched 2026-12-05)
- https://kb.torq.io/en/articles/9142412-custom-secrets-protect-sensitive-data (located via search 2026-12-05, not fetched)
- https://kb.torq.io/en/articles/9140087-cryptographic-utilities (located via search 2026-12-05, not fetched)

# Mimecast Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify in the Mimecast Administration Console and with Mimecast.

## Storage encryption

- Cloud Gateway services (email security, continuity, archive): each customer is assigned a unique encryption key used to encrypt its data at rest. Mimecast calls this "Strong Encryption" ("industry standard encryption measures"), aligned with FIPS 140-2 standards; no algorithm, HSM/KMS or customer-managed key option is named.
- Cloud Integrated services: hosted on AWS in the customer-selected jurisdiction; the trust center page states no Mimecast at-rest measure beyond Amazon's data-center controls.
- Archive: long-retention mail; archive-specific encryption and key wrapping are not described on the page read. AES-256 for the archive is [UNVERIFIED].
- Local: API application ID/key and access/secret keys used by scripts and SIEM connectors; keep them in a secrets manager.

## Transport encryption

- Admin and user portals (Cloud Gateway and Cloud Integrated): "the most current version" of TLS; specific versions not stated.
- Inside Mimecast data centers: customer data is encrypted in transit ("Strong Encryption").
- SMTP to and from Mimecast: opportunistic STARTTLS [UNVERIFIED as the default] unless you configure Secure Receipt (inbound) and Secure Delivery (outbound) policies to require TLS per domain. MTA TLS versions and groups are not stated on the trust center page.
- API: HTTPS; legacy API 1.0 requests are HMAC-SHA1 signed (see SKILL.md), API 2.0 uses OAuth2 client credentials [UNVERIFIED].

## Post-quantum status

- No PQC statement in the Mimecast trust center technical and organizational measures (2026-12-05).
- SMTP hop key exchange depends on Mimecast's MTA TLS stack; test it with `openssl s_client -starttls smtp -groups X25519MLKEM768`. DKIM and S/MIME stay classical (see `email-security`).

## Actions

1. Enforce TLS with Secure Receipt/Secure Delivery policies for sensitive partner domains; publish MTA-STS.
2. Test Mimecast MX and outbound smarthosts for TLS 1.3 and hybrid ML-KEM; record results as evidence.
3. Ask Mimecast for the at-rest algorithm, archive key wrapping, key custody and PQC roadmap; the public page names none.
4. Store API credentials in a secrets manager and rotate them.

## Verification gaps

- Algorithm, key hierarchy, BYOK, archive encryption, TLS versions (portal, API, SMTP): not stated in the trust center page (2026-12-05). Mimecast's support knowledge base was not cited (host pending vetting).

## Sources

- https://mimecast.com/company/mimecast-trust-center/technical-and-organizational-measures/email-and-web-security-services (fetched 2026-12-05)

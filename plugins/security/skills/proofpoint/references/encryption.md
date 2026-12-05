# Proofpoint Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your PPS/PoD cluster or Essentials tenant. Proofpoint publishes little crypto detail; most PPS/PoD specifics below are gaps.

## Storage encryption

- **Email DLP and Email Encryption data (SaaS):** "Encryption at rest is accomplished using AES 256"; DLP/Encryption data is retained in aggregated form, encrypted at rest, until securely deleted (Proofpoint trust page, last updated 2024-06-12). Cipher mode and key management not stated.
- **Proofpoint Encryption key service:** AES-256 symmetric encryption with 2048-bit RSA; "Keys are stored in encrypted form", and a copy is held by a third-party escrow service with the customer as sole beneficiary (Encryption Architecture brief). Key location, wrapping hierarchy and HSM/FIPS use are not stated.
- **Quarantine, archive and PPS on-premises appliance disks:** not stated in pages read; treat on-prem PPS disk encryption as your responsibility.
- No customer-managed key (BYOK/HYOK) option for PoD found in pages read [UNVERIFIED].

## Transport encryption

- **SMTP (Essentials, documented):** inbound attempts TLS first using a configured cipher list; outbound uses opportunistic TLS and falls back to plaintext if the recipient rejects TLS. Since April 2023 Essentials accepts only TLS 1.2+ with a subset of secure ciphers; peers below that cannot connect over TLS.
- **Forcing TLS (Essentials):** filter with secondary action "Enforce Completely Secure SMTP Delivery" (valid certificate whose domain matches, wildcard allowed) or "Enforce Only TLS on SMTP Delivery" (TLS required, no certificate validation).
- **PPS / PoD SMTP:** TLS versions, defaults and cipher lists are not stated in pages read [UNVERIFIED]; PPS uses TLS fallback / Require TLS rules (see SKILL.md). Check with `openssl s_client -starttls smtp`.
- **Secure Reader portal, admin UI, APIs (TAP SIEM API, TRAP):** "Data in transit is protected using HTTPS/TLS" (trust page); versions not stated.
- **Pull messages:** the encrypted payload travels as an attachment, so its confidentiality rests on the AES-256/RSA-2048 key service, not on SMTP TLS.

## Post-quantum status

- No PQC statement in the Encryption Architecture brief or the Email DLP/Encryption trust page (both fetched 2026-12-05).
- SMTP TLS and Proofpoint Encryption key wrapping (RSA-2048) are classical; S/MIME and PGP use classical certificates/keys.
- PQ for SMTP depends on Proofpoint's MTA TLS stack; test with `-groups X25519MLKEM768` (see SKILL.md PQC section).

## Actions

1. Enforce TLS for regulated partner domains (Require TLS / "Enforce Completely Secure SMTP Delivery") and publish MTA-STS; downgrade to plaintext is the larger current risk.
2. Test your MX and outbound relays for TLS 1.2+ only and for hybrid ML-KEM with OpenSSL 3.5+; record the result.
3. Ask Proofpoint for PoD/PPS TLS versions, at-rest key management, HSM/FIPS status and PQC roadmap; record it in the crypto inventory.
4. Classify Proofpoint Encryption (RSA-2048 wrapped) messages with 10+ year sensitivity as harvest-now-decrypt-later exposed.
5. On-prem PPS: encrypt appliance/VM disks and quarantine storage at the hypervisor or storage layer.

## Verification gaps

- PPS/PoD TLS versions, cipher defaults and certificate validation behaviour: not stated in pages read as of 2026-12-05.
- Encryption key service location, HSM use, FIPS 140 validation and BYOK: not stated.
- Cipher mode for AES-256 at rest: not stated.

## Sources

- https://www.proofpoint.com/sites/default/files/data-sheets/pfpt-us-ds-encryption-architecture.pdf (Proofpoint Encryption Architecture technical brief; fetched 2026-12-05)
- https://www.proofpoint.com/us/legal/trust/email-dlp-and-email-encryption (fetched 2026-12-05)
- https://help.proofpoint.com/Proofpoint_Essentials/Email_Security/Administrator_Topics/How_TLS_Delivery_Occurs (fetched 2026-12-05)
- https://www.proofpoint.com/us/products/information-protection/email-encryption (located via search 2026-12-05, not fetched)

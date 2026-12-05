# Cortex Xpanse Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant and current docs.

## Storage encryption

- SaaS only. Palo Alto Networks states Xpanse data at rest is encrypted with 256-bit AES, and that Xpanse data is stored in a combination of AWS and Google Cloud.
- Key hierarchy, key location, and customer-managed key (BYOK/HYOK) options are not stated on the Xpanse product security page. Do not assume the XSIAM BYOK feature applies to standalone Xpanse.
- Data you export (API pulls, CSV/report downloads, XSOAR incident context) leaves vendor encryption: protect it on your side.

## Transport encryption

- Vendor states SSL/TLS protects data in transit with 128-bit or higher AES. TLS versions are not stated.
- Customer-side channels: the Xpanse REST API (`https://api-xpanse.paloaltonetworks.com`, API key + key ID headers) and the XSOAR/XSIAM integrations, which use the TLS stack of the calling engine or script.
- Never disable certificate verification on the XSOAR Xpanse integration instance outside a lab.

## Post-quantum status

- No Xpanse-specific PQC feature or attack surface rule was found. The Palo Alto Networks "Quantum-Safe Security" launch (blog 2026-01-27, GA 2026-01-30) names PAN-OS NGFW and Prisma Access telemetry, CBOM, and Cipher Translation; it does not mention Xpanse, XSIAM or XSOAR.
- Xpanse's value for PQC is inventory: certificate and service data on internet-facing assets. See the PQC section in `../SKILL.md`.

## Actions

1. Use Xpanse certificate data (issuer, key algorithm/strength, expiry) to list internet-facing RSA/ECDSA dependencies.
2. Verify hybrid ML-KEM on your own edge with `openssl s_client -groups X25519MLKEM768` (OpenSSL 3.5+); Xpanse does not report negotiated groups.
3. Treat API keys as secrets: store them in XSOAR/XSIAM credential objects or a vault, never in playbook inputs.
4. Ask Palo Alto Networks for key-management and TLS-version details if your compliance regime requires them.

## Verification gaps

- TLS versions, KMS/HSM key hierarchy, BYOK, and FIPS 140 status for Xpanse: not stated on the product security page as of 2026-12-05.
- Whether the current attack surface rules list contains a PQC or weak-key-exchange rule: not checked (rules page located via search, not fetched). [UNVERIFIED]

## Sources

- https://cortex-docs.paloaltonetworks.com/cortex-xpanse/reference/cortex-xpanse-product-policies/cortex-xpanse-product-security (fetched 2026-12-05)
- https://www.paloaltonetworks.com/blog/2026/01/introducing-quantum-safe-security/ (fetched 2026-12-05)
- https://cortex-docs.paloaltonetworks.com/cortex-xpanse/attack-surface-rules (located via search 2026-12-05, not fetched)

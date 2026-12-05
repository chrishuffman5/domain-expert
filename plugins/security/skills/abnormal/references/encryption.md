# Abnormal Security Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the current tenant and contract.

Abnormal is SaaS: it reads mail through Microsoft Graph / Gmail APIs and stores derived data in its own cloud. You control the OAuth grant, SIEM/SOAR integrations, and API tokens, not its storage.

## Storage encryption

- Vendor statement: "industry-standard AES 256 encryption protocol and multi-factor encryption technologies on all data stores" (Product Privacy Guide, (c) 2025).
- Hosting: AWS VPC isolation; infrastructure in the United States or the EU depending on deployment. Choose the region at onboarding if residency matters.
- Data minimization: Abnormal "does not store, persist, or retain the contents of or attachments to emails" judged non-malicious; only content and attachments identified as malicious are transferred and kept. Metadata and behavioral profiles are stored (types listed in an NDA Privacy Data Sheet).
- Key management (KMS, key hierarchy) and customer-managed keys (BYOK/HYOK): not described.
- Your side: Abnormal API tokens, SIEM/SOAR connector secrets, and exported case data live in your systems; protect them there.

## Transport encryption

- Vendor statement: "all data in transit is encrypted using TLS 1.2 sessions with a 2048-bit RSA asymmetric key". TLS 1.3 is not mentioned.
- Mail access runs over Microsoft Graph / Gmail API TLS; those endpoints' TLS is Microsoft's and Google's (see the `defender-o365` skill for Microsoft 365).
- No SMTP/MX path exists, so Abnormal adds no mail-transport TLS of its own.
- Outbound connectors (SIEM, SOAR, ticketing) and the REST API use HTTPS; minimum versions not stated beyond the TLS 1.2 statement above.

## Post-quantum status

- No PQC statement in the Trust Center or Product Privacy Guide as of 2026-12-05. The only transport statement describes classical TLS 1.2 with RSA-2048, which cannot carry hybrid ML-KEM (TLS 1.3 only).
- The Microsoft Graph / Google API legs are decided by those providers, not by Abnormal.
- Abnormal's OAuth grant has mailbox read/write scope; token theft is the larger near-term risk than quantum decryption.

## Actions

1. Ask Abnormal (Security Hub, under NDA) for current TLS versions, PQ key-exchange plans, KMS/key hierarchy, and data retention; record answers in your crypto inventory.
2. Pick the US or EU deployment deliberately and confirm it in the contract.
3. Restrict and review the OAuth consent (conditional access, admin consent review) and rotate Abnormal API tokens used by SIEM/SOAR.
4. Test the API endpoint you use with `openssl s_client -connect <api-host>:443 -tls1_3` to see whether TLS 1.3 is offered despite the documented TLS 1.2 baseline.

## Verification gaps

- KMS, key rotation, and BYOK: not stated in the Product Privacy Guide or Trust Center as of 2026-12-05.
- TLS 1.3 support and the API hostname's cipher list: not stated as of 2026-12-05.
- The Product Privacy Guide carries no publication date beyond (c) 2025.
- Certifications (SOC 2, ISO 27001/27701/42001, FedRAMP Moderate listed) are attested in NDA reports not reviewed here.

## Sources

- https://files.abnormalsecurity.com/production/files/Abnormal-AI-Product-Privacy-Guide.pdf (Abnormal AI Product Privacy Guide; fetched 2026-12-05)
- https://abnormal.ai/trust-center (fetched 2026-12-05; certifications only, no encryption detail)

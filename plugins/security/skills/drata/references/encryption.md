# Drata Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: confirm details in Drata's Trust Center (trust.drata.com) and your contract.

Read this for: Drata's at-rest/in-transit statements, how integrations authenticate, and how to use Drata to track encryption and PQC controls.

## Storage encryption

- Drata is SaaS hosted on AWS and Google Cloud Platform. Drata states: "Data is encrypted at rest and in transit using known strong protocols and ciphers." No algorithm, KMS, or customer-managed key (BYOK) option is published on the security page.
- What Drata holds: integration metadata and evidence (cloud configuration, IdP users, device posture from the Drata Agent), uploaded evidence and policies, audit artifacts. Treat it as a sensitive inventory of your security posture.
- Integration credentials: the AWS integration uses a cross-account IAM role with "Require external ID" and the AWS managed `SecurityAudit` (read-only) policy, so no AWS access keys are stored. How Drata stores the role ARN, external ID, SCIM tokens or other API tokens is not stated.

## Transport encryption

- Browser and API access: HTTPS; TLS versions not stated on the security page.
- Outbound: Drata calls each integrated service's API (AWS, GCP, Azure, IdPs, HRIS, code hosts) over that service's TLS endpoint; the target's TLS stack decides protocol and key exchange.
- Drata Agent (endpoints) to Drata: encrypted transport not described in the pages fetched.

## Post-quantum status

- No PQC statement or built-in PQC framework/test found in Drata's public security page as of 2026-12-05.
- Inherited: outbound calls to cloud APIs that support hybrid ML-KEM (for example AWS endpoints, googleapis.com) are PQ only if Drata's client stack offers it; not documented.
- Use Drata to govern PQC: custom framework/controls, refreshed evidence, Encryption Policy section, vendor-risk questions (see the SKILL.md PQC section).

## Actions

1. Request Drata's SOC 2 report and encryption details from the Trust Center; record cipher, KMS and BYOK answers in vendor risk.
2. Connect integrations with least-privilege, keyless methods (AWS cross-account role with external ID and `SecurityAudit`); rotate any API tokens you paste into Drata.
3. Add an "encryption in transit / PQ key exchange" custom control with evidence that refreshes (load balancer TLS policies, endpoint scans).
4. Never treat "encryption at rest enabled" tests as PQC coverage.

## Verification gaps

- At-rest algorithm, key hierarchy, BYOK, TLS minimum version, storage of integration tokens: not stated on drata.com/security as of 2026-12-05.
- Drata Agent transport and local storage: not stated in pages fetched 2026-12-05.

## Sources

- https://drata.com/security (fetched 2026-12-05)
- https://help.drata.com/en/articles/5048935-aws-connection-details (fetched 2026-12-05)
- https://trust.drata.com/ (Drata Trust Center; located via search 2026-12-05, not fetched)
- https://help.drata.com/en/articles/7874603-encryption-policy-guidance (located via search 2026-12-05, not fetched)

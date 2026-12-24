# AWS Security Hub Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Findings:** Security Hub CSPM encrypts data at rest and data in transit between its component services. It is multi-tenant. The page does not say which key type is used or whether a customer managed KMS key can be used for findings.
- **Exports you control:**
  - Findings sent through EventBridge to S3, Security Lake, SIEMs or tickets are encrypted by whatever the destination does.
  - Use SSE-KMS on S3 and Security Lake buckets.
  - Treat ASFF exports as sensitive: they contain resource ARNs, account IDs and misconfiguration details.
- **Automation:** Lambda environment variables for automation rules and responders follow Lambda's own encryption settings.

## Transport encryption

- API calls use TLS. AWS requires TLS 1.2 and recommends TLS 1.3.
- FIPS 140-3 endpoints exist for CLI and API access.
- Cross-Region aggregation and delegated-administrator data flows are AWS-internal. No separate TLS setting is documented.

## Post-quantum status

- Security Hub has no PQC control or standard.
- ELB.17 accepts the `-PQ-2025-09` policies but also passes classical TLS 1.3 policies.
- AWS Config ships no managed PQC rules. AWS's blog uses four custom rules for ELB and API Gateway.
- CloudFront enables hybrid PQ for viewers on all existing security policies.
- Read `pqc-security.md` for CLI checks, the ASFF template and verification.

## Actions

1. Encrypt every finding export destination (S3, Security Lake, SIEM) with SSE-KMS or an equivalent, and restrict who can read it.
2. Call Security Hub APIs from SDKs and the CLI at their PQ TLS minimum versions. Use FIPS endpoints where policy requires them.
3. Build PQC posture as custom Config rules plus BatchImportFindings, because ELB.17 cannot require PQ.

## Verification gaps

- The at-rest key type and the availability of a customer managed KMS key for findings are not stated on the data-protection page (2026-12-05).
- The page names only Security Hub CSPM. The newer Security Hub data-protection page (`sh-data-protection.html`) was not read.
- Whether Security Hub endpoints accept hybrid ML-KEM is not stated.

## Sources

- https://docs.aws.amazon.com/securityhub/latest/userguide/data-protection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/securityhub/latest/userguide/sh-data-protection.html (located via search 2026-12-05, not fetched)
- https://aws.amazon.com/blogs/security/automating-post-quantum-cryptography-readiness-using-aws-config/ (fetched 2026-12-05)
- https://docs.aws.amazon.com/securityhub/latest/userguide/elb-controls.html (fetched 2026-12-04)

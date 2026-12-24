# AWS IAM Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **IAM:** data IAM stores is encrypted at rest by default. Account metadata and customer-identifying data are AES-256 encrypted or SHA-256 hashed. There is no customer-managed key option.
- **STS:** collects no customer content beyond service request logs.
- **IAM Roles Anywhere:** does not hold customer private keys. They stay on your hosts, so protect them with a TPM, an HSM or OS key stores.
- **Your side:** long-lived access keys in `~/.aws/credentials`, CI variables or code are the real at-rest exposure. Store them in Secrets Manager (see the `aws-secrets` skill) or remove them.

## Transport encryption

- Requests to IAM must use TLS. AWS requires TLS 1.2 and recommends TLS 1.3. Passwords and identifying data are encrypted in transit with TLS 1.2 or 1.3.
- All STS endpoints support HTTPS. VPC endpoints keep STS traffic private.
- FIPS 140-3 endpoints exist for CLI and API access.
- SigV4 request signing is HMAC-SHA256 (symmetric). It authenticates requests but does not encrypt them.
- Federation (SAML/OIDC) and IAM Identity Center TLS and signing are decided by the external IdP. See the `okta`, `entra-id` and `ping-identity` skills.

## Post-quantum status

- SigV4 and stored data need no PQC change because they are symmetric.
- The exposure is TLS key exchange to IAM/STS endpoints, because STS responses carry temporary credentials. Hybrid ML-KEM depends on your SDK/CLI version (see the AWS SDK PQ TLS guide).
- IAM Roles Anywhere accepts ML-DSA trust anchors and end-entity certificates in all Regions (2026-03-09).
- The IAM and Roles Anywhere data-protection pages do not mention PQC (2026-12-05).

## Actions

1. Upgrade AWS SDKs and the CLI to the PQ TLS minimum versions on hosts that call STS.
2. Replace long-lived access keys with role credentials (instance profiles, IRSA/Pod Identity, Roles Anywhere, Identity Center).
3. Create new Roles Anywhere trust anchors as ML-DSA, and keep private keys in hardware.
4. Use FIPS endpoints where policy requires them, and VPC endpoints for STS from private subnets.

## Verification gaps

- Whether IAM/STS endpoints, including FIPS endpoints, accept hybrid ML-KEM is not stated on the IAM data-protection page (2026-12-05). Confirm with CloudTrail `tlsDetails` or `openssl s_client -groups X25519MLKEM768`.
- How Roles Anywhere stores its own configuration at rest is not stated on its data-protection page.

## Sources

- https://docs.aws.amazon.com/IAM/latest/UserGuide/data-protection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/rolesanywhere/latest/userguide/data-protection.html (fetched 2026-12-05)
- https://aws.amazon.com/about-aws/whats-new/2026/03/iam-roles-anywhere-post-quantum-digital-certificates (fetched 2026-12-04)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04)

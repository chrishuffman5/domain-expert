# Checkmarx One Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant, region and CLI version. Legacy on-prem CxSAST is not covered by these pages.

## Storage encryption

- Checkmarx One is SaaS on AWS, in five regions (US, EU, India, Singapore, ANZ). Trust Center: "We encrypt all customer data at rest using industry standard encryption protocols, such as AES-256"; backups are daily, encrypted at rest, kept seven days.
- Source code: "stored only for the duration of the scan session", in encrypted form (AES-256 at rest). After the scan only limited metadata or a non-reversible hash is kept, unless you choose to save the original source. Automatic deletion after a retention period can be configured.
- KMS, key hierarchy and customer-managed keys (BYOK) are not published. The security architecture white paper is available under NDA.
- Your side: CI secrets (`CX_CLIENT_ID`/`CX_CLIENT_SECRET`, API keys) live in your CI secret store; results exported as SARIF/JSON/PDF inherit your artifact storage encryption.

## Transport encryption

- "Checkmarx One encrypts all communications with our service using HTTPS." The source-code policy page states TLS 1.3 in transit for uploaded code; the Trust Center states TLS 1.2 for traffic to and from Amazon S3 inside the service.
- Clients: `ast-cli` (Go; `go.mod` declares Go 1.26), IDE plugins and CI plugins all call the tenant base URI over HTTPS. SCM integrations (GitHub/GitLab/Azure DevOps/Bitbucket webhooks and clones) ride those providers' TLS.
- Minimum TLS version and cipher policy for tenant endpoints are not published.

## Post-quantum status

- No Checkmarx One statement on PQ key exchange for its endpoints, and no product documentation for a quantum-vulnerable query pack or CBOM export, as of 2026-12-05.
- `ast-cli` is built with Go 1.26 and its `go.mod` declares `go 1.26`, so Go's default X25519MLKEM768 is offered by the client; whether the tenant endpoint accepts it is not documented.
- Checkmarx's PQC role is inventory: custom CxQL queries for RSA/ECDSA/DH usage and SCA for crypto-library versions (see SKILL.md).

## Actions

1. Build custom CxQL queries (or extend the broken/risky crypto queries) to flag RSA, ECDSA, ECDH and DH key generation, signing and key exchange; stock queries do not flag RSA-2048 or P-256.
2. Use SCA results to track crypto-library versions (OpenSSL < 3.5, BouncyCastle, JDK) as the PQC upgrade path.
3. Set a short source-code retention policy and do not save original source unless needed.
4. Keep `ast-cli` current and store its credentials in the CI secret store, never in pipeline files.
5. Probe your tenant base URI with `openssl s_client -groups X25519MLKEM768 -brief` (OpenSSL 3.5+) to record what it negotiates.

## Verification gaps

- KMS, BYOK and key hierarchy: not stated on checkmarx.com/trust as of 2026-12-05.
- Tenant endpoint minimum TLS version and PQ key exchange: not stated as of 2026-12-05.
- Trust Center (TLS 1.2 to S3) and the source-code page (TLS 1.3) describe different hops; neither gives a policy for the public endpoints.
- CxSAST (on-prem) encryption was not researched in this pass.

## Sources

- https://checkmarx.com/trust/ (fetched 2026-12-05)
- https://docs.checkmarx.com/en/34965-477968-source-code-storage-and-retention-policy.html (fetched 2026-12-05)
- https://github.com/Checkmarx/ast-cli (go.mod read 2026-12-05)

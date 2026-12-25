# Google Cloud IAM Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the current Google Cloud documentation.

## Storage encryption

- IAM is a Google-operated SaaS control plane: policies, role definitions, service-account metadata, workload/workforce pool configs and Cloud Identity directory data are stored by Google. There is no customer-managed key (CMEK) option for IAM policy data itself [UNVERIFIED: absence only].
- Google encrypts all customer content at rest by default with no customer action. Storage-layer DEKs are AES-256 (a few pre-2015 Persistent Disks use AES-128); preferred mode is AES-256-GCM. Customer metadata gets a lower level of protection, which the page does not detail; IAM policy data may count as metadata.
- Key hierarchy: per-chunk DEK → KEK in Google's internal **Keystore** (not Cloud KMS) → Keystore master key in **Root Keystore** → root keystore master key held in RAM by a peer-to-peer distributor, with a backup on secure hardware in physical safes.
- Crypto library: Tink with BoringCrypto, a FIPS 140-2 validated module (certificate 4407).
- **Credentials you create are the real at-rest risk:** exported user-managed service-account private keys (JSON/P12) live wherever you store them. Google cannot protect them; block creation with org policy `constraints/iam.disableServiceAccountKeyCreation`.

## Transport encryption

- All IAM, STS, IAM Credentials and Cloud Identity APIs are served on `*.googleapis.com` over TLS from Google front ends; Google states these endpoints negotiate hybrid ML-KEM with capable clients (PQC roadmap blog).
- Token exchange (Workload Identity Federation): the external IdP's token travels to `sts.googleapis.com` over TLS; the IdP's own JWKS/OIDC discovery endpoint TLS is decided by that IdP.
- IAP / Chrome Enterprise Premium: client-to-IAP TLS terminates on Google's load balancer; GCP load balancers offer X25519MLKEM768 by default since Oct 2026 (repo-wide verified fact, see the `pki`/`overview` skills). The IAP-to-backend leg uses your backend's TLS.
- Encryption in transit is documented separately (docs.cloud.google.com/docs/security/encryption-in-transit; not fetched this pass).

## Post-quantum status

- googleapis.com endpoints (including `iam`, `sts`, `iamcredentials`) offer hybrid ML-KEM; the client runtime decides whether it is used (Go 1.24+ with go.mod `go` >= 1.24, OpenSSL 3.5+; Java on JDK 27+ or 25.0.5+ (JEP 527)).
- No ML-DSA signing announced for service-account keys or Google-issued ID/OIDC tokens [UNVERIFIED: absence only].
- Google co-designed FIPS 205 (SLH-DSA), has rolled PQC out to its internal transport security protocol, and ships experimental PQ algorithms in Tink (default-encryption page).

## Actions

1. Enforce `constraints/iam.disableServiceAccountKeyCreation`; migrate remaining exported keys to Workload Identity Federation or attached service accounts.
2. Run gcloud and client libraries on PQ-capable TLS runtimes.
3. Validate Google-issued tokens by `kid` against the published JWKS so a signing-algorithm change does not break workloads.
4. Review the TLS and signing keys of every external IdP in workload and workforce pools.

## Verification gaps

- Whether IAM policy data is classed as customer content or metadata, and any CMEK for it: not stated on the default-encryption page as of 2026-12-05.

## Sources

- https://docs.cloud.google.com/docs/security/encryption/default-encryption (fetched 2026-12-05)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04, wave-1 research)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (linked from the default-encryption page, not fetched)

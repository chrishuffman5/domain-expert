# Veracode Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your Veracode region and contract. Veracode is SaaS; you operate only CLIs, wrappers and agents.

## Storage encryption

- **Platform-side, always on.** Veracode encrypts each customer asset with a per-asset data key derived from a root encryption key. By default the root key is Veracode's own ("Veracode Managed Key").
- **Customer-managed encryption key (CMEK):** you supply the root key from **AWS KMS only**. Activated through your Customer Success Manager; recommended key regions are us-east-1 (US) or eu-central-1 (EU), or the closest region to your Veracode account region.
- **CMEK scope:** uploaded application binaries, platform-generated results and index files, and downloadable PDF reports. Encrypting all other account data requires a Veracode Support request.
- **Revocation:** disabling the KMS key or removing the IAM access is reversible; deleting the key is permanent once the KMS waiting period ends, and "Veracode cannot recover your root key or your assets".
- **Algorithm** of data keys and the default root key is not stated on the CMEK page [UNVERIFIED].
- **Retention:** Veracode documents data retention and archiving rules separately (`c_data_retention`); review them for binaries and results.
- **Your side:** API credentials (`~/.veracode/credentials`, CI secrets) are plaintext unless your CI secret store encrypts them.

## Transport encryption

- Uploads, API calls, Pipeline Scan and SCA agent traffic go over HTTPS to Veracode endpoints; supported TLS versions, cipher suites and the platform's TLS stack are not stated in the pages read [UNVERIFIED].
- The client-side TLS stack is the wrapper's runtime (Java for the API wrapper and Pipeline Scan JAR, OS stack for curl/CLI). Hybrid key exchange on Java clients waits on JEP 527 (Candidate, unscheduled).
- DAST scans reach your targets over the target's TLS; that leg is your configuration.

## Post-quantum status

- No Veracode PQC statement found (CMEK page and docs search, 2026-12-05). SAST reports CWE-326/327 weak crypto, which does not flag RSA-2048 or P-256 as quantum-vulnerable.
- CMEK root keys live in AWS KMS; AWS KMS endpoints accept hybrid ML-KEM TLS (see the `aws-secrets` skill), but the Veracode-to-KMS channel is not documented.

## Actions

1. Turn on CMEK if contractually required, and set KMS key deletion protection plus a long waiting period.
2. Request Veracode Support to extend encryption to all account data if binaries are not your only sensitive asset.
3. Keep API credentials in a CI secret store; rotate them on a schedule.
4. Use SCA SBOM output and a custom-rule SAST tool for the crypto inventory (see SKILL.md PQC section).

## Verification gaps

- Default data-key algorithm, platform TLS versions, and the PQC roadmap were not stated in the pages read on 2026-12-05.

## Sources

- https://docs.veracode.com/r/Customer_managed_encryption_key_CMEK (fetched 2026-12-05)
- https://docs.veracode.com/r/c_data_retention (located via search 2026-12-05, not fetched)

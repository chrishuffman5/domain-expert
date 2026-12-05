# Snyk Code Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your Snyk tenant and CLI version.

## Storage encryption

- **Source code:** Snyk accesses repository code for a one-time analysis and caches it "according to the Cloud provider's storage minimum policy" (about 24 to 48 hours on AWS EU/AU/Private Tenant, 24 hours on GCP US default). After that only issue locations (file, line, column), issue IDs and explanations are kept; "Your code is removed and is not stored in the Snyk network or logs."
- Scan results hold pointers, not source. Snyk states customer code is not used for engine training or fix examples.
- **Hosting:** AWS and GCP, US/EU/AU regions.
- **At-rest algorithm, key hierarchy and customer-managed keys (BYOK):** not stated in "How Snyk handles your data" as of 2026-12-05. Ask Snyk (trust portal / contract) before claiming AES-256 or CMK.
- **Local CLI/IDE state:** the CLI keeps its config, which may contain the API/OAuth token, in a JSON file under a user path. Snyk does not say the file is encrypted; it recommends ACLs on the path and full-disk encryption.
- **Snyk Broker:** runs in your network so SCM credentials stay behind your firewall.

## Transport encryption

- Snyk Code: "All communication is encrypted using high-grade industry-standard protocols." TLS versions are not named.
- Workspace cloning service to cache: TLS. Broker encrypts data in transit and limits what Snyk can reach.
- CLI/IDE to the Snyk API: HTTPS. The TLS library and minimum version are not stated on the pages read.

## Post-quantum status

- No Snyk statement on PQ TLS for its SaaS endpoints or on PQ-aware rules was found as of 2026-12-05.
- Snyk Code crypto rules target broken algorithms, short keys and weak randomness; they do not flag RSA-2048/P-256 as quantum-vulnerable and produce no CBOM. See the SKILL.md PQC section.

## Actions

1. Restrict and encrypt the CLI config path on developer and CI hosts; prefer short-lived CI tokens injected from a secret store over `snyk auth` on shared runners.
2. Use Snyk Broker for private SCMs so credentials never leave your network.
3. Choose the hosting region (US/EU/AU) deliberately; it decides where cached code and results live.
4. Request Snyk's at-rest encryption, CMK and TLS-version details through its trust portal before a compliance attestation.
5. Build a separate crypto call-site inventory (custom rules, Semgrep, CodeQL) for PQC migration; Snyk Code alone will not surface quantum-vulnerable crypto.

## Verification gaps

- At-rest algorithm, key management and BYOK: not stated on the pages read (2026-12-05).
- Minimum TLS version for Snyk APIs and IDE plugins: not stated.
- No PQ (ML-KEM) statement for Snyk endpoints.

## Sources

- https://docs.snyk.io/snyk-data-and-governance/how-snyk-handles-your-data (fetched 2026-12-05)
- https://docs.snyk.io/developer-tools/snyk-cli/security-concept-of-operations-for-snyk/securing-data-at-rest (fetched 2026-12-05)
- https://docs.snyk.io/snyk-platform-administration/snyk-broker (located via search 2026-12-05, not fetched)

# Snyk Encryption and Post-Quantum Status

> Baseline from Snyk documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. Snyk is SaaS: the questions are what it stores, where, and how it is protected; the CLI and Broker are the customer-run pieces. Product-depth companions: `snyk-code`, `snyk-oss`.

## Storage encryption

- **What Snyk stores** ("How Snyk handles your data"): Snyk Code caches source for a one-time analysis and then removes it; it retains issue locations, IDs, explanations, repo and file names, never the original source in results. Snyk Open Source keeps dependency names/versions, licenses and repo metadata (`--unmanaged` adds file hashes and names; Reachable Vulnerabilities keeps call graphs). Container keeps package versions and image metadata. IaC keeps parsed resource configurations (Terraform Cloud plan secrets removed). Snyk API & Web stores credentials, scan configs, sampled requests/responses and screenshots.
- **Residency**: US, EU and AU regions, multi- or single-tenant. Vulnerability-source caches: GCP for US default (24h), AWS for EU/AU/private tenant (24-48h).
- **At-rest algorithm, key hierarchy, BYOK**: not stated on the pages read. Snyk cites SOC 2, ISO 27001:2022 and ISO 27017:2015.
- **CLI local state**: the CLI keeps a JSON config file in a user-specific path that "might include secrets like tokens"; Snyk does not say the file is encrypted and recommends full-disk encryption plus ACLs on the path. In CI, pass `SNYK_TOKEN` from the secrets store instead of running `snyk auth` on shared runners.

## Transport encryption

- Snyk states communication is "encrypted using high-grade industry-standard protocols"; workspace cloning-to-cache traffic uses TLS; Broker encrypts data in transit. **TLS versions and cipher suites are not stated.**
- Snyk Broker keeps SCM/registry credentials on your side and relays only what scans need: use it for private SCMs and registries so credentials and images never transit to Snyk directly.
- CLI to API (`api.snyk.io` or the regional endpoint): HTTPS; TLS stack is the CLI's runtime. Custom-CA / TLS-inspection proxy options were not covered on the pages read.

## Post-quantum status

- No Snyk statement on PQ or hybrid key exchange for its platform, API or Broker, and no quantum-vulnerable finding type, PQC policy or CBOM output (re-checked 2026-12-05). Snyk Code flags weak crypto (CWE-327/326), not RSA-2048 or P-256.
- Snyk's role in PQC is inventory input: SBOM/dependency data shows crypto-library versions (see SKILL.md PQC section).

## Actions

1. Pick the region (US/EU/AU) and tenancy that match data-residency requirements before onboarding repos.
2. Use Snyk Broker for private SCMs/registries; keep Broker hosts patched and on TLS 1.2+.
3. Protect CLI configs: full-disk encryption and ACLs on developer machines; `SNYK_TOKEN` from the CI secrets store, rotated.
4. Ask Snyk for at-rest algorithm, BYOK availability, API TLS versions and PQC roadmap; record as vendor-risk evidence.

## Verification gaps

- At-rest algorithm, customer-managed keys, TLS versions and any FIPS posture: not stated in the Snyk docs read 2026-12-05.

## Sources

- https://docs.snyk.io/snyk-data-and-governance/how-snyk-handles-your-data (fetched 2026-12-05)
- https://docs.snyk.io/snyk-cli/security-concept-of-operations-for-snyk/securing-data-at-rest (fetched 2026-12-05)
- https://docs.snyk.io/platform-administration/snyk-broker/snyk-broker (located via search 2026-12-05, not fetched)

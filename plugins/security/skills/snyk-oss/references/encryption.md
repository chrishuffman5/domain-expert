# Snyk Open Source Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your Snyk tenant and CLI version. Shared Snyk platform details also appear in the `snyk-code` skill's `references/encryption.md`.

## Storage encryption

- Snyk reads manifests, lock files and related config, then "accesses and stores the names and version numbers of your dependencies". With `--unmanaged` (C/C++) it stores file signatures (hashes) and file names, not source.
- Go Modules and .NET improved scanning: repository contents are deleted after analysis. Reachability keeps only the call graph and function names.
- **Hosting:** AWS and GCP, US/EU/AU regions.
- **At-rest algorithm, key hierarchy, BYOK:** not stated in "How Snyk handles your data" as of 2026-12-05.
- **Local CLI state:** config JSON (may hold the token) under a user path, not encrypted by the CLI; Snyk recommends ACLs and full-disk encryption.
- **SBOM output** (`snyk sbom`, Enterprise plan, CLI 1.1071.0+) is written wherever you redirect it; protect it like any dependency inventory.

## Transport encryption

- Snyk states data in transit is encrypted; TLS versions are not named on the pages read.
- Snyk Broker proxies private SCM/registry access so credentials stay behind your firewall. Without Broker, container registry integrations make a short-term image copy at Snyk.

## Post-quantum status

- No Snyk PQ TLS or PQC policy statement found as of 2026-12-05. Its PQC value is version tracking of crypto providers (OpenSSL, Go, JDK, Node, .NET, BouncyCastle) and SBOM export.
- `snyk sbom --format cyclonedx1.6+json` (and `cyclonedx1.6+xml`) is supported; CycloneDX 1.6 is the first version with cryptographic-asset components, but Snyk does not populate them.

## Actions

1. Export SBOMs as `cyclonedx1.6+json` so downstream CBOM tooling can merge crypto assets into the same document.
2. Alert on crypto-provider versions that predate PQC support (see SKILL.md PQC list).
3. Use Snyk Broker for private SCMs and registries.
4. Restrict and encrypt the CLI config path on CI and developer hosts.
5. Request at-rest encryption and TLS details from Snyk before compliance attestations.

## Verification gaps

- At-rest algorithm, key management, BYOK and minimum TLS version: not stated on the pages read (2026-12-05).

## Sources

- https://docs.snyk.io/snyk-data-and-governance/how-snyk-handles-your-data (fetched 2026-12-05)
- https://docs.snyk.io/developer-tools/snyk-cli/security-concept-of-operations-for-snyk/securing-data-at-rest (fetched 2026-12-05)
- https://docs.snyk.io/developer-tools/snyk-cli/snyk-cli/commands/sbom (fetched 2026-12-05)
- https://docs.snyk.io/snyk-platform-administration/snyk-broker (located via search 2026-12-05, not fetched)

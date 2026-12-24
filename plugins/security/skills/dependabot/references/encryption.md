# Dependabot Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (GitHub.com vs GitHub Enterprise Server).

Read this for: how Dependabot secrets and registry credentials are protected, which channels Dependabot uses, and how Dependabot fits a PQC migration.

## Storage encryption

- Dependabot is a GitHub service; it holds no data store you configure. What it keeps on GitHub: `dependabot.yml`, alerts, PR branches, and **Dependabot secrets** (org or repo level).
- Dependabot secrets are "encrypted credentials", encrypted before they reach GitHub and kept encrypted until Dependabot uses them (private-registry docs). The scheme for Dependabot secrets is not named there; GitHub Actions secrets use libsodium sealed boxes (client-side, then decrypted by GitHub for injection at runtime).
- Dependabot secrets are separate from Actions secrets: workflows triggered by Dependabot PRs read Dependabot secrets, not Actions secrets.
- Prefer OIDC over stored credentials: Dependabot can fetch short-lived credentials for AWS CodeArtifact, Azure DevOps Artifacts, Cloudsmith, Google Artifact Registry and JFrog Artifactory (org-level registries included). GitHub Packages / Container registry need no stored secret (`GITHUB_TOKEN`).
- GitHub's at-rest encryption of repository data is a GitHub platform statement (changelog 2019-05, "Git data encryption at rest"); no customer-managed key option is documented for Dependabot data.

## Transport encryption

- Dependabot to package registries: HTTPS. If a registry `url` has no scheme, Dependabot assumes `https://`. Never configure an `http://` registry URL; credentials would travel in cleartext.
- Users and API clients to GitHub: HTTPS, inherited from github.com / your GHES appliance. TLS versions and groups for github.com are not stated in the pages fetched.
- Self-signed or private-CA registries: no guidance in the portion of the private-registry page read (truncated); test before relying on it.
- Log exposure: Actions redacts secrets in logs, but redaction "is not guaranteed" for transformed values.

## Post-quantum status

- No PQC feature or statement in Dependabot docs as of 2026-12-05. Dependabot's PQC role is delivering crypto-library upgrades (OpenSSL 3.5+, Go 1.24+ with `go` line >= 1.24, Node 22.20+/24.9+, JDK, BouncyCastle, pyca/cryptography) that turn on hybrid ML-KEM.
- PQ status of GitHub's own endpoints (github.com, registries Dependabot calls) is not stated in GitHub docs fetched; registry-side PQ depends on each registry's TLS stack.
- Quantum vulnerability is not a CVE: Dependabot alerts will not flag RSA/ECDH usage. Inventory with the `appsec` skill.

## Actions

1. Enable version updates (not only security updates) for crypto libraries and base images, grouped, and never `ignore` their majors indefinitely.
2. Replace stored registry passwords with OIDC or `GITHUB_TOKEN` wherever the registry type supports it; scope org secrets to selected repos.
3. Use `https://` registry URLs only; audit `dependabot.yml` for `http://`.
4. Treat captured tokens as harvest-now-decrypt-later risk: rotate remaining long-lived registry tokens on a schedule.

## Verification gaps

- Encryption scheme for Dependabot secrets: not stated in the private-registry docs as of 2026-12-05 (Actions secrets: libsodium sealed box).
- github.com TLS minimum, key-exchange groups and any PQ support: not stated in the docs fetched 2026-12-05.
- Custom-CA / self-signed registry support: not read (page truncated).

## Sources

- https://docs.github.com/en/code-security/how-tos/secure-your-supply-chain/manage-your-dependency-security/configuring-access-to-private-registries-for-dependabot (fetched 2026-12-05)
- https://docs.github.com/en/enterprise-cloud@latest/actions/concepts/security/secrets (fetched 2026-12-05)
- https://docs.github.com/en/rest/guides/encrypting-secrets-for-the-rest-api (located via search 2026-12-05, not fetched)
- https://github.blog/changelog/2019-05-23-git-data-encryption-at-rest/ (located via search 2026-12-05, not fetched)

---
name: dependabot
description: "Expert agent for GitHub Dependabot. Covers dependabot.yml configuration, security alerts, version updates, auto-merge, grouped updates, private registries, and GitHub Advanced Security integration. WHEN: \"Dependabot\", \"dependabot.yml\", \"GitHub security alerts\", \"Dependabot alerts\", \"Dependabot version updates\", \"Dependabot security updates\", \"auto-merge dependencies\", \"GitHub dependency review\"."
license: MIT
---

# Dependabot

This skill covers GitHub Dependabot, GitHub's native dependency management and security alerting system. Dependabot is built into GitHub and needs no installation; alerts, security updates and version updates do not require a paid security product.

## Current State (as of December 2026)

- GitHub Advanced Security is sold as two products, **GitHub Code Security** and **GitHub Secret Protection** (Team or Enterprise plans). Dependency review and Dependabot custom auto-triage rules on private repositories need Code Security.
- Version updates now apply a **default 3-day cooldown** (not to security updates).
- The `reviewers` option is gone; use a `CODEOWNERS` file.
- `multi-ecosystem-groups` combines several ecosystems in one PR.
- Newer ecosystems include `bun`, `uv`, `helm`, `docker-compose`, `dotnet-sdk`, `devcontainers`, `rust-toolchain`, `vcpkg`, `bazel`, `conda`, `deno`, `julia`, `nix`, `opentofu`, `pre-commit`, `sbt` and `apm` (GitHub Enterprise Server releases lag).
- Current action majors: `actions/checkout@v7`, `actions/dependency-review-action@v5`, `dependabot/fetch-metadata@v3`.

## How to Approach Tasks

1. **Identify the Dependabot feature:**
   - **Security alerts** -- Alerts for known vulnerabilities in your dependencies (enabled in settings, no config file)
   - **Security updates** -- Auto-PRs to fix security alerts (enabled in settings)
   - **Version updates** -- Scheduled PRs to update dependencies to latest versions (requires `dependabot.yml`)
2. **Identify the ecosystem** -- Configuration varies by package manager.
3. **Identify the concern** -- PR management, auto-merge rules, private registry access, grouping.

## Dependabot Features Overview

```
Dependabot
├── Security Alerts        ← Available on all plans; enable in settings
│   └── Alerts for CVEs in your dependency graph
│
├── Security Updates       ← Automatic PRs to fix security alerts
│   └── Enabled via settings; some dependabot.yml options also apply
│
└── Version Updates        ← Scheduled PRs to keep deps up-to-date
    └── Configured via .github/dependabot.yml
```

---

## dependabot.yml Configuration

Location: `.github/dependabot.yml` in your repository.

### Minimal Configuration

```yaml
version: 2
updates:
  - package-ecosystem: "npm"
    directory: "/"               # Root of npm packages
    schedule:
      interval: "weekly"         # daily | weekly | monthly
```

### Full Configuration Reference

```yaml
version: 2

updates:
  # npm / yarn / pnpm
  - package-ecosystem: "npm"
    directory: "/"
    schedule:
      interval: "weekly"
      day: "monday"              # monday-sunday (for weekly)
      time: "09:00"              # HH:MM, in the timezone below
      timezone: "America/New_York"
    
    # PR management
    open-pull-requests-limit: 10   # Max open version-update PRs (default: 5)
    target-branch: "develop"       # Version updates only; options here then do not apply to security updates
    
    # Labels and assignees
    labels:
      - "dependencies"
      - "security"
    assignees:
      - "platform-team"
    
    # Commit message format
    commit-message:
      prefix: "fix"
      prefix-development: "chore"
      include: "scope"           # Include package name in commit message
    
    # Delay new releases before proposing them (default 3 days)
    cooldown:
      default-days: 5
      semver-major-days: 30      # SemVer-aware ecosystems only

    # Versioning strategy
    versioning-strategy: auto    # auto | lockfile-only | widen | increase | increase-if-necessary
    
    # Grouping (group multiple updates into one PR)
    groups:
      production-dependencies:
        dependency-type: "production"
        update-types:
          - "minor"
          - "patch"
      dev-dependencies:
        dependency-type: "development"
    
    # Ignore specific packages or versions
    ignore:
      - dependency-name: "lodash"
        versions: ["4.x"]        # Ignore lodash 4.x updates
      - dependency-name: "express"
        update-types: ["version-update:semver-major"]  # Ignore major updates only
    
    # Allow only specific update types
    allow:
      - dependency-type: "direct"   # Only update direct dependencies
        update-types:
          - "version-update:semver-patch"
          - "version-update:semver-minor"
    
    # Private registry configuration
    registries: "*"   # Use all registries defined in top-level registries section

  # Python / pip
  - package-ecosystem: "pip"
    directory: "/"
    schedule:
      interval: "weekly"
    
  # Maven
  - package-ecosystem: "maven"
    directory: "/backend"
    schedule:
      interval: "weekly"
  
  # Gradle
  - package-ecosystem: "gradle"
    directory: "/"
    schedule:
      interval: "weekly"

  # .NET / NuGet
  - package-ecosystem: "nuget"
    directory: "/"
    schedule:
      interval: "monthly"
  
  # Go modules
  - package-ecosystem: "gomod"
    directory: "/"
    schedule:
      interval: "weekly"
  
  # Docker
  - package-ecosystem: "docker"
    directory: "/"
    schedule:
      interval: "weekly"
  
  # GitHub Actions
  - package-ecosystem: "github-actions"
    directory: "/"
    schedule:
      interval: "weekly"
  
  # Terraform
  - package-ecosystem: "terraform"
    directory: "/infrastructure"
    schedule:
      interval: "monthly"

# Private registry configurations
registries:
  npm-private:
    type: npm-registry
    url: https://registry.example.com
    token: ${{secrets.NPM_REGISTRY_TOKEN}}  # Dependabot secret
  
  maven-nexus:
    type: maven-repository
    url: https://nexus.example.com/repository/maven-releases/
    username: ${{secrets.NEXUS_USERNAME}}
    password: ${{secrets.NEXUS_PASSWORD}}
  
  docker-acr:
    type: docker-registry
    url: myregistry.azurecr.io
    username: ${{secrets.ACR_USERNAME}}
    password: ${{secrets.ACR_PASSWORD}}
```

### Supported Package Ecosystems

| `package-ecosystem` | Language/Tool |
|---|---|
| `bun` | Bun |
| `bundler` | Ruby |
| `cargo` | Rust |
| `composer` | PHP |
| `devcontainers` | Dev container Features |
| `docker`, `docker-compose` | Images |
| `dotnet-sdk` | .NET SDK |
| `elm` | Elm |
| `github-actions` | GitHub Actions workflows |
| `gitsubmodule` | Git submodules |
| `gomod` | Go |
| `gradle`, `maven` | JVM |
| `helm` | Helm charts |
| `mix` | Elixir |
| `npm` | npm, pnpm, Yarn |
| `nuget` | .NET |
| `pip` | pip, pip-compile, pipenv, Poetry |
| `uv` | uv |
| `pre-commit` | pre-commit hooks |
| `pub` | Dart/Flutter |
| `swift` | Swift |
| `terraform`, `opentofu` | IaC |

Also available on github.com: `apm`, `bazel`, `conda`, `deno`, `julia`, `nix`, `rust-toolchain`, `sbt`, `vcpkg`. Security updates are not supported for every ecosystem (for example `docker`, `helm`, `terraform`); check the supported-ecosystems table.

### Multi-ecosystem groups

```yaml
version: 2
multi-ecosystem-groups:
  infrastructure:
    schedule:
      interval: "weekly"
updates:
  - package-ecosystem: "docker"
    directory: "/"
    patterns: ["*"]
    multi-ecosystem-group: "infrastructure"
  - package-ecosystem: "terraform"
    directory: "/infra"
    patterns: ["*"]
    multi-ecosystem-group: "infrastructure"
```

---

## Security Alerts

Dependabot alerts need no `dependabot.yml`; enable them in repository or organization security settings.

### Enabling Security Alerts

Repository → Settings → Advanced Security → Dependabot alerts → Enable

For organization-wide enablement, apply a security configuration under the organization's Advanced Security settings.

### Understanding Alert Severity

GitHub uses CVSS to determine alert severity:
- **Critical:** CVSS 9.0-10.0
- **High:** CVSS 7.0-8.9
- **Medium:** CVSS 4.0-6.9
- **Low:** CVSS 0.1-3.9

Alerts are linked to the GitHub Advisory Database (GHSA records).

### Alert States

| State | Meaning |
|---|---|
| Open | Active vulnerability, not fixed |
| Fixed | Resolved by dependency update |
| Dismissed | Manually dismissed with reason |
| Auto-dismissed | Dismissed by a Dependabot auto-triage rule |

**Dismissal reasons:**
- Tolerable risk
- False positive
- No bandwidth to fix
- Vulnerable code is not actually used

### Dependency Review

GitHub Dependency Review (public repositories, or organization repositories with GitHub Code Security) shows security impact of dependency changes in PRs:

```yaml
# .github/workflows/dependency-review.yml
name: Dependency Review
on: [pull_request]

jobs:
  dependency-review:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: actions/dependency-review-action@v5
        with:
          fail-on-severity: high
          # deny-licenses is deprecated; prefer an allow list
          allow-licenses: MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC
          # Optionally allow specific CVEs
          allow-ghsas: GHSA-xxxx-xxxx-xxxx
```

This action:
- Blocks PRs that introduce new high/critical vulnerabilities
- Can block PRs introducing disallowed licenses
- Shows a diff of dependency changes in the PR

---

## Security Updates (Auto-Fix PRs)

Dependabot Security Updates automatically creates PRs to fix security alerts.

### Enabling Security Updates

Repository → Settings → Advanced Security → Dependabot security updates → Enable

`dependabot.yml` does not switch security updates on, but options such as `groups`, `ignore`, `allow`, `labels` and `commit-message` also shape security update PRs.

### Security Update PR Behavior

- Created automatically when a security alert is published for a dependency you use
- Targets the minimum version upgrade that resolves the vulnerability
- One PR per vulnerable dependency by default; grouped security updates can combine them
- PR title: "Bump lodash from 4.17.20 to 4.17.21"
- PR body includes: CVE details, CVSS score, vulnerability description, changelog

---

## Auto-Merge Configuration

Auto-merge is not a Dependabot feature directly — it's a GitHub feature that Dependabot PRs can use.

### Method 1: GitHub Actions Auto-Merge

```yaml
# .github/workflows/auto-merge-dependabot.yml
name: Auto-merge Dependabot PRs

on: pull_request

permissions:
  pull-requests: write
  contents: write

jobs:
  auto-merge:
    runs-on: ubuntu-latest
    if: github.event.pull_request.user.login == 'dependabot[bot]'
    steps:
      - name: Get Dependabot metadata
        id: metadata
        uses: dependabot/fetch-metadata@v3   # pin to a commit SHA
        with:
          github-token: ${{ secrets.GITHUB_TOKEN }}
      
      - name: Auto-merge patch and minor updates
        if: >-
          steps.metadata.outputs.update-type == 'version-update:semver-patch' ||
          steps.metadata.outputs.update-type == 'version-update:semver-minor'
        run: gh pr merge --auto --squash "$PR_URL"
        env:
          PR_URL: ${{ github.event.pull_request.html_url }}
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

### Method 2: Branch Protection + Auto-Merge

1. Enable "Allow auto-merge" in repository settings
2. Require status checks (tests must pass)
3. Enable auto-merge per PR (manually or with the workflow above); PRs do not merge themselves

The `@dependabot merge` and other merge/close comment commands are no longer listed; use GitHub auto-merge or `gh pr merge`.

### Dependabot Metadata Action

The `dependabot/fetch-metadata` action extracts useful information about the Dependabot PR:

```yaml
- id: metadata
  uses: dependabot/fetch-metadata@v3

# Available outputs:
# steps.metadata.outputs.dependency-names        # e.g., "lodash"
# steps.metadata.outputs.dependency-type         # e.g., "direct:production"
# steps.metadata.outputs.update-type             # e.g., "version-update:semver-patch"
# steps.metadata.outputs.previous-version        # e.g., "4.17.20"
# steps.metadata.outputs.new-version             # e.g., "4.17.21"
# steps.metadata.outputs.ghsa-id                 # GitHub Advisory ID (needs alert-lookup)
# steps.metadata.outputs.cvss                    # CVSS score
# steps.metadata.outputs.compatibility-score     # Compatibility score (needs compat-lookup)
```

---

## Grouped Updates

Grouping reduces PR noise by combining related updates:

```yaml
updates:
  - package-ecosystem: "npm"
    directory: "/"
    schedule:
      interval: "weekly"
    groups:
      # Group all AWS SDK updates into one PR
      aws-sdk:
        patterns:
          - "@aws-sdk/*"
      # Group all testing tools
      testing:
        patterns:
          - "jest*"
          - "@testing-library/*"
          - "vitest*"
        update-types:
          - "minor"
          - "patch"
      # All production minor/patch into one PR
      production-minor-patch:
        dependency-type: "production"
        update-types:
          - "minor"
          - "patch"
```

---

## GitHub Advanced Security Integration

Dependabot alerts are included in all plans. The paid products are:

- **GitHub Code Security:** code scanning (CodeQL or third party), Copilot Autofix, dependency review, Dependabot custom auto-triage rules, security campaigns, security overview
- **GitHub Secret Protection:** secret scanning and related controls

Code and secret scanning are free on public repositories. Alerts appear under the repository's security tab.

---

## Common Issues

**Dependabot PRs failing CI:**
- New version may have breaking changes — review changelog in PR
- Test the upgrade locally: `npm update package-name`
- Check for peer dependency conflicts

**Dependabot not creating PRs for a package manager:**
- Check `directory` is correct (relative to repo root, starts with `/`)
- Ensure manifest file exists at the specified directory
- Read job logs: repository dependency graph → Dependabot tab → Recent update jobs

**Too many Dependabot PRs:**
- Use `groups` to batch related updates
- Increase `schedule.interval` to monthly
- Use `ignore` to skip minor/patch updates you handle manually
- Set `open-pull-requests-limit` lower

**Private registry authentication failing:**
- Verify secret names match exactly what's in `dependabot.yml` (`${{secrets.SECRET_NAME}}`)
- Dependabot reads Dependabot secrets (repository or organization), not Actions or environment secrets
- For GitHub Packages and the Container registry: no `registries` entry or PAT is needed; grant the repository under the package's "Manage Actions access"

**`version-update:semver-major` creates breaking PRs:**
- Add `ignore` rule for major updates on critical packages
- Review major updates manually before merging
- Use `allow` to restrict Dependabot to only patch updates in production

---

## Official Vendor Sources
Cite and fetch only these domains for Dependabot (GitHub); anything else needs owner vetting.
- Vendor: GitHub (Dependabot is a GitHub service)
- Domains: `docs.github.com`, `github.blog`
- Key pages: https://docs.github.com/en/code-security/how-tos/secure-your-supply-chain/manage-your-dependency-security/configure-access-to-private-registries , https://docs.github.com/en/enterprise-cloud@latest/actions/concepts/security/secrets

## Post-Quantum Cryptography (PQC)

As of 2026-12, Dependabot has no PQC-specific feature; its role is keeping crypto providers current so PQC arrives through upgrades. GitHub's PQC tooling is on the CodeQL side ("Addressing post-quantum cryptography with CodeQL", GitHub blog, located via search 2026-12-04, not fetched).

- Always enable version updates (not only security updates) for crypto providers and toolchains: OpenSSL-bundling images, Go (`go.mod` `go` line >= 1.24 is required for the X25519MLKEM768 default), JDK base images, BouncyCastle, pyca/cryptography, Node 22.20+/24.9+.
- Always group crypto-library updates so they are reviewed together and never `ignore` majors on them indefinitely.
- Never rely on Dependabot alerts for PQC; quantum vulnerability is not a CVE. See the `appsec` skill for the inventory workflow.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

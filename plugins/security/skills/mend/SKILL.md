---
name: mend
description: "Expert agent for Mend (formerly WhiteSource) enterprise SCA platform. Covers dependency scanning, license compliance, vulnerability management, Renovate bot integration, SBOM export, and CI/CD integration. WHEN: \"Mend\", \"WhiteSource\", \"Mend SCA\", \"mend.io\", \"Renovate\", \"Renovate bot\", \"WhiteSource bolt\", \"Mend for Containers\"."
license: MIT
---

# Mend (WhiteSource)

This skill covers Mend (formerly WhiteSource), an enterprise-grade Software Composition Analysis platform. Mend provides vulnerability detection, license compliance management, and dependency update automation via the Renovate bot integration.

## Current State (as of December 2026)

- Vendor and platform: **Mend.io**, **Mend AppSec Platform** (formerly WhiteSource).
- **Mend CLI** is the current scanner (`mend dep` for SCA, `mend code` for SAST, `mend image` for container images). Mend documents migration from the **Unified Agent**, which it describes as legacy; no end-of-life date was found, so confirm with Mend before planning around it.
- **Renovate 45.x** (45.51.3 on npm); releases are very frequent, so pin a version and update it deliberately. It needs Node.js `^24.22.3 || ^26.13.1` when run outside the container image.

## How to Approach Tasks

1. **Clarify product naming:** Mend was formerly WhiteSource. Older configuration files, hostnames and pipeline tasks still carry the old name.
2. **Identify the product tier:**
   - **Mend SCA** -- Core SCA for vulnerability and license management
   - **Mend for Containers** -- Container image SCA
   - **Mend AppSec Platform** -- SAST, SCA and container scanning in one platform
   - **Renovate** -- Automated dependency update bot (open source, integrated with Mend)
3. **Identify the task:** Scan configuration, agent setup, policy definition, remediation, CI/CD integration, Renovate configuration.

## Mend Platform Overview

Mend provides enterprise SCA with:

- **Comprehensive vulnerability database:** Continuous monitoring, proactive alerts (alerts when new CVEs match your existing dependencies)
- **License compliance:** license identification with policy-based blocking
- **Reachability analysis:** determines whether vulnerable code is used (`mend dep -r`); older material calls this effective usage analysis
- **Remediation guidance:** Fix suggestions with upgrade paths and alternative libraries
- **SBOM export:** CycloneDX and SPDX formats
- **Consolidation:** Multi-language, multi-project management at enterprise scale

---

## Mend CLI (preferred)

```bash
# Linux amd64
curl -fsSLo mend https://downloads.mend.io/cli/linux_amd64/mend
chmod +x mend

# Authentication for CI
export MEND_URL=https://saas.mend.io     # your Mend environment URL
export MEND_EMAIL=ci@example.com
export MEND_USER_KEY="$MEND_USER_KEY_SECRET"

# SCA: upload results, set scope, fail on policy violations
./mend dep -u --scope "Org//App//Project" --fail-policy --non-interactive

# SAST and container images
./mend code --non-interactive
./mend image myapp:1.0
```

- `mend dep` exits with code **9** on policy violations
- `--export-results <file>` writes results; `--extended` adds a file system scan; `--dev` includes dev dependencies
- Run the package manager build/install step before `mend dep`

## Unified Agent (legacy)

Keep it only for existing pipelines; migrate to the Mend CLI (`--fail-policy` corresponds to `checkPolicies=true`).

### Configuration (whitesource.config or mend.config)

```properties
# whitesource.config
apiKey=<YOUR_API_KEY>
productName=My Product
projectName=My Service

# Scan configuration
includes=**/*.jar **/*.war **/*.ear **/*.zip
excludes=**/*test* **/*spec*

# File system scanning
fileSystemScan=true

# Resolve dependencies from package manager
resolveAllDependencies=true

# Report paths
generateReport=true
reportType=json,html

# Policy check
checkPolicies=true
forceCheckAllDependencies=false

# Language-specific settings
npm.resolveLockFile=true
maven.resolveDependencies=true
gradle.resolveDependencies=true
python.resolveHierarchyTree=true
```

### Running the Agent

```bash
# Basic scan
java -jar wss-unified-agent.jar -c whitesource.config

# Override config properties on command line
java -jar wss-unified-agent.jar \
  -c whitesource.config \
  -d /path/to/project \
  -apiKey $MEND_API_KEY \
  -productName "My Product" \
  -projectName "My Service"

# Fail on policy violations
java -jar wss-unified-agent.jar -c whitesource.config -failOnError
```

---

## Policy Management

Mend policies define what constitutes a policy violation (license issues or vulnerabilities that should block a build or alert).

### Policy Types

**License policies:**
```
License Category: Copyleft Licenses
  Licenses: GPL-2.0, GPL-3.0, AGPL-3.0, LGPL-2.1, LGPL-3.0
  Action: Reject
  
License Category: Permissive Licenses
  Licenses: MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC
  Action: Approve
  
License Category: Review Required
  Licenses: MPL-2.0, EUPL-1.1
  Action: Reassign to: legal-team
```

**Vulnerability policies:**
```
Severity: Critical (CVSS 9.0+)
  Action: Reject

Severity: High (CVSS 7.0+)
  Action: Reject
  
CVSS Score >= 7.0 AND Has Fix
  Action: Reject (require upgrade)
  
CVSS Score >= 7.0 AND No Fix
  Action: Notify (can't force fix if no fix exists)
```

### Policy Evaluation in CI/CD

When `checkPolicies=true`:
- Agent evaluates all found components against configured policies
- Exit code 2: policy violation found → break the build
- Exit code 1: error in scan → break the build
- Exit code 0: success, no policy violations

---

## Vulnerability Management

### Alert Lifecycle

```
New CVE published → Mend matches to your inventory
  ↓
Alert created → Notification sent (email/Slack/Jira)
  ↓
Developer reviews alert
  ↓
Action: Fix (upgrade) | Waive (accept risk with expiry) | False Positive
  ↓
Status updated in Mend dashboard
```

### Reachability Analysis

1. Analyzes your source code (language coverage varies; check Mend's documentation)
2. Determines if the vulnerable function/class in the dependency is actually called
3. Marks findings as reachable or not

**Note:** "Not reachable" doesn't mean zero risk (indirect usage patterns may not be detected), but significantly reduces remediation priority.

### Severity Scoring

Mend augments CVSS with:
- **Exploit maturity** -- PoC available / Functional exploit / Weaponized
- **EPSS (Exploit Prediction Scoring System)** -- Probability of exploitation in the wild
- **Mend CVSS adjustments** -- Temporal and environmental score factors

---

## Renovate Bot

Renovate is an open-source dependency update bot that Mend acquired and integrates with the Mend platform. It is also fully available standalone (open source, free).

### Key Renovate Advantages over Dependabot

- **Broader package manager support:** Renovate has more managers than Dependabot; verify the specific ecosystems you need in both
- **More flexible grouping:** Highly configurable update grouping
- **Self-hosted option:** Run in your own infrastructure
- **Config sharing:** `extends` base configs for organization-wide standards
- **Automerge granularity:** Fine-grained conditions for auto-merge
- **Changelog generation:** Aggregated changelogs for grouped PRs

### Renovate Configuration (renovate.json)

```json
{
  "$schema": "https://docs.renovatebot.com/renovate-schema.json",
  "extends": [
    "config:recommended",
    "security:openssf-scorecard"
  ],
  
  "schedule": ["after 9am and before 5pm on weekdays"],
  "timezone": "America/New_York",
  
  "prCreation": "not-pending",
  "prConcurrentLimit": 10,
  "prHourlyLimit": 2,
  
  "automerge": true,
  "automergeType": "pr",
  "automergeStrategy": "squash",
  
  "packageRules": [
    {
      "description": "Auto-merge minor and patch updates for dev dependencies",
      "matchDepTypes": ["devDependencies"],
      "matchUpdateTypes": ["minor", "patch"],
      "automerge": true
    },
    {
      "description": "Require review for major updates",
      "matchUpdateTypes": ["major"],
      "automerge": false,
      "reviewers": ["team:senior-developers"]
    },
    {
      "description": "Group AWS SDK updates",
      "matchPackageNames": ["@aws-sdk/**"],
      "groupName": "AWS SDK packages",
      "groupSlug": "aws-sdk"
    },
    {
      "description": "Disable updates for packages we manage manually",
      "matchPackageNames": ["react", "react-dom"],
      "enabled": false
    }
  ],
  
  "vulnerabilityAlerts": {
    "enabled": true,
    "labels": ["security", "priority"]
  },
  
  "commitMessagePrefix": "chore(deps): ",
  "commitMessageAction": "update",
  
  "labels": ["dependencies"],
  
  "ignoreDeps": [
    "node"
  ],
  
  "minimumReleaseAge": "3 days"
}
```

### Extends Configs

Renovate supports preset configs to share standards across repos:

```json5
{
  "extends": [
    "config:recommended",   // Renovate's recommended base config
    "group:allNonMajor",    // Group all non-major updates
    ":automergeMinor",      // Auto-merge minor updates
    ":separatePatchReleases", // Separate PRs for patch updates
    "schedule:earlyMondays" // Only run on Monday mornings
  ]
}
```

**Org-wide preset:** Create a `renovate-config` repository in your GitHub org and reference it:
```json
{
  "extends": ["github>my-org/renovate-config"]
}
```

### Running Renovate Self-Hosted

```bash
# Docker
docker run --rm -it \
  -e RENOVATE_TOKEN=$GITHUB_TOKEN \
  -e LOG_LEVEL=debug \
  renovate/renovate:<version> \
  my-org/my-repo

# Node.js (^24.22.3 || ^26.13.1)
npx renovate --token=$GITHUB_TOKEN my-org/my-repo

# Kubernetes CronJob
# See https://docs.renovatebot.com/self-hosting/
```

---

## CI/CD Integration

### Jenkins

```groovy
stage('Mend SCA Scan') {
  steps {
    withCredentials([string(credentialsId: 'mend-user-key', variable: 'MEND_USER_KEY')]) {
      sh '''
        curl -fsSLo mend https://downloads.mend.io/cli/linux_amd64/mend && chmod +x mend
        ./mend dep -u -s "*//${JOB_NAME}" --fail-policy --non-interactive
      '''
    }
  }
}
```

Set `MEND_URL` and `MEND_EMAIL` in the job environment.

### GitHub Actions

```yaml
- name: Mend SCA Scan
  run: |
    curl -fsSLo mend https://downloads.mend.io/cli/linux_amd64/mend
    chmod +x mend
    ./mend dep -u -s "*//${{ github.repository }}" --fail-policy --non-interactive
  env:
    MEND_URL: ${{ vars.MEND_URL }}
    MEND_EMAIL: ${{ vars.MEND_EMAIL }}
    MEND_USER_KEY: ${{ secrets.MEND_USER_KEY }}
```

### Azure DevOps

Run the Mend CLI in a script step with the same three variables. Pipelines still using a `WhiteSource` task should be checked against Mend's current Azure DevOps documentation.

---

## SBOM Export

Mend can export SBOMs in CycloneDX and SPDX formats. Take the current UI path or API endpoint and supported spec versions from docs.mend.io; do not hand-write API calls from memory.

---

## Common Issues

**Unified Agent fails to detect dependencies:**
- Verify `resolveAllDependencies=true` in config
- Check that language-specific resolvers are enabled (e.g., `npm.resolveLockFile=true`)
- Ensure the build has been run so lockfiles/dependency trees are present
- Check `fileSystemScan=false` is not set (which would skip dependency resolution)

**Policy violations not failing the build:**
- Ensure `checkPolicies=true` and `failOnError=true` are both set
- Verify policies are defined in the Mend organization matching the `apiKey`

**Renovate not creating PRs:**
- Check Renovate app is installed on the repository (for Mend-hosted) or bot has write access (self-hosted)
- Review Renovate logs: `npx renovate --token=$TOKEN --log-level=debug my-org/repo`
- Verify `renovate.json` is valid JSON (common issue: trailing commas)

**License false positives (package shows wrong license):**
- Mend detects licenses from multiple sources (npm metadata, file scanning, SPDX identifiers)
- Report false positive to Mend support for database correction
- Use an approval override in policy for known-good packages

---

## Official Vendor Sources
Cite and fetch only these domains for Mend; anything else needs owner vetting.
- Vendor: Mend.io (also maintains Renovate)
- Domains: `docs.mend.io`, `www.mend.io`, `docs.renovatebot.com`, `github.com/renovatebot`, `downloads.mend.io`
- Key pages: https://docs.mend.io/platform/latest/data-encryption-configuration-guide, https://www.mend.io/data-and-privacy-security/, https://docs.renovatebot.com/self-hosting/

## Post-Quantum Cryptography (PQC)

As of 2026-12, no Mend documentation for a PQC policy, quantum-vulnerable finding, or CBOM export was found (vendor search 2026-12-04); Mend's PQC value is dependency version tracking and Renovate-driven upgrades.

- Always add Mend policies (and Renovate rules) that prioritize upgrades of crypto providers to PQC-capable lines: OpenSSL 3.5+, JDK 24+, Go 1.24+, .NET 10, current BouncyCastle and pyca/cryptography.
- Always request the newest CycloneDX version the SBOM API accepts; CycloneDX 1.6 is the first with `cryptographic-asset` components (Mend 1.6 support is [UNVERIFIED]).
- Never treat an SBOM as a CBOM; pair with SAST call-site inventory (see the `appsec` skill).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

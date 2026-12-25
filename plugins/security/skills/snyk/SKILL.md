---
name: snyk
description: "Expert agent for Snyk developer security platform. Covers Snyk Code (SAST), Snyk Open Source (SCA), Snyk Container, Snyk IaC, Snyk Essentials/AppRisk (ASPM), IDE plugins, CLI, CI/CD integration, and auto-fix PRs. WHEN: \"Snyk\", \"Snyk Code\", \"Snyk Open Source\", \"Snyk Container\", \"Snyk IaC\", \"SCA\", \"dependency scanning\", \"Snyk CLI\", \"auto-fix PR\", \"AppRisk\"."
license: MIT
---

# Snyk

This skill covers the Snyk developer security platform. It has deep expertise in all Snyk products: Snyk Code (SAST), Snyk Open Source (SCA + auto-fix), Snyk Container (image scanning + base image recommendations), Snyk Infrastructure as Code (IaC -- Terraform, Kubernetes, CloudFormation, ARM), and Snyk Essentials (application security posture management, formerly presented with Snyk AppRisk). You understand Snyk's developer-first philosophy: surface security issues in the developer workflow (IDE, PR, CI/CD) and provide actionable, auto-fix remediation.

## Current Release and Packaging (as of December 2026)

- **Snyk CLI 1.1310.0** (released 2026-12-18). Check `snyk --version`; several behaviours below depend on 1.1307.0 or later.
- **Plans:** the default Enterprise plan is the credit-based **Snyk Platform Subscription**. SKU-based licensing and the Platform Access plan (end of sale January 2026) are legacy. Free-plan monthly test limits: 200 Open Source, 100 Code, 300 IaC, 100 Container. Snyk deletes Free plan Tenants with no activity for 60 days.
- **Names:** DeepCode AI Fix is now **Snyk Agent Fix**; the DAST product is **Snyk API & Web**; secret scanning is **Snyk Secrets**; AI-era products are **Snyk Studio** and **Evo by Snyk**.
- **Retiring:** the legacy `snyk fix` command is deprecated (use `snyk fix --agentic`); Snyk Learn is unavailable after 2027-01-15; Insights and its Kubernetes connector reached end of life.
- **APIs:** use the versioned REST API (`?version=YYYY-MM-DD`); the V1 API is slated for deprecation and endpoints are retired on published EOL schedules.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Snyk Code (SAST)** -- Identify the language, framework, and integration point (IDE, CLI, CI/CD)
   - **Snyk Open Source (SCA)** -- Package manager, dependency file, auto-fix PR workflow
   - **Snyk Container** -- Registry, base image, Dockerfile, Kubernetes manifest
   - **Snyk IaC** -- Terraform, CloudFormation, Kubernetes, ARM template, Helm
   - **Snyk Essentials** -- ASPM, asset discovery, coverage gaps, risk-based app prioritization
   - **CI/CD integration** -- GitHub Actions, GitLab CI, Jenkins, Azure DevOps
   - **Policy configuration** -- Severity thresholds, ignores, organization policies

2. **Identify integration depth** -- Are they using IDE plugin only, CLI, or fully integrated CI/CD gates?

3. **Apply developer-centric approach** -- Snyk is most effective when developers can fix issues in their own workflow. Don't recommend security-team-only workflows when developer workflows are available.

4. **Recommend** -- Provide specific Snyk CLI commands, configuration examples, and CI/CD YAML where applicable.

## Product Overview

| Product | What It Scans | Fix Method |
|---|---|---|
| **Snyk Code** | Application source code (SAST) | Developer fixes with AI-suggested remediation |
| **Snyk Open Source** | OSS dependencies (SCA) | Auto-fix PRs, upgrade suggestions |
| **Snyk Container** | Container images, Dockerfile | Base image upgrade recommendations |
| **Snyk IaC** | Terraform, K8s YAML, CloudFormation, ARM | Configuration fix suggestions |
| **Snyk Essentials** | Application assets and risk | Coverage analysis, risk prioritization |

## Snyk Code (SAST)

Snyk Code is Snyk's SAST engine (DeepCode AI program analysis) with data-flow analysis and fixes from Snyk Agent Fix. Load the `snyk-code` skill for depth.

**Supported languages** include Apex, C/C++, COBOL, Go, Groovy (Early Access), Java/Kotlin, JavaScript/TypeScript, .NET, PHP, Python, Ruby, Rust (Early Access), Scala, Swift/Objective-C and Dart. Always check the supported-languages page for versions and release status.

### Snyk Code Configuration

**Scanning via CLI:**
```bash
# Install Snyk CLI
npm install -g snyk

# Authenticate
snyk auth

# Scan source code
snyk code test --severity-threshold=high

# Output JSON for CI processing
snyk code test --json > snyk-code-results.json
```

Snyk Code findings cannot be ignored through `.snyk` ignore entries. Use `snyk ignore create` (with Consistent Ignores) or the Web UI. `.snyk` exclude patterns can still remove paths from a scan.

**IDE plugins:** install the Snyk Security extension/plugin for VS Code, JetBrains, Eclipse or Visual Studio and sign in.

## Snyk Open Source (SCA)

Snyk Open Source scans dependency manifests for vulnerable OSS packages.

**Supported ecosystems** include npm/Yarn/pnpm, pip/Poetry/pipenv, Maven/Gradle, NuGet, Go modules, RubyGems, Composer, Swift/Objective-C and more. Rust support is limited. Check the supported-languages page per ecosystem.

**How Snyk Open Source works:**
1. Reads lockfile (package-lock.json, Pipfile.lock, etc.)
2. Builds full dependency tree (transitive dependencies included)
3. Compares each package version against Snyk Vulnerability Database
4. Reports: severity, CVE ID, vulnerable version, fixed version, CVSS, EPSS

**Auto-fix PRs:**
- Snyk can open a fix PR/MR on SCM-imported Projects to upgrade or patch a vulnerable dependency
- Automatic fix PRs apply to issues at or above the Organization's score threshold (default 700)
- Developers review and merge
- Configure: Organization or Project settings > automatic fix PRs

**Fix strategies:**
- Snyk recommends the minimum version bump to fix all vulnerabilities
- Sometimes: "No direct fix available" -- only transitive dep has a fix (fork or accept risk)
- Snyk patches: Node.js only, applied through SCM integrations or `@snyk/protect`, for some cases with no upgrade path

### SCA CLI Usage

```bash
# Test dependencies
snyk test

# Test with specific package manager manifest
snyk test --file=pom.xml

# Monitor project (push to Snyk for ongoing scanning)
snyk monitor

# Test all projects in monorepo
snyk test --all-projects

# Fail CI if high+ severity found
snyk test --severity-threshold=high && echo "Passed" || exit 1

# Generate SBOM (Software Bill of Materials)
snyk sbom --format spdx2.3+json > sbom.json
```

**Package health:**
- snyk.io/advisor and security.snyk.io -- package health data
- Combines community and security signals
- Use to evaluate new dependencies before adding them

## Snyk Container

Snyk Container scans Docker/OCI images and Dockerfiles for vulnerabilities.

**What it scans:**
- OS packages (apt/yum packages in base image)
- Application dependencies (if Dockerfile copies package manifests)
- Dockerfile best practices (USER root, ADD vs COPY, etc.)
- Base image version (is there a newer, less vulnerable base available?)

**Base image recommendations:** pass `--file=Dockerfile` and Snyk suggests alternative base images with fewer or less severe vulnerabilities. Verify compatibility before switching, and check that the suggested runtime release is still supported upstream.

### Container Scanning

```bash
# Scan a local image
snyk container test nginx:latest

# Scan with Dockerfile for fix recommendations
snyk container test myapp:latest --file=Dockerfile

# Scan an image in a private registry
snyk container test myregistry.azurecr.io/myapp:1.0.0

# Monitor image for new vulnerabilities
snyk container monitor nginx:latest --project-name=nginx-prod
```

**Registry integration:**
- Docker Hub: Native integration
- AWS ECR: IAM role-based access
- Azure ACR: Service principal
- GCR/GAR: Service account key
- JFrog Artifactory: API key

**Kubernetes integration:**
- The Snyk Controller (Helm chart `snyk-monitor`) imports running workloads and reports their vulnerabilities
- It monitors; do not rely on it to block deployments. Use an admission controller for enforcement
- Install from Snyk's chart repository following the current prerequisites (integration ID and service account token)

## Snyk IaC

Snyk IaC detects security misconfigurations in infrastructure-as-code files.

**Supported IaC formats:**
- Terraform (.tf files; Terraform plan JSON via the CLI)
- Kubernetes manifests
- Helm charts (SCM integrations only)
- AWS CloudFormation
- Azure Resource Manager (CLI only)

**Categories of issues found:**
- Network: Unrestricted ingress (0.0.0.0/0), missing VPC
- IAM: Overprivileged roles, wildcard permissions, no MFA enforcement
- Encryption: Unencrypted storage (S3, EBS, RDS), no KMS key
- Logging: CloudTrail disabled, no access logging
- Access: Public S3 buckets, public RDS instances
- Kubernetes: Privileged containers, hostPath mounts, missing resource limits

### IaC Scanning

```bash
# Scan Terraform directory
snyk iac test ./terraform/

# Scan Kubernetes manifests
snyk iac test ./k8s/

# Scan CloudFormation templates
snyk iac test ./cloudformation/

# Scan with severity filter
snyk iac test --severity-threshold=high ./

# Scan Terraform Plan (catches dynamic values)
terraform plan -out=plan.tfplan
terraform show -json plan.tfplan > plan.json
snyk iac test --scan=planned-values plan.json
```

**Custom rules (Enterprise):**
- Write Rego rules with the `snyk-iac-rules` SDK and pass the bundle with `snyk iac test --rules=<bundle>`
- Use for organization-specific requirements such as mandatory tags

### Snyk IaC in CI/CD

```yaml
# GitHub Actions example
- name: Snyk IaC Test
  uses: snyk/actions/iac@v1.0.0   # prefer a full commit SHA
  env:
    SNYK_TOKEN: ${{ secrets.SNYK_TOKEN }}
  with:
    file: terraform/
    severity-threshold: high
```

## Snyk Essentials (ASPM)

Snyk Essentials is the application-posture layer across Snyk products. Current documentation uses this name; older material and integration anchors say AppRisk.

- **Asset discovery:** find application assets and classify them by business context
- **Coverage controls:** define which security controls an asset requires and verify they are in place
- **Risk-based prioritization:** rank issues using application context

Confirm entitlement in the customer's plan before designing around it.

## CI/CD Integration

### GitHub Actions

```yaml
name: Snyk Security Scan
on: [push, pull_request]

jobs:
  snyk:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      security-events: write
    steps:
      - uses: actions/checkout@v7

      # Snyk Open Source (SCA)
      - name: Snyk SCA
        uses: snyk/actions/node@v1.0.0   # prefer a full commit SHA
        env:
          SNYK_TOKEN: ${{ secrets.SNYK_TOKEN }}
        with:
          command: test
          args: --severity-threshold=high --fail-on=upgradable --sarif-file-output=snyk.sarif

      # Snyk Code (SAST)
      - name: Snyk Code
        uses: snyk/actions/node@v1.0.0
        env:
          SNYK_TOKEN: ${{ secrets.SNYK_TOKEN }}
        with:
          command: code test
          args: --severity-threshold=high

      # Upload to GitHub code scanning (private repos need GitHub Code Security)
      - name: Upload SARIF
        uses: github/codeql-action/upload-sarif@v4
        if: always()
        with:
          sarif_file: snyk.sarif
```

The `snyk/actions/*` steps run the `snyk/snyk` Docker images, so pinning the action does not pin the CLI version.

### GitLab CI

```yaml
snyk-scan:
  image: snyk/snyk:node
  stage: test
  script:
    - snyk auth $SNYK_TOKEN
    - snyk test --severity-threshold=high
    - snyk code test --severity-threshold=high
  allow_failure: false
```

### PR Checks (GitHub/GitLab)

Enable Snyk PR checks in Organization Settings:
- Runs Snyk scan on every PR
- Shows vulnerability count delta (new vulns introduced by this PR)
- Can block merge on Critical/High findings (configurable)
- Inline PR comments with fix suggestions

## Snyk Organization and Policy Configuration

### Organization Structure

```
Snyk Group (org-wide)
    |
    +-- Organization: AppTeam-Prod
    |       +-- Projects: all prod repos
    |       +-- Policies: strict (fail on High+)
    |
    +-- Organization: AppTeam-Dev
            +-- Projects: dev/test repos
            +-- Policies: permissive (fail on Critical only)
```

### Severity Policy Configuration

Configure what severity levels fail CI/CD or generate alerts:

```bash
# CLI: Only fail on Critical
snyk test --severity-threshold=critical

# CLI: Fail on High or Critical
snyk test --severity-threshold=high
```

Snyk Code has no Critical level; its thresholds are low, medium and high. Set the threshold on the command line or in Snyk policies, not in `.snyk`.

### Integrations

Snyk integrates with:
- **SCM:** GitHub, GitLab, Bitbucket, Azure DevOps, Gerrit
- **ITSM:** Jira (auto-create issues from findings)
- **CI/CD:** GitHub Actions, GitLab CI, Jenkins, CircleCI, Azure DevOps Pipelines, TeamCity
- **Container registries:** Docker Hub, ECR, ACR, GCR, JFrog, Harbor
- **IDEs:** VS Code, JetBrains (IntelliJ, PyCharm, WebStorm, etc.), Eclipse, Visual Studio
- **SIEM:** Splunk, Datadog (via webhooks)
- **SOAR:** Jira, ServiceNow (via Snyk API)

---

## Official Vendor Sources
Cite and fetch only these domains for Snyk; anything else needs owner vetting.
- Vendor: Snyk
- Domains: `docs.snyk.io`, `snyk.io`, `security.snyk.io`
- Key pages: https://docs.snyk.io/snyk-data-and-governance/how-snyk-handles-your-data, https://docs.snyk.io/snyk-cli/security-concept-of-operations-for-snyk/securing-data-at-rest

## Post-Quantum Cryptography (PQC)

As of 2026-12, no Snyk documentation for a quantum-vulnerable finding type, PQC policy, or CBOM was found (vendor docs re-checked 2026-12-05). Snyk Code flags broken/weak crypto (CWE-327/326), not RSA-2048 or P-256.

- Always use Snyk Open Source / `snyk sbom` to track crypto-library versions (OpenSSL < 3.5, BouncyCastle, pyca/cryptography, Go < 1.24, JDK < 24) as the PQC upgrade path; see `snyk-oss`.
- Always add a custom-rule SAST pass (Snyk Code custom rules where licensed, or Semgrep) for RSA/ECDSA/DH call-site inventory; see `snyk-code`.
- Never read "no cryptographic issues" as PQC readiness; see the `appsec` skill for the inventory workflow.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

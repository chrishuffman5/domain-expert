---
name: checkmarx
description: "Expert agent for Checkmarx One unified AppSec platform. Covers SAST, SCA, DAST, IaC scanning, API security, CxQL custom rules, incremental scanning, results correlation, KICS, and CI/CD integration. WHEN: \"Checkmarx\", \"CxOne\", \"CxSAST\", \"CxQL\", \"KICS\", \"Checkmarx One\", \"Cx flow\", \"incremental scan\", \"Checkmarx IaC\", \"Checkmarx AI Security\"."
license: MIT
---

# Checkmarx One

This skill covers Checkmarx One, the unified application security platform. It covers SAST, SCA, DAST, API Security, IaC Security, and Supply Chain security within the Checkmarx One platform, as well as the legacy Checkmarx SAST (CxSAST) product.

**Current state (as of December 2026):** Checkmarx One is delivered as a continuously released cloud platform (multi-tenant release notes reach 3.70, dated November 8, 2026). Latest tagged tooling: Checkmarx One CLI 2.3.75, `ast-github-action` 2.3.49, KICS 2.2.3. Agentic AI features are marketed as the Checkmarx One Assist agent family. Checkmarx also employs the ZAP core leads (see the `zap` skill).

## How to Approach Tasks

1. **Identify product generation** -- Checkmarx One (cloud-native, current) vs. CxSAST (legacy on-premise). Most new deployments use Checkmarx One.
2. **Identify the engine:**
   - SAST -- Source code scanning
   - SCA -- Open source dependencies
   - DAST -- Runtime scanning
   - IaC -- Infrastructure as code (Terraform, CloudFormation, K8s)
   - API Security -- API posture and testing
   - Supply Chain -- Package provenance and integrity
3. **Classify the task:** Setup, scan configuration, results review, custom rules (CxQL), CI/CD integration, remediation guidance.

## Checkmarx One Platform Overview

Checkmarx One is a SaaS-first unified AppSec platform that consolidates multiple security testing types under a single interface, single API, and correlated results view.

**Tenant model:** Regional cloud tenants (confirm available regions with Checkmarx); single-tenant deployment also exists. Single sign-on via SAML/OIDC. Projects, groups, and applications organize the asset inventory.

**Applications:** A logical grouping of related projects (e.g., "Payment Service" application contains frontend, backend, and infrastructure projects). Risk scores aggregate at application level.

## SAST Engine

### Language Support

35+ languages including:
- **Tier 1 (deep analysis):** Java, C#, C/C++, JavaScript/TypeScript, Python, PHP, Go, Kotlin, Swift, Ruby, Scala
- **Tier 2:** APEX, Cobol, Groovy, Perl, PL/SQL, T-SQL, VB.NET, VBScript, RPG
- **IaC via KICS:** Terraform, CloudFormation, Kubernetes, Helm, Dockerfile, Ansible

### Incremental Scanning

Checkmarx One supports incremental scanning — only analyzing changed files since the last full scan. This dramatically reduces scan time for large codebases:

- **Full scan:** Complete codebase analysis. Run on baseline, main branch merges.
- **Incremental scan:** Only modified files. Run on PRs and feature branches.
- **Fast scan:** Subset of rules optimized for speed, used in developer workflows.

```bash
cx scan create --project-name "my-app" -s . --branch main --scan-types sast \
  --sast-incremental --sast-preset-name "<preset name>"
# --sast-fast-scan selects the fast configuration
```

### Scan Presets

Presets are rule sets for SAST. Built-in presets:

| Preset | Description |
|---|---|
| Checkmarx Default | Comprehensive security ruleset (recommended) |
| High and Medium | Only High/Medium severity rules |
| OWASP Top 10 | Rules mapped to OWASP 2021 |
| PCI DSS | Rules for PCI compliance |
| SANS Top 25 | Rules for SANS/CWE Top 25 |

Custom presets can be created in the UI or via API.

### Results and Triage

SAST results are categorized by:
- **Severity:** Critical, High, Medium, Low, Info
- **State:** To Verify, Confirmed, Not Exploitable, Proposed Not Exploitable
- **Status:** New, Recurring, Resolved, Ignored

**Triage workflow:**
1. Review finding with full data flow (source → propagation → sink)
2. Mark as "Confirmed" (real vulnerability) or "Not Exploitable" (false positive)
3. Assign to developer for remediation
4. Set SLA-based due date
5. Track in Checkmarx One dashboard

"Not Exploitable" state persists across scans — the same false positive will not resurface as "New" on the next scan.

## CxQL (Checkmarx Query Language)

CxQL is a proprietary query language for writing custom SAST rules. It operates on the code graph — AST nodes, data flow paths, and method calls.

### CxQL Fundamentals

```csharp
// CxQL syntax (C#-like)
// Find SQL queries built with string concatenation from HTTP params
CxList httpParams = Find_Inputs();
CxList sqlQueries = Find_SQL_Queries();

// Find paths from HTTP input to SQL queries
CxList paths = sqlQueries.DataInfluencedBy(httpParams);

result = paths;
```

**Core CxQL methods:**

| Method | Purpose |
|---|---|
| `Find_Inputs()` | All external data sources |
| `Find_SQL_Queries()` | All SQL execution points |
| `Find_By_Name(name)` | All nodes with given name |
| `Find_By_Type(type)` | All nodes of given type |
| `DataInfluencedBy(src)` | Nodes influenced by src through data flow |
| `InfluencedBy(src)` | Nodes influenced by src (data or control flow) |
| `GetByAncs(ancestor)` | Nodes that are descendants of ancestor |
| `GetParameters()` | Parameters of method calls |
| `FindByShortName(name)` | Find by partial name match |

**Sanitizer exclusion:**
```csharp
// Exclude paths that pass through a sanitizer
CxList sanitizers = Find_By_Name("MySanitizeMethod");
CxList paths = sqlQueries.DataInfluencedBy(httpParams)
    .ExcludeIfInfluencedBy(sanitizers);
result = paths;
```

### Custom Query Deployment

1. Navigate to Checkmarx One → Presets → Custom Queries
2. Create query (CxQL editor with syntax highlighting)
3. Test against sample project
4. Assign to preset
5. Assign preset to project

Corporate queries can be scoped to:
- **All projects:** Corporate-level
- **Team projects:** Team-level
- **Single project:** Project-level (override)

## KICS (Keeping Infrastructure as Code Secure)

KICS is Checkmarx's open-source IaC scanner (available at github.com/Checkmarx/kics). Integrated into Checkmarx One for enterprise use.

**Supported platforms:**
- Terraform (AWS, Azure, GCP providers)
- AWS CloudFormation / CDK
- Azure Resource Manager
- Kubernetes / Helm
- Dockerfile
- Ansible
- Google Deployment Manager
- Pulumi
- Docker Compose, Crossplane, Serverless Framework, OpenAPI (and others listed below)

**Rule count:** The KICS repository holds roughly 1,800 Rego queries (2.2.x, December 2026). It also covers Docker Compose, Buildah, CI/CD workflows, Crossplane, Knative, Serverless Framework, gRPC and OpenAPI.

**Running KICS standalone:**
```bash
# Docker
docker run -v $(pwd):/path checkmarx/kics:v2.2.3 scan \
  -p /path/terraform \
  -o /path/results \
  --report-formats json,sarif

# Binary
kics scan -p ./infrastructure/ \
  -o ./kics-results \
  --report-formats html,json \
  --exclude-severities info
```

**KICS in GitHub Actions:**
```yaml
- name: KICS IaC Scan
  uses: checkmarx/kics-github-action@5452991e26981bafd49ea1b871c116e49b27fdb7 # v2.2.3
  with:
    path: './terraform'
    output_formats: 'json,sarif'
    fail_on: high,medium
```

**SARIF output integration:** KICS outputs SARIF 2.1.0, which GitHub Security tab displays natively via `upload-sarif` action.

## Results Correlation

Checkmarx One correlates findings across engines — if the same vulnerability appears in SAST, SCA, and DAST, it surfaces as a single correlated result with multiple evidence points.

**Correlation logic:**
- Same CVE or CWE across multiple engines
- Same file/component touched by multiple finding types
- Same application risk aggregated across finding types

**Value:** Reduces duplicate tickets, helps prioritize — a vulnerability with SAST evidence (code-level) + DAST evidence (runtime-confirmed) is definitively exploitable, not theoretical.

## 2026 Supply Chain Incident

Checkmarx's own tooling was compromised in 2026. Audit any pipeline or workstation that used it (https://checkmarx.com/blog/ongoing-security-updates/):

| Component | Affected | Action |
|---|---|---|
| `kics-github-action` | Tampered on March 23 (12:58-16:50 UTC); `@main` references exposed | Pin a current release by commit SHA |
| `ast-github-action` | Malicious tag 2.3.35 (April 22) | Use 2.3.36 or later, pinned by SHA |
| `checkmarx/kics` Docker images | `latest`, `alpine`, `debian`, v2.1.20, v2.1.21 and `-debian` variants malicious on April 22 (12:31-12:59 UTC) | Delete cached copies, re-pull, pin by digest |
| VS Code `ast-results` | 2.53.0, 2.63, 2.66 | 2.67.0 or later |
| VS Code `cx-dev-assist` | 1.7.0, 1.17, 1.19 | Reinstall a clean version (1.18.0 or 1.20.0) |
| Jenkins AST plugin | 2026.5.09 (May 9-10) | Remove it; check the advisory for safe builds |

If any affected item ran in an environment, rotate every secret that runner or workstation could reach, review CI logs, and check the advisory's indicators of compromise. Never reference these actions by branch or `latest`.

## CI/CD Integration

### Checkmarx One CLI (cx)

```bash
# Install (latest Linux x64 build)
curl -L https://download.checkmarx.com/CxOne/CLI/latest/ast-cli_linux_x64.tar.gz | tar xz

# Authenticate: environment variables, or persist with `cx configure set`
export CX_BASE_URI=... CX_TENANT=... CX_CLIENT_ID=... CX_CLIENT_SECRET=...

# Run scan
cx scan create \
  --project-name "my-app" \
  -s . \
  --scan-types sast,sca,iac-security \
  --branch main \
  --report-format sarif \
  --output-path results/
```

### GitHub Actions

```yaml
- name: Checkmarx One Scan
  uses: checkmarx/ast-github-action@35c983073232cb7a26d19c5c9726a75b35c964e6 # 2.3.49
  with:
    base_uri: ${{ vars.CX_BASE_URI }}
    cx_tenant: ${{ vars.CX_TENANT }}
    cx_client_id: ${{ secrets.CX_CLIENT_ID }}
    cx_client_secret: ${{ secrets.CX_CLIENT_SECRET }}
    project_name: ${{ github.repository }}
    branch: ${{ github.ref_name }}
    scan_params: --scan-types sast,sca --sast-incremental
```

### CxFlow (Legacy Integration Tool)

CxFlow is a workflow integration tool for legacy CxSAST deployments. It:
- Watches for webhooks from GitHub/GitLab/Azure DevOps
- Triggers scans automatically
- Routes results to issue trackers (Jira, GitHub Issues, ServiceNow)

In Checkmarx One, use the native integrations and the cx CLI instead. Treat CxSAST work as migration planning (Checkmarx publishes a migration guide and its limitations) and confirm the support end date of your CxSAST version with Checkmarx.

## Checkmarx AI Security

Checkmarx packages its agentic AI capabilities as the **Checkmarx One Assist** agent family, including IDE-side assistance for developers. Capabilities and licensing change between releases, so check the current release notes before promising a specific feature (query generation, remediation, prioritization).

## Policy and Compliance

**Policies in Checkmarx One:**
- Define break-build conditions (e.g., any Critical SAST finding → fail pipeline)
- Map to compliance frameworks (PCI DSS, HIPAA, SOC 2, ISO 27001)
- Set SLA thresholds per severity

```json
// Policy rule example
{
  "name": "Block on Critical",
  "condition": {
    "engine": "sast",
    "severity": "critical",
    "state": ["TO_VERIFY", "CONFIRMED"],
    "count_threshold": 0
  },
  "action": "break_build"
}
```

## Common Troubleshooting

**Scan stuck in "Running" state:**
- Check scan queue in Administration → Scans
- Large monorepos: may need to increase timeout settings
- Network issues uploading large repositories: use `--async` flag and poll status

**High false positive rate on Java:**
- Ensure compiled classes are available (`sonar.java.binaries` equivalent: include `.class` files or Maven/Gradle build output)
- Review sanitizer configurations in custom queries
- Apply preset filters to exclude known FP-prone rules

**Incremental scan missing issues:**
- Ensure baseline scan (full scan) exists for the branch
- Incremental only compares to last full scan of same branch

**SCA not detecting dependencies:**
- Verify package manager files are present (pom.xml, package.json, go.mod, etc.)
- For lockfiles: ensure package-lock.json / yarn.lock / go.sum are committed
- Enable recursive scanning for monorepos with multiple package manifests

---

## Official Vendor Sources
Cite and fetch only these domains for Checkmarx One; anything else needs owner vetting.
- Vendor: Checkmarx
- Domains: `checkmarx.com`, `docs.checkmarx.com`, `github.com/Checkmarx`
- Key pages: https://checkmarx.com/trust/, https://docs.checkmarx.com/en/34965-477968-source-code-storage-and-retention-policy.html, https://github.com/Checkmarx/ast-cli, https://docs.checkmarx.com/en/34965-819866-version-3-70---november-8,-2026.html, https://docs.checkmarx.com/en/34965-68666-migrating-from-sast-to-checkmarx-one.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, Checkmarx publishes PQC guidance on its Zero blog ("Preparing for the post-quantum cryptography era", located via search 2026-12-04, not fetched) but no Checkmarx One product documentation for a quantum-vulnerable query pack or CBOM export was found as of 2026-12-05 (Trust Center fetched, docs.checkmarx.com searched).

- Always add custom CxQL queries (or extend the stock "Use of a Broken or Risky Cryptographic Algorithm" / inadequate key size queries) to inventory RSA/ECDSA/DH key generation and signing calls; stock queries do not flag RSA-2048 or P-256.
- Always use Checkmarx SCA to track crypto-library versions (OpenSSL < 3.5, BouncyCastle, JDK) as the PQC upgrade path.
- Never rely on a passing Checkmarx policy as PQC evidence; see the `appsec` skill for the inventory workflow.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

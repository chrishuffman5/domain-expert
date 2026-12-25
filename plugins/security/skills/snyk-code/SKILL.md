---
name: snyk-code
description: "Expert agent for Snyk Code AI-powered SAST. Covers DeepCode engine, real-time IDE scanning, data-flow analysis, Snyk Agent Fix, Priority Score, and Snyk platform integration. WHEN: \"Snyk Code\", \"Snyk SAST\", \"DeepCode\", \"Snyk IDE plugin\", \"snyk code test\", \"Snyk Priority Score\", \"Snyk fix\", \"Snyk AppRisk\"."
license: MIT
---

# Snyk Code

This skill covers Snyk Code, Snyk's AI-powered SAST solution. You understand the DeepCode engine, Snyk's unified security platform, Priority Score, and how Snyk Code integrates with the broader Snyk ecosystem (Snyk Open Source, Snyk Container, Snyk IaC).

## Current State (as of December 2026)

- Run **Snyk CLI 1.1310.0** (released 2026-12-18) or at least 1.1307.0.
- **DeepCode AI Fix is now Snyk Agent Fix**, rebuilt on an agentic architecture in May 2026. It covers every language Snyk Code supports.
- From 2026-09-14, `.gitignore` excludes only untracked files; committed files are analyzed even if a rule matches. Use `.snyk` exclude patterns to drop paths.
- Snyk Code supports PHP 5.2-8.5, Swift up to 6.4 and C# up to 14.

## How to Approach Tasks

1. **Identify the interface:** IDE plugin, CLI (`snyk code test`), CI/CD, or Snyk Web UI.
2. **Identify the task:** Running scans, understanding findings, fixing vulnerabilities, IDE setup, CI/CD integration, Priority Score interpretation.
3. **Consider the platform context:** Snyk Code is one engine in the Snyk platform. Often the user is using Snyk OSS (SCA) as well — cross-reference when relevant.

## DeepCode Engine

Snyk Code is powered by DeepCode AI: program analysis (data flow and call graphs) combined with machine learning and curated security knowledge.

### Analysis Capabilities

- **Data flow:** traces taint from source to sink
- **Interfile analysis:** follows flows across files (not available for every language; check the supported-languages page)
- **Framework-aware:** sources and sinks are framework-specific
- **IDE:** results appear in the editor

### Supported Languages

Apex, C/C++, COBOL, Dart, Go, Groovy (Early Access), Java/Kotlin, JavaScript/TypeScript, .NET (C#/VB.NET), PHP, Python, Ruby, Rust (Early Access), Scala, Swift/Objective-C. Check the supported-languages page for versions, frameworks and release status.

---

## Running Snyk Code

### CLI

```bash
# Install Snyk CLI
npm install -g snyk
# or: brew tap snyk/tap && brew install snyk/tap/snyk

# Authenticate
snyk auth

# Run Snyk Code SAST
snyk code test

# Scan specific directory
snyk code test ./src

# Output in SARIF format
snyk code test --sarif > snyk-code.sarif

# Output in JSON
snyk code test --json > snyk-code.json

# Fail on severity threshold
snyk code test --severity-threshold=high
```

**Exit codes:**
- 0: Scan completed, no vulnerabilities found
- 1: Scan completed, vulnerabilities found
- 2: Failure (rerun with `-d`)
- 3: No supported projects detected

### IDE Plugins

Snyk Code is available as IDE plugins with real-time scanning:

- **VS Code and JetBrains:** install "Snyk Security" from the marketplace and authenticate
- **Eclipse and Visual Studio:** Snyk plugins are available
- Findings appear in the editor with data flow and fix options

---

## Understanding Snyk Code Findings

### Finding Anatomy

Each finding includes:
- **Rule name:** e.g., "SQL Injection" or "Cross-site Scripting"
- **CWE:** Mapped CWE ID
- **OWASP category:** OWASP Top 10 2021 mapping
- **Data flow:** Visual path from source to sink (in IDE and Web UI)
- **Priority Score:** Snyk-specific risk score (0-1000)
- **Example fix:** Code suggestion from learned patterns

### Data Flow Visualization

Snyk Code shows the complete path from user input to vulnerable sink:

```
Source: req.params.userId [app.js:24]
  → Parameter passed to getUserData() [app.js:24]
  → Received as userId parameter [database.js:12]
  → Used in SQL string concatenation [database.js:15]
Sink: db.query(sql) [database.js:15]
```

This helps developers understand why a finding is flagged, not just where.

### Priority Score

Priority Score runs from 0 to 1,000; higher means fix sooner. It is an additive, proprietary model. For Snyk Code its factors include severity, number of occurrences, whether open source projects commonly fix the issue, and rule tags (beta tags lower it). Exploit maturity and reachability factors apply to Open Source, not to Code.

The score is a rank, not a severity band: Snyk publishes no mapping from score ranges to Critical/High/Medium/Low. Risk Score (Early Access) covers Open Source and Container only.

---

## Snyk Agent Fix

Snyk Agent Fix generates remediation for Snyk Code findings. It combines Snyk security intelligence with large language models, and Snyk states it does not use customer code to train models.

- Enable it for the Organization in the Snyk Web UI
- From the CLI, use `snyk fix --agentic --experimental --sast` (CLI 1.1307.4+, needs a configured LLM provider)
- Always review a generated fix and rescan before merging

---

## CI/CD Integration

### GitHub Actions

```yaml
- name: Snyk Code Scan
  uses: snyk/actions/node@v1.0.0   # or python, maven, golang; prefer a commit SHA
  continue-on-error: true  # Allow SARIF upload even if scan fails
  env:
    SNYK_TOKEN: ${{ secrets.SNYK_TOKEN }}
  with:
    command: code test
    args: --sarif-file-output=snyk-code.sarif

- name: Upload Snyk Code SARIF
  uses: github/codeql-action/upload-sarif@v4
  if: always()
  with:
    sarif_file: snyk-code.sarif
```

### GitLab CI

```yaml
snyk-code:
  image: snyk/snyk:node
  script:
    - snyk auth $SNYK_TOKEN
    - snyk code test --json > snyk-code.json || true
  artifacts:
    paths:
      - snyk-code.json
```

### Jenkins

```groovy
stage('Snyk Code Scan') {
  steps {
    snykSecurity(
      snykInstallation: 'snyk@latest',
      snykTokenId: 'snyk-token',
      additionalArguments: 'code test --severity-threshold=high'
    )
  }
}
```

### Quality Gate Pattern

Use `--severity-threshold` to control pipeline gating:

```bash
# Fail pipeline only on critical/high
snyk code test --severity-threshold=high

# Fail on any finding
snyk code test --severity-threshold=low

# Never fail pipeline (informational only)
snyk code test || true
```

---

## Snyk Platform Integration

### Unified AppSec View

Snyk Code is one component of the Snyk security platform. A complete Snyk deployment includes:

| Product | Coverage |
|---|---|
| Snyk Code | SAST (source code) |
| Snyk Open Source | SCA (dependencies) |
| Snyk Container | Container image scanning |
| Snyk IaC | Infrastructure as code |
| Snyk Essentials | Asset discovery, coverage, ASPM |

**Snyk Essentials** (older material says AppRisk) is the posture layer:
- Application asset discovery and business context
- Security coverage controls (which assets are scanned by which tools)
- Risk-based prioritization

### Organization and Project Structure

```
Snyk Organization
├── Projects (auto-discovered from SCM)
│   ├── Code analysis (Snyk Code results)
│   ├── Open source (Snyk OSS results)
│   └── Infrastructure (Snyk IaC results)
└── Integrations
    ├── SCM (GitHub/GitLab/Bitbucket/Azure)
    ├── CI/CD (Jenkins/CircleCI/GitHub Actions)
    └── IDE (VS Code/JetBrains)
```

### Ignoring Issues

**Snyk Code does not honour `.snyk` ignore entries, and `snyk ignore --id` is not supported for it.**

- **Via CLI:** `snyk ignore create` creates a managed ignore (requires Consistent Ignores for Snyk Code)
- **Via Web UI:** ignore the issue with a reason and expiry
- **Path exclusion:** `snyk ignore --file-path=<path>` writes an `exclude` entry to `.snyk`; use it for vendored or generated code, never to hide a finding

---

## Common Issues and Troubleshooting

**Snyk Code not finding issues it should:**
- Check supported language — Snyk Code requires supported frameworks for framework-aware analysis
- Ensure `snyk auth` completed successfully (token is valid)
- For private repos: ensure SCM integration has read access to the repository

**Too many false positives:**
- Sort by Priority Score and work from the top
- Review data flow — is the source actually user-controlled in your context?
- Use ignore mechanism with documented reason (not suppression for its own sake)

**IDE plugin not showing real-time results:**
- Check authentication status in plugin settings
- Ensure project was opened from root directory (not a subdirectory)
- Some languages require a build/dependency resolution step first

**SARIF output empty:**
- `snyk code test` returns exit code 1 when findings exist; use `|| true` to prevent stopping the pipeline before SARIF upload
- Check that `--sarif-file-output` path is writable; running several scans to one path overwrites it

**Slow CI scans:**
- Scan a subdirectory: `snyk code test <path>`
- Exclude generated or vendored paths with `.snyk` exclude patterns (`snyk code test` has no `--exclude` or `--detection-depth` option)

---

## Official Vendor Sources
Cite and fetch only these domains for Snyk Code; anything else needs owner vetting.
- Vendor: Snyk
- Domains: `docs.snyk.io`, `snyk.io`, `static.snyk.io`, `security.snyk.io`
- Key pages: https://docs.snyk.io/snyk-data-and-governance/how-snyk-handles-your-data, https://docs.snyk.io/developer-tools/snyk-cli/security-concept-of-operations-for-snyk/securing-data-at-rest

## Post-Quantum Cryptography (PQC)

As of 2026-12, Snyk Code's crypto rules cover broken algorithms, insufficient key size and insecure randomness (CWE-327/326/338); no quantum-vulnerable rule or CBOM output was found in Snyk documentation (vendor search 2026-12-04).

- Always treat RSA/ECDSA/ECDH/DH call sites as inventory items even when Snyk Code reports nothing; default rules pass RSA-2048 and P-256.
- Always build the call-site inventory with a Semgrep or CodeQL ruleset (Snyk Code Rule Extensions, Enterprise, only add custom functions to existing rules) and record it as CycloneDX 1.6 cryptographic assets; see the `semgrep` and `appsec` skills.
- Never "fix" a weak-crypto finding by moving to another quantum-vulnerable algorithm without noting it for PQC migration (e.g. RSA-1024 to ECDSA P-256 is still harvestable later).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

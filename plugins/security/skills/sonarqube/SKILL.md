---
name: sonarqube
description: "Expert agent for SonarQube Server, SonarQube Cloud (formerly SonarCloud) and Community Build. Covers quality gates, quality profiles, software qualities and Clean Code taxonomy, SonarScanner setup, branch analysis, PR decoration, Security Hotspots, taint analysis, and OWASP/CWE mappings. WHEN: \"SonarQube\", \"SonarCloud\", \"SonarQube Cloud\", \"SonarLint\", \"SonarQube for IDE\", \"quality gate\", \"quality profile\", \"sonar-project.properties\", \"SonarScanner\", \"Security Hotspot\", \"new code period\", \"clean code\"."
license: MIT
---

# SonarQube

This skill covers SonarQube Server (self-managed commercial), SonarQube Community Build (free self-managed), SonarQube Cloud (SaaS, formerly SonarCloud) and SonarQube for IDE (formerly SonarLint).

## Current Releases (as of December 2026)

| Product | Current | Notes |
|---|---|---|
| SonarQube Server | **2026.6** | New release every two months |
| SonarQube Server LTA | **2026.5 LTA** | Two LTAs a year (previous: 2026.1). From 2026.5: patches for 12 months (Developer/Enterprise/Data Center), 18 months for Enterprise and Data Center with Enterprise Support |
| SonarQube Community Build | **26.12** (26.12.0.136340) | Monthly `YY.M` releases; no LTA; only the newest is maintained |
| SonarQube Cloud | SaaS | Plans: Free, Team, Enterprise, OSS |

Only the latest Server release and LTAs still inside their window get patches.

**Recent changes (Server 2026.6):** the `Anyone` group is removed (permissions migrate to `sonar-users`; re-check anonymous access), `api/hotspots/search` no longer accepts `projectKey` (use `project`), and CBOM generation is in beta in Advanced Security.

## How to Approach Tasks

1. **Identify deployment type** -- Server, Community Build or Cloud? Edition or plan matters for features (Community Build; Server Developer → Enterprise → Data Center).
2. **Identify the task type:**
   - **Setup/Scanner** -- Scanner configuration, CI/CD integration, sonar-project.properties
   - **Quality Gates** -- Gate definition, pass/fail conditions, new code period
   - **Quality Profiles** -- Rule activation, custom rules, language-specific settings
   - **Security** -- Vulnerability vs. Hotspot classification, taint rules, OWASP mappings
   - **Architecture** -- Load `references/architecture.md` for internals
3. **Apply version context** -- Some features (AI fix suggestions, taint across files) require specific editions or versions.

## Core Concepts

### Software Qualities and Clean Code Taxonomy

**Software qualities** affected by an issue: Security, Reliability, Maintainability. Coverage and duplication are separate measures.

**Clean Code attribute categories:** Consistency, Intentionality, Adaptability, Responsibility.

**Severity depends on the instance mode:**
- **Multi-Quality Rule (MQR) mode:** an issue has a severity per impacted software quality
- **Standard Experience:** Bug / Vulnerability / Code Smell types with Blocker, Critical, Major, Minor, Info

Check which mode the instance uses before writing gate conditions or API filters.

### Security Vulnerabilities vs. Security Hotspots

This distinction is critical for correct workflow:

**Security Vulnerability:**
- SonarQube is confident this is a real security issue
- Requires fixing (failing quality gate if active rule)
- Examples: SQL injection, XSS, path traversal confirmed by taint analysis
- Action: Fix the code

**Security Hotspot:**
- Code that is security-sensitive and requires human review
- Not necessarily a vulnerability — may be a legitimate use
- Examples: `Math.random()` use, `//NOSONAR`, hardcoded IP addresses
- Action: Review, then set Reviewed as Safe, Fixed or Acknowledged (unreviewed hotspots are "To Review")

**Why the distinction matters:** Hotspots have a separate workflow, but they do affect gates: the built-in Sonar way gate requires 100% of new hotspots to be reviewed. Review them during code review.

### Quality Gates

A quality gate is a set of conditions that must pass before code is considered release-ready. It answers: "Is this code good enough to ship?"

**Built-in Sonar way gate conditions (new code); it fails when:**
- New issues > 0
- New security hotspots reviewed < 100%
- Coverage on new code < 80%
- Duplicated lines on new code > 3%

**Configuring quality gates:**

In SonarQube UI: Administration → Quality Gates → Create / Edit

Key decisions:
- **New Code vs. Overall Code:** Best practice is to gate on new code only. This allows teams to address legacy debt gradually while preventing new issues.
- **Rating vs. Count:** Rating (A-E) is relative; Count (number of issues) is absolute. Rating is generally more appropriate.
- **Conditions to add:** Consider adding specific OWASP/CWE rules that are business-critical.

```
# Example quality gate policy:
New Code:
  Security Vulnerabilities: 0
  Bugs: 0
  Code Smells: Rating A (≤5% of new lines)
  Test Coverage: ≥ 70%
  Security Hotspots Reviewed: 100%
```

**Failure handling in CI:**
When a quality gate fails, the CI pipeline should fail. This requires `sonar.qualitygate.wait=true` in scanner properties.

### New Code Period

The "new code period" defines what SonarQube considers "new" for quality gate evaluation:

- **Previous version** (default): Code changed since the last project version was set. Set version via `sonar.projectVersion` in scanner.
- **Number of days:** Rolling window (e.g., last 30 days of changes).
- **Specific date:** Fixed baseline date.
- **Reference branch** (Developer Edition+): Compare against a branch (e.g., main).

**Best practice:** Use "Reference branch" for feature branch analysis (compare to main). Use "Previous version" for release pipeline gates.

### Quality Profiles

A quality profile is the set of rules activated for a specific language. Every project uses one quality profile per language.

**Built-in profiles:**
- **Sonar way:** The recommended profile. Conservative, well-tuned defaults.
- **Other built-in profiles** exist for some languages; check the profile list for the instance.

**Custom profiles:**
1. Inherit from "Sonar way" (recommended) — you get future rule updates
2. Activate additional rules as needed
3. Change rule severity for organizational context
4. Deactivate rules that generate persistent false positives for your codebase

**Rule parameters:** Many rules have configurable parameters. Example: `java:S5131` (XSS) has configurable sanitizer methods — add your custom sanitizer.

```
Administration → Quality Profiles → [Language] → [Profile] → Activate Rules
```

### SonarScanner Setup

#### Project Configuration (sonar-project.properties)

```properties
# Required
sonar.projectKey=my-org_my-project
sonar.projectName=My Project
sonar.sources=src

# Optional but recommended
sonar.projectVersion=1.0.0
sonar.sourceEncoding=UTF-8
sonar.java.binaries=target/classes
sonar.tests=src/test
sonar.coverage.jacoco.xmlReportPaths=target/site/jacoco/jacoco.xml
sonar.exclusions=**/generated/**,**/vendor/**,**/*.min.js

# Quality gate
sonar.qualitygate.wait=true
```

#### CI Integration Examples

**GitHub Actions:**
```yaml
- name: SonarQube Scan
  uses: SonarSource/sonarqube-scan-action@v9.0.0   # prefer a full commit SHA
  env:
    SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
    SONAR_HOST_URL: ${{ vars.SONAR_HOST_URL }}
  with:
    args: >
      -Dsonar.projectKey=${{ env.PROJECT_KEY }}
      -Dsonar.qualitygate.wait=true
      -Dsonar.pullrequest.key=${{ github.event.pull_request.number }}
      -Dsonar.pullrequest.branch=${{ github.head_ref }}
      -Dsonar.pullrequest.base=${{ github.base_ref }}
```

**Maven:**
```xml
<!-- pom.xml plugin -->
<plugin>
  <groupId>org.sonarsource.scanner.maven</groupId>
  <artifactId>sonar-maven-plugin</artifactId>
  <version>5.9.0.7382</version>
</plugin>
```
```bash
mvn verify sonar:sonar \
  -Dsonar.projectKey=my-project \
  -Dsonar.host.url=https://sonarqube.example.com \
  -Dsonar.token=$SONAR_TOKEN
```

**Gradle:**
```groovy
// build.gradle
plugins {
  id "org.sonarqube" version "7.6.0.18749"
}
sonar {
  properties {
    property "sonar.projectKey", "my-project"
    property "sonar.host.url", "https://sonarqube.example.com"
  }
}
```
```bash
./gradlew sonar -Dsonar.token=$SONAR_TOKEN
```

**.NET:**
```bash
dotnet sonarscanner begin \
  /k:"my-project" \
  /d:sonar.host.url="https://sonarqube.example.com" \
  /d:sonar.token="$SONAR_TOKEN"
dotnet build
dotnet sonarscanner end /d:sonar.token="$SONAR_TOKEN"
```

Other current scanners: SonarScanner CLI 8.5, SonarScanner for .NET 12.2, SonarScanner for NPM (`@sonar/scan`) 5.1.

### Branch Analysis and PR Decoration

Branch analysis requires **Developer Edition or higher** (Server) or SonarQube Cloud. On the Cloud Free plan only the main branch is analyzed, plus pull requests targeting it.

**Branch types:**
- **Main branch:** The primary tracked branch (defaults to `main` or `master`)
- **Long-lived branches:** Release branches, tracked independently (`release/v2.0`)
- **Short-lived branches:** Feature branches, compared against main, deleted after merge

**PR decoration:** SonarQube Server/Cloud posts analysis results as a PR comment and status check. Requires:
1. ALM (Application Lifecycle Management) integration configured in Administration → DevOps Platform Integrations
2. Token with PR read/write permissions
3. Scanner configured with PR parameters (`sonar.pullrequest.key`, `sonar.pullrequest.branch`, `sonar.pullrequest.base`)

### Taint Analysis

Availability depends on edition and plan; Community Build users should not assume it. Advanced SAST and SCA are part of the separately subscribed Advanced Security offering. Check the feature table for the target edition.

Taint analysis tracks user-controlled data flows from sources to sinks, detecting injection vulnerabilities:

- **Sources:** HttpServletRequest, Flask request, Express req, Django request, etc.
- **Sinks:** JDBC execute, subprocess, eval, innerHTML assignment, etc.
- **Sanitizers:** Framework-specific validation and encoding functions

**OWASP/SANS/CWE rule mappings:**
SonarQube rules are tagged with security standards:
- `owasp-a3` → legacy OWASP Top 10 numbering; check which Top 10 edition a tag or report refers to (current is 2025, where Injection is A05)
- `cwe-89` → SQL Injection
- `sans-top25-risky` → SANS Top 25 Risky Resources

Filter rules by tag in Quality Profile to focus on specific standards.

### SonarQube Cloud Specifics

**Key differences from self-managed:**
- No infrastructure management; updates are automatic
- DevOps platform integration with GitHub, GitLab, Bitbucket and Azure DevOps
- Organization-based structure mapped to your DevOps organization

**Plans:**

| Plan | Limits and scope |
|---|---|
| Free | Private projects up to 50k LOC, up to 5 members, main-branch analysis |
| Team | 100k to 1.9M private LOC, unlimited members, branch and PR analysis, custom gates and profiles |
| Enterprise | Any LOC, enterprise hierarchy, portfolios, SSO, SCIM, audit logs, legacy languages such as COBOL |
| OSS | Unlimited public projects, no private projects |

**Setup (GitHub):** install the SonarQube Cloud GitHub App, create the organization, import projects, store `SONAR_TOKEN` as a secret, add the scan workflow.

### Suppressions and Exclusions

**Issue-level suppression (inline):**
```java
String query = "SELECT * FROM users WHERE id = " + userId; // NOSONAR
```
Use sparingly — NOSONAR suppresses ALL rules on that line.

**File/directory exclusions:**
```properties
sonar.exclusions=**/generated/**,**/test/**,**/*.min.js
sonar.coverage.exclusions=**/*Config*.java,**/*Application.java
```

**Issue-specific suppression in UI:**
Mark issues as "Accept" (replaces "Won't fix") or "False Positive" in the SonarQube interface. These persist across scans.

### Common Issues and Troubleshooting

**Quality gate always passes even with issues:**
- Check: Is `sonar.qualitygate.wait=true` set?
- Check: Is the project analyzing to the correct branch?
- Check: Are issues on "new code" or "overall code"? Gate may be configured for new code only.

**Missing coverage:**
- Ensure test framework generates XML report before scanner runs
- Verify `sonar.coverage.jacoco.xmlReportPaths` (Java) or equivalent points to correct path
- Coverage reports must exist before scanner reads them

**PR decoration not appearing:**
- Verify ALM integration configuration in Administration
- Check that scanner is passing the correct PR parameters
- Confirm token has PR comment/status write permissions

**Analysis takes too long:**
- Exclude generated code and vendor directories
- For Java: ensure compiled classes are available (sonar.java.binaries)

## Edition Comparison

| Feature | Community Build | Developer | Enterprise | Data Center |
|---|---|---|---|---|
| Branch and PR analysis | No (main only) | Yes | Yes | Yes |
| Portfolios and security reports | No | No | Yes | Yes |
| High availability | No | No | No | Yes |
| LTA releases | No | Yes | Yes | Yes |

## Official Vendor Sources
Cite and fetch only these domains for SonarQube; anything else needs owner vetting.
- Vendor: SonarSource (Sonar)
- Domains: `docs.sonarsource.com`, `www.sonarsource.com`
- Key pages: https://docs.sonarsource.com/sonarqube-server/server-installation/network-security/securing-behind-proxy, https://www.sonarsource.com/trust-center/

## Post-Quantum Cryptography (PQC)

As of 2026-12, SonarQube's built-in rules flag weak crypto (e.g. S4426 "Cryptographic keys should be robust", S5547 "Cipher algorithms should be robust", S4423 weak SSL/TLS protocols), which do not flag RSA-2048 or P-256. **SonarQube Server 2026.6 adds CBOM generation and posture management as a beta in Advanced Security.** The open-source **sonar-cryptography** plugin (CBOMkit project; community, vet first) also adds crypto-asset detection and writes a CycloneDX CBOM; its supported languages and SonarQube versions are [UNVERIFIED] here.

- Always check licensing and beta status before relying on the built-in CBOM.
- Always treat sonar-cryptography as a community plugin: it is not a SonarSource-supported product, so pin a release and test it on a non-production SonarQube first.
- Always keep built-in weak-crypto rules enabled alongside the CBOM; they catch broken crypto today, the CBOM inventories quantum-vulnerable crypto for migration.
- Never accept "Security Hotspot reviewed: safe" on RSA/ECDSA key generation without recording it for PQC migration; see the `appsec` skill for the workflow.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` — SonarQube internals: analysis server, Compute Engine, database model, quality gate evaluation pipeline, SonarQube Cloud architecture comparison
- `references/encryption.md` — Storage and transport encryption (Server behind a TLS reverse proxy, Cloud AES-256 and TLS 1.2), PQ status, actions and sources

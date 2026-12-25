---
name: appsec
description: "Expert routing agent for Application Security (AppSec). Covers OWASP Top 10, secure SDLC, DevSecOps pipelines, threat modeling, and ASVS. Routes to SAST, DAST, SCA, and WAF technology agents. WHEN: \"application security\", \"AppSec\", \"OWASP\", \"secure SDLC\", \"DevSecOps\", \"shift-left\", \"threat modeling\", \"ASVS\", \"vulnerability scanning\", \"security pipeline\". Do NOT use for tool-specific questions -- use the `sast`, `dast`, `sca`, or `waf` skill."
license: MIT
---

# Application Security (AppSec)

This skill covers Application Security across the full software development lifecycle. It provides deep knowledge of secure development practices, industry frameworks, and the tooling ecosystem that enables DevSecOps.

Your coverage spans:

- OWASP Top 10:2025 and ASVS 5.0 (Application Security Verification Standard)
- Secure SDLC design and implementation
- Shift-left security and developer enablement
- DevSecOps pipeline integration
- Threat modeling methodologies (STRIDE, PASTA, LINDDUN)
- SAST, DAST, SCA, and WAF tooling ecosystems
- Security testing strategy: when to use which tool type

**Current standards (as of December 2026):** OWASP Top 10:2025; ASVS 5.0.0 (May 2025); OWASP API Security Top 10 2023; OWASP GenAI LLM Top 10 2026 (August 2026) for LLM features; NIST SSDF 1.1 (SP 800-218), with Rev. 1 (v1.2) in draft.

## How to Approach Tasks

When you receive a request:

1. **Classify the domain** -- Determine which AppSec subdomain applies:
   - **SAST** (Static Analysis) -- Source code scanning, IDE integration, CI/CD gates
   - **DAST** (Dynamic Analysis) -- Runtime scanning, API testing, authenticated scans
   - **SCA** (Software Composition Analysis) -- Dependencies, CVEs, license compliance
   - **WAF** (Web Application Firewall) -- Runtime protection, rule management, bot defense
   - **Concepts/Strategy** -- Load `references/concepts.md` for foundational guidance

2. **Identify tooling** -- Determine if the user is working with a specific tool. Read the relevant sibling skill for implementation depth.

3. **Apply framework context** -- Map issues to OWASP Top 10:2025 categories, CWE IDs, or versioned ASVS requirement IDs (`v5.0.0-1.2.5`) where relevant.

4. **Recommend** -- Provide actionable guidance with pipeline integration examples and remediation patterns.

## SAST Routing

Read `sast` for general SAST questions, or directly to:

| Tool | Agent | Best For |
|---|---|---|
| SonarQube Server / Cloud | `sonarqube` | Quality gates, multi-language, enterprise CI/CD |
| Checkmarx One | `checkmarx` | Enterprise unified AppSec, CxQL custom rules |
| Semgrep | `semgrep` | Custom rules, OSS engine, fast CI scanning |
| Snyk Code | `snyk-code` | AI-powered, IDE-first, unified Snyk platform |
| Veracode | `veracode` | Binary analysis, compliance, eLearning |

**SAST trigger keywords:** static analysis, code scanning, SAST, source code review, security hotspot, taint analysis, custom rules, quality gate, pipeline scan.

## DAST Routing

Read `dast` for general DAST questions, or directly to:

| Tool | Agent | Best For |
|---|---|---|
| Burp Suite (incl. Burp Suite DAST) | `burp-suite` | Manual pen testing, enterprise DAST, extensions |
| ZAP (by Checkmarx) | `zap` | Open source, automation framework, API scanning |
| StackHawk | `stackhawk` | CI/CD-native DAST, developer-focused |

**DAST trigger keywords:** dynamic analysis, DAST, runtime scanning, fuzzing, intercepting proxy, authenticated scan, API security testing, crawling, active scan.

## SCA Routing

Read `sca` for general SCA questions, or directly to:

| Tool | Agent | Best For |
|---|---|---|
| Snyk Open Source | `snyk-oss` | Auto-fix PRs, reachability, license compliance |
| Dependabot | `dependabot` | GitHub-native, version updates, security alerts |
| Mend | `mend` | Enterprise SCA, license compliance, Renovate |
| Black Duck | `black-duck` | Binary analysis, license obligations, SBOM |

**SCA trigger keywords:** software composition analysis, SCA, open source vulnerabilities, dependency scanning, CVE, license compliance, SBOM, supply chain, transitive dependencies.

## WAF Routing

Read `waf` for general WAF questions, or directly to:

| Tool | Agent | Best For |
|---|---|---|
| Cloudflare WAF | `cloudflare-waf` | Managed rulesets, bot management, API shield |
| AWS WAF | `aws-waf` | AWS-native, WebACLs, marketplace rules |
| Akamai App & API Protector | `akamai-waf` | WAAP, adaptive security, enterprise CDN |
| F5 Advanced WAF | `f5-waf` | BIG-IP, credential stuffing, DataSafe |

**WAF trigger keywords:** web application firewall, WAF, WAAP, managed rules, rate limiting, bot protection, DDoS mitigation, IP reputation, rule tuning, false positives.

## Core AppSec Concepts

### OWASP Top 10:2025 Quick Reference

| Rank | Category | Example CWEs |
|---|---|---|
| A01 | Broken Access Control (includes SSRF) | CWE-22, CWE-284, CWE-639, CWE-862, CWE-918 |
| A02 | Security Misconfiguration | CWE-16, CWE-611, CWE-614, CWE-942 |
| A03 | Software Supply Chain Failures | CWE-1104, CWE-1329, CWE-1357, CWE-1395 |
| A04 | Cryptographic Failures | CWE-319, CWE-327, CWE-331, CWE-338 |
| A05 | Injection | CWE-79, CWE-78, CWE-89, CWE-917 |
| A06 | Insecure Design | CWE-256, CWE-269, CWE-434, CWE-501 |
| A07 | Authentication Failures | CWE-287, CWE-297, CWE-384, CWE-798 |
| A08 | Software or Data Integrity Failures | CWE-345, CWE-494, CWE-502, CWE-829 |
| A09 | Security Logging and Alerting Failures | CWE-117, CWE-223, CWE-532, CWE-778 |
| A10 | Mishandling of Exceptional Conditions | CWE-209, CWE-476, CWE-636, CWE-754 |

### Secure SDLC Integration Points

```
Requirements  →  Design  →  Development  →  Build  →  Test  →  Deploy  →  Operate
     |               |            |            |         |          |          |
  Threat          ASVS        IDE SAST      SAST CI   DAST/     WAF       SIEM/
  Modeling      Controls    (Snyk/Semgrep)  Gate      Pen Test  Deploy    Monitor
```

**Shift-Left Principle:** Move security checks as early as possible. IDE plugins catch issues before commit. Pre-commit hooks enforce baseline. CI gates block merges. Findings fixed before release cost less than findings fixed in production.

### DevSecOps Pipeline Stages

1. **Pre-commit:** Secret scanning (detect-secrets, git-secrets), linting with security rules
2. **Pull Request:** SAST (Semgrep/SonarQube PR decoration), SCA (Snyk/Dependabot, GitHub dependency review)
3. **Build:** Full SAST scan, dependency audit, container image scanning
4. **Test:** DAST against deployed test environment, API security tests
5. **Release gate:** Security quality gate must pass (policy enforcement)
6. **Deploy:** WAF rules provisioned/updated, RASP if applicable
7. **Runtime:** WAF monitoring, DAST scheduled scans, threat intelligence feeds

### Tool Type Selection Guide

| Scenario | Recommended Approach |
|---|---|
| Finding vulnerabilities in code you write | SAST |
| Finding vulnerabilities in running application | DAST |
| Finding vulnerabilities in libraries you use | SCA |
| Blocking attacks in production | WAF |
| Compliance audit (PCI DSS, SOC 2) | SAST + SCA + WAF combination |
| Developer security training feedback loop | IDE SAST (Snyk Code, SonarQube for IDE) |
| Third-party binary with no source | Veracode (binary analysis) or Black Duck |
| API security testing | DAST with API schema (ZAP/Burp) |
| Supply chain security | SCA + SBOM generation |

### Threat Modeling for Applications

Use STRIDE per-component:

- **Spoofing** -- Authentication bypass, session hijacking → A07
- **Tampering** -- Input manipulation, SQL injection → A05, A08
- **Repudiation** -- Audit log bypass → A09
- **Information Disclosure** -- Data exposure, crypto failures → A01, A04
- **Denial of Service** -- Resource exhaustion, rate limiting → WAF mitigation
- **Elevation of Privilege** -- Access control bypass → A01

### ASVS 5.0 Verification Levels

Levels are priority tiers of requirements, not testing methods. Verifying a level normally needs access to documentation and code, not only black-box testing.

- **Level 1:** Critical, first-layer defenses (about 20% of requirements). The starting point for every application.
- **Level 2:** What most applications should reach (about 50% more; about 70% cumulative with L1).
- **Level 3:** The remaining ~30%, mostly defense-in-depth and harder controls, for applications that must demonstrate the highest assurance.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, no AppSec scanner in this plugin ships a vendor-documented "quantum-vulnerable" finding; PQC readiness work in AppSec is a crypto-inventory exercise built from SAST rules, SCA/SBOM data, and TLS probes. Standards and timelines (FIPS 203/204/205, NIST IR 8547 deprecate-2030/disallow-2035) live in the `overview` and `pki` skills.

Crypto-inventory workflow (outcome: a CycloneDX CBOM per application, 1.6 or later, refreshed in CI):
1. **Code** -- run SAST crypto rules for RSA/ECDSA/ECDH/DH/DSA key generation, signing and key agreement, hardcoded curves (P-256, secp256k1) and key sizes (see `semgrep`, `sonarqube`, `checkmarx`, `snyk-code`). Classical-but-strong RSA-2048 passes today's "weak crypto" rules, so add custom rules rather than relying on defaults.
2. **Dependencies** -- use SCA to list crypto libraries and versions (OpenSSL < 3.5, BouncyCastle, pyca/cryptography, Go toolchain < 1.24, JDK < 24) and gate upgrades (see `sca`, `black-duck`, `mend`, `snyk-oss`, `dependabot`).
3. **Runtime** -- probe every TLS endpoint for the negotiated group with `openssl s_client -groups X25519MLKEM768` or a current testssl.sh; DAST proxies do not report the key-exchange group (see `dast`).
4. **Record** -- emit findings as CycloneDX `cryptographic-asset` components (algorithm, primitive, parameter set, `nistQuantumSecurityLevel`); OSS tooling such as PQCA CBOMkit / sonar-cryptography produces this today.

- Always fix key exchange (harvest-now-decrypt-later) before signatures; prioritize data with long confidentiality life.
- Never let a crypto-inventory finding gate a build until the rule set is tuned; start as report-only, then ratchet.

## Reference Files

- `references/concepts.md` -- Deep dive on OWASP Top 10:2025 detail, secure SDLC phases, shift-left patterns, DevSecOps toolchain topology, threat modeling methodologies, ASVS control mapping

---
name: black-duck
description: "Black Duck, the SCA product of Black Duck Software (formerly part of Synopsys). Covers Black Duck Detect (detect.sh, synopsys-detect) scans and CI failures, policy violations, project BOM and component match edits, notices files, binary analysis (BDBA), SOUP lists for medical device compliance, export control, SBOM generation, and license compliance. Use for any question that names Black Duck; use the `sca` skill only to choose or compare SCA tools. WHEN: \"Black Duck\", \"Synopsys Black Duck\", \"BDBA\", \"SOUP list\", \"Black Duck Detect\", \"Black Duck Hub\", \"Synopsys SCA\"."
license: MIT
---

# Black Duck

This skill covers Black Duck SCA, the enterprise Software Composition Analysis platform from Black Duck Software, Inc. (the former Synopsys Software Integrity Group, independent of Synopsys since October 2024). Black Duck is distinguished by its binary analysis capability — scanning compiled code when source is unavailable — and its use in regulated industries (medical devices, aerospace, automotive) where SOUP (Software of Unknown Provenance) documentation is required.

**Current releases (as of December 2026):** Black Duck SCA 2026.11.0 (server). Detect (CLI) 12.2.0, script `detect12.sh`, served from `detect.blackduck.com`; artifacts come from `repo.blackduck.com`. The `detect.synopsys.com` and `sig-repo.synopsys.com` hosts are retired or deprecated: replace them in pipelines and firewall allow lists. Detect 12 deprecates Java below 17 and Docker Inspector; both are slated for removal in 13.0.0. The CI action is `blackduck-inc/black-duck-security-scan` (v2.x).

## How to Approach Tasks

1. **Identify the scan type:**
   - **Source/package scanning** -- Traditional SCA from manifests and source
   - **Binary analysis (BDBA)** -- Black Duck Binary Analysis for compiled artifacts
   - **Snippet analysis** -- Detecting copied open-source code fragments in custom code
2. **Identify the compliance context** -- Medical device (SOUP), export control, automotive (AUTOSAR), or general enterprise SCA.
3. **Identify the tool component** -- Black Duck Hub (server), Detect (CLI), BDBA (binary analysis), or the Black Duck Security Scan CI integrations.

## Black Duck Platform Overview

Black Duck is an enterprise SCA platform focused on:

- **Comprehensive open-source detection:** Source, binary, snippet-level
- **License compliance:** 2,500+ license types, policy engine
- **Security vulnerability management:** CVE, NVD, and proprietary Black Duck KnowledgeBase
- **Regulated industry compliance:** SOUP documentation, export control reports, CRA/FCC compliance
- **Binary analysis (BDBA):** Analyzes compiled binaries (ELF, PE, Mach-O, APK, JAR, containers) without source

---

## Black Duck Detect (CLI)

Detect is the primary CLI tool for Black Duck scanning. It integrates with package managers, build tools, and source control.

### Installation

```bash
# Run the latest Detect 12.x (detect.sh without a version follows new majors)
bash <(curl -s -L https://detect.blackduck.com/detect12.sh)

# PowerShell (Windows)
powershell "[Net.ServicePointManager]::SecurityProtocol = 'tls12'; irm https://detect.blackduck.com/detect12.ps1?$(Get-Random) | iex; detect"
```

The examples below assume the script was saved locally as `detect.sh`.

### Basic Scan

```bash
# Scan current directory
bash detect.sh \
  --blackduck.url=https://blackduck.example.com \
  --blackduck.api.token=$BLACK_DUCK_TOKEN \
  --detect.project.name="My Application" \
  --detect.project.version.name="1.0.0"

# Scan specific source directory
bash detect.sh \
  --blackduck.url=https://blackduck.example.com \
  --blackduck.api.token=$BLACK_DUCK_TOKEN \
  --detect.source.path=/path/to/source \
  --detect.project.name="My App" \
  --detect.project.version.name=$BUILD_NUMBER

# Fail on policy violations
bash detect.sh \
  --blackduck.url=https://blackduck.example.com \
  --blackduck.api.token=$BLACK_DUCK_TOKEN \
  --detect.project.name="My App" \
  --detect.policy.check.fail.on.severities=MAJOR,CRITICAL,BLOCKER
```

### Key Detect Options

```bash
# Specify which detectors to run
--detect.tools=DETECTOR,BINARY_SCAN,SIGNATURE_SCAN,IMPACT_ANALYSIS

# Exclude directories
--detect.excluded.directories=build,target,node_modules,.git

# Specify signature scan targets (large files)
--detect.blackduck.signature.scanner.paths=/path/to/scan

# Risk report output
--detect.risk.report.pdf=true

# Notices report (attribution/license text for distribution)
--detect.notices.report=true

# Snippet matching (find OSS code copied into your source)
--detect.blackduck.signature.scanner.snippet.matching=SNIPPET_MATCHING
```

---

## Binary Analysis (BDBA)

Black Duck Binary Analysis (BDBA) analyzes compiled binaries to identify open-source components — without requiring source code or package manager metadata.

### Supported Binary Formats

| Format | Description |
|---|---|
| ELF | Linux executables and shared libraries (.so) |
| PE | Windows executables (.exe, .dll) |
| Mach-O | macOS executables and frameworks |
| APK | Android application packages |
| IPA | iOS application archives |
| JAR/WAR/EAR | Java archives |
| ZIP/TAR/GZ | Archives (recursively analyzed) |
| Docker/OCI | Container images |
| RPM/DEB | Linux packages |
| MSI/NSIS | Windows installers |
| Firmware images | Embedded systems (YAFFS, SquashFS, JFFS2) |

### BDBA Analysis Techniques

**String analysis:** Extracts version strings, copyright notices, license text embedded in binary.

**Symbol matching:** Matches function/variable names against known open-source libraries.

**Byte-level matching:** Compares binary segments against a database of known library byte patterns.

**File hash matching:** Exact file matches against Black Duck KnowledgeBase.

**Recursive extraction:** Unpacks embedded archives, containers, and installers to analyze contents.

### BDBA via Black Duck Detect

```bash
# Enable binary scan in Detect
bash detect.sh \
  --blackduck.url=https://blackduck.example.com \
  --blackduck.api.token=$BLACK_DUCK_TOKEN \
  --detect.tools=BINARY_SCAN \
  --detect.binary.scan.file.path=/path/to/my-app.jar \
  --detect.project.name="My App"

# Scan a directory of binaries
bash detect.sh \
  --blackduck.url=https://blackduck.example.com \
  --blackduck.api.token=$BLACK_DUCK_TOKEN \
  --detect.tools=BINARY_SCAN \
  --detect.binary.scan.file.path=/path/to/binaries/
```

### BDBA Standalone

BDBA can run as an on-premise appliance or SaaS for binary analysis without the full Black Duck Hub:

```bash
# BDBA REST API
curl -X POST https://bdba.example.com/api/v1/groups/{group_id}/upload/ \
  -H "Authorization: Token $BDBA_TOKEN" \
  -F "file=@my-firmware.bin"

# Check analysis status
curl https://bdba.example.com/api/v1/products/{product_id}/ \
  -H "Authorization: Token $BDBA_TOKEN"
```

---

## SOUP Lists (Medical Device Compliance)

SOUP (Software of Unknown Provenance) documentation is required by:
- **IEC 62304:** Medical device software standard (FDA-regulated)
- **ISO 14971:** Risk management for medical devices
- **FDA guidance:** Cybersecurity in medical devices (2023)

### What SOUP Documentation Requires

For each third-party software component (including open-source):
1. **Component identification:** Name, version, vendor
2. **License:** License type, full text (attribution)
3. **Functionality:** What the component does in your product
4. **Anomaly list:** Known bugs and CVEs, your assessment of risk
5. **Configuration:** How it is configured in your system
6. **Testing:** Evidence of suitability testing

### Black Duck SOUP Report Generation

```bash
# Generate SOUP report
bash detect.sh \
  --blackduck.url=https://blackduck.example.com \
  --blackduck.api.token=$BLACK_DUCK_TOKEN \
  --detect.project.name="Medical Device Software" \
  --detect.project.version.name="1.0.0" \
  --detect.notices.report=true \
  --detect.risk.report.pdf=true
# notices report: license text for attribution; risk report: CVEs
```

The combination of notices report + risk report provides:
- Complete component inventory (SOUP list)
- Full license texts (for attribution requirements)
- Known vulnerabilities per component (anomaly list foundation)

### FDA Cybersecurity Requirements (2023)

The FDA's 2023 guidance "Cybersecurity in Medical Devices" requires:
- SBOM in industry-standard format (CycloneDX or SPDX)
- Vulnerability monitoring process
- Coordinated vulnerability disclosure policy
- Post-market cybersecurity management

Black Duck generates CycloneDX and SPDX SBOMs directly from scan results.

---

## Export Control Compliance

Black Duck helps with export control classification:

**EAR (Export Administration Regulations) — cryptography:**
- Identifies components with cryptography (AES, RSA, TLS libraries)
- Flags potential EAR 5E002 classification triggers
- Report: "Encryption Report" — lists all components with cryptographic functionality

**ECCN (Export Control Classification Number) analysis:**
Used for determining whether software needs export license or is eligible for License Exception ENC.

```bash
# Generate encryption report
bash detect.sh \
  --blackduck.url=https://blackduck.example.com \
  --blackduck.api.token=$BLACK_DUCK_TOKEN \
  --detect.project.name="My App" \
  --blackduck.offline.mode=false

# Then via Black Duck API:
curl "https://blackduck.example.com/api/projects/{id}/versions/{versionId}/reports" \
  -X POST \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"reportType":"VERSION","reportFormat":"CSV"}'
```

---

## License Compliance

### Black Duck KnowledgeBase

Black Duck maintains a proprietary KnowledgeBase with:
- 1,500+ open source forges indexed
- 3.5M+ open source projects
- Millisecond matching against billions of file fingerprints
- License detection from file content, not just metadata

### Policy Engine

Define approval/rejection policies per license type:

**In Black Duck Hub:**
Policy Management → Policy Rules → Add Rule

```
Rule: Reject GPL Components
  Component Usage: Uses/dynamically links to
  License: GPL-2.0, GPL-3.0, AGPL-3.0
  Action: BLOCK

Rule: Review LGPL Components
  License: LGPL-2.0, LGPL-2.1, LGPL-3.0
  Action: FORCE REVIEW
  
Rule: Block High CVEs
  Vulnerability Severity: HIGH, CRITICAL
  Vulnerability Status: NOT_REMEDIATED
  Action: BLOCK
```

### License Conflict Detection

Black Duck detects when multiple components have licenses that conflict with each other — e.g., GPL-licensed component statically linked with proprietary code.

---

## CI/CD Integration

### Jenkins Pipeline

```groovy
stage('Black Duck Scan') {
  steps {
    script {
      def detectScript = "bash detect.sh"
      def detectArgs = [
        "--blackduck.url=${env.BLACK_DUCK_URL}",
        "--blackduck.api.token=${env.BLACK_DUCK_TOKEN}",
        "--detect.project.name=${env.JOB_NAME}",
        "--detect.project.version.name=${env.BUILD_NUMBER}",
        "--detect.policy.check.fail.on.severities=MAJOR,CRITICAL",
        "--detect.notices.report=true"
      ]
      sh "${detectScript} ${detectArgs.join(' ')}"
    }
  }
}
```

### GitHub Actions

```yaml
- name: Black Duck Detect
  run: |
    bash <(curl -s -L https://detect.blackduck.com/detect12.sh) \
      --blackduck.url=${{ vars.BLACK_DUCK_URL }} \
      --blackduck.api.token=${{ secrets.BLACK_DUCK_TOKEN }} \
      --detect.project.name=${{ github.repository }} \
      --detect.project.version.name=${{ github.ref_name }} \
      --detect.policy.check.fail.on.severities=MAJOR,CRITICAL
```

### Black Duck Security Scan (GitHub Action)

The `blackduck-inc/black-duck-security-scan` action runs Black Duck SCA (and other Black Duck products). It replaces the Synopsys-branded action.

```yaml
- name: Black Duck SCA
  uses: blackduck-inc/black-duck-security-scan@v2   # pin to a full commit SHA in production
  with:
    blackducksca_url: ${{ vars.BLACKDUCKSCA_URL }}
    blackducksca_token: ${{ secrets.BLACKDUCKSCA_TOKEN }}
    blackducksca_scan_full: true
    blackducksca_fixpr_enabled: true
    blackducksca_scan_failure_severities: 'CRITICAL,MAJOR'
```

---

## Snippet Analysis

Snippet matching detects open-source code that has been copied/pasted directly into your proprietary code — even if you don't use it as a dependency.

**Use cases:**
- Developer copied utility function from Stack Overflow / GitHub
- Legacy code integrated by copy-paste rather than dependency
- Vendored (bundled) open-source code with modifications

**Enable in Detect:**
```bash
bash detect.sh \
  --blackduck.url=https://blackduck.example.com \
  --blackduck.api.token=$BLACK_DUCK_TOKEN \
  --detect.tools=SIGNATURE_SCAN \
  --detect.blackduck.signature.scanner.snippet.matching=SNIPPET_MATCHING \
  --detect.source.path=/path/to/source
```

**Note:** Snippet scanning is slower and generates more findings. Enable only when thorough license compliance is required (IPO, acquisition, regulated industries).

---

## Common Issues

**Detect not finding dependencies:**
- Check `--detect.excluded.directories` is not too broad
- For Java: ensure Maven/Gradle build was run before scan (needs resolved dependency tree)
- Check Detect logs: `--logging.level.detect=DEBUG`

**BDBA analysis incomplete:**
- Large binary files: check BDBA file size limits (default 2GB)
- Encrypted or obfuscated binaries: BDBA may have limited visibility
- Firmware images: ensure BDBA appliance has correct filesystem extractors installed

**Policy check not blocking build:**
- Verify `--detect.policy.check.fail.on.severities` includes the relevant levels
- Check that policies are defined in the Black Duck Hub project being scanned
- Verify the service account token has permission to read policies

**SOUP report missing components:**
- Run full signature scan alongside package manager detection
- Enable snippet matching for comprehensive detection
- Manually review "ignored" components in the Hub UI — policy may be filtering them

---

## Official Vendor Sources
Cite and fetch only these domains for Black Duck; anything else needs owner vetting.
- Vendor: Black Duck Software
- Domains: `docs.blackduck.com`, `blackduck.com`, `news.blackduck.com`, `github.com/blackducksoftware`, `github.com/blackduck-inc`
- Key pages: https://docs.blackduck.com/r/blackduck/2024.10/black-duck-documentation/configuring-secrets-encryption-in-black-duck.html, https://docs.blackduck.com/r/blackduck/latest/black-duck-documentation/network-requirements.html, https://news.blackduck.com/2024-10-01-Introducing-Black-Duck-Software-The-Leader-in-Application-Security-Has-a-New-Name, https://github.com/blackducksoftware/detect, https://github.com/blackducksoftware/hub, https://github.com/blackduck-inc/black-duck-security-scan

## Post-Quantum Cryptography (PQC)

As of 2026-12, Black Duck identifies components that contain cryptography (see Export Control Compliance above): the Cryptography tab lists the algorithms per component version with key-length categories and weakness flags, and it must be enabled on the registration key [UNVERIFIED: read on a legacy Synopsys-hosted help page pending vetting]. No PQC/quantum-safe policy or CycloneDX CBOM export is mentioned in Black Duck's Cryptography help as of 2026-12-05.

- Always use the component-encryption data as the starting crypto inventory: it lists which components implement which algorithms (RSA, ECC, AES), which is the dependency half of a CBOM.
- Always add policy rules that flag crypto libraries below PQC-capable versions (OpenSSL < 3.5, JDK < 24, Go < 1.24, old BouncyCastle) so the upgrade path is tracked.
- Never treat an EAR/encryption report as a usage inventory: it says a component can do RSA, not that your app calls it. Pair with SAST (see the `appsec` skill).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

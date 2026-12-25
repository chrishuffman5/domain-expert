---
name: zap
description: "Expert agent for OWASP ZAP open-source DAST. Covers active/passive scanning, spidering (traditional+AJAX), authentication handling, API scanning (OpenAPI/GraphQL/SOAP), automation framework (YAML), add-ons, headless/Docker mode, and GitHub Actions integration. WHEN: \"OWASP ZAP\", \"ZAP\", \"zaproxy\", \"zap-cli\", \"ZAP automation framework\", \"zap-full-scan\", \"zap-api-scan\", \"zap-baseline-scan\", \"ZAP HUD\", \"zap docker\"."
license: MIT
---

# OWASP ZAP

This skill covers ZAP (Zed Attack Proxy), an open-source web security scanner now branded "ZAP by Checkmarx". It is still widely called OWASP ZAP, but it left OWASP in 2023. Checkmarx has partnered with the project since September 2024 and employs three core team members full time. ZAP remains Apache 2.0.

**Current release (as of December 2026):** ZAP 2.17.1 (November 29, 2026), a security release that updates the JRE bundled on macOS (CVE-2026-114938) and is the first with signed Windows and macOS packages. Windows and Linux need Java 17 or later; patch that Java runtime too. The HUD is no longer under active development. The Client Spider is now the recommended crawler for modern apps.

## How to Approach Tasks

1. **Identify the mode:**
   - **Headless/automated** -- Docker, CI/CD, GitHub Actions (most common for DevSecOps)
   - **Desktop GUI** -- Interactive testing, exploration, manual intercepting proxy
   - **Daemon mode** -- API-driven automation from external scripts
2. **Identify the scan type:**
   - **Baseline scan** -- Passive scan only (safe for production, no active attacks)
   - **Full scan** -- Active + passive (for test environments only)
   - **API scan** -- Schema-driven API testing (OpenAPI, GraphQL, SOAP)
3. **Identify authentication requirements** -- Most meaningful scans require authentication.

## ZAP Core Concepts

### Scan Types

**Baseline scan (`zap-baseline.py`):**
- Passive scanning only — no attack payloads sent
- Analyzes responses for issues visible without modification
- Detects: missing security headers, cookie flags, information disclosure, TLS issues
- Safe to run against production (read-only behavior)
- Fast: 1-5 minutes depending on application size

**Full scan (`zap-full-scan.py`):**
- Active + passive scanning
- Sends attack payloads (SQL injection, XSS, etc.)
- Requires authorized test environment (NOT production)
- Duration: 15 min - 4 hours depending on application size and rules

**API scan (`zap-api-scan.py`):**
- Schema-driven: import OpenAPI/Swagger, GraphQL introspection, or WSDL
- Tests all API endpoints and parameters defined in the schema
- Combines active scan with schema-aware testing
- Best coverage for API-centric applications

### Spiders

**Traditional Spider:**
- Follows HTML links, form actions
- Fast and lightweight
- Limited coverage for JavaScript-heavy applications

**Client Spider (recommended for JavaScript-heavy apps):**
- Drives a real browser with the ZAP browser extension and builds the Client Map
- Finds more and scales better than the AJAX Spider
- AF job `spiderClient`; packaged scans: `-j --client-spider`

**AJAX Spider:**
- Older Crawljax-based browser spider (AF job `spiderAjax`), still available but no longer recommended

Run the traditional spider as well; it often finds a different set of endpoints.

---

## Docker Usage (Recommended for CI/CD)

ZAP Docker images are the standard way to use ZAP in CI/CD pipelines:

```bash
# Pull latest stable image
docker pull ghcr.io/zaproxy/zaproxy:stable   # Docker Hub equivalent: zaproxy/zap-stable
# Other tags: weekly, nightly, bare (no packaged scan scripts).
# stable is rebuilt monthly with updated base image and add-ons.

# Baseline scan (passive only)
docker run --rm -v $(pwd):/zap/wrk ghcr.io/zaproxy/zaproxy:stable \
  zap-baseline.py \
  -t https://app.example.com \
  -r report.html \
  -J report.json \
  -I  # Do not return failure status (informational mode)

# Full scan (active)
docker run --rm -v $(pwd):/zap/wrk ghcr.io/zaproxy/zaproxy:stable \
  zap-full-scan.py \
  -t https://test.example.com \
  -r full-report.html \
  -J full-report.json

# API scan (OpenAPI)
docker run --rm -v $(pwd):/zap/wrk ghcr.io/zaproxy/zaproxy:stable \
  zap-api-scan.py \
  -t https://api.example.com/openapi.json \
  -f openapi \
  -r api-report.html
```

**Important flags:**
- `-t` Target URL
- `-r` HTML report output file
- `-J` JSON report output file
- `-x` XML report output file
- `-I` Informational (don't fail on alerts)
- `-l` Minimum level to show: PASS, IGNORE, INFO, WARN, FAIL
- `-j` Also run a browser-based spider (`--client-spider` or `--ajax-spider` to choose)
- `-c` Config file (rules configuration)
- `-z` Additional ZAP command line options
- `-d` Enable debug logging

---

## ZAP Automation Framework

The Automation Framework (AF) is the modern way to configure and run ZAP. It uses a YAML plan file to define the full scan workflow.

### Plan File Structure

```yaml
# zap-automation-plan.yaml
---
env:
  contexts:
    - name: "My Application"
      urls:
        - "https://app.example.com"
      includePaths:
        - "https://app.example.com.*"
      excludePaths:
        - "https://app.example.com/logout.*"
      authentication:
        method: "browser"      # recommended; heuristics find the login fields
        parameters:
          loginPageUrl: "https://app.example.com/login"
          loginPageWait: 5     # seconds after submitting
        verification:
          method: "response"
          loggedInRegex: "\\QWelcome\\E"
          loggedOutRegex: "\\QPlease login\\E"
          pollFrequency: 60
          pollUnits: requests
      users:
        - name: "test-user"
          credentials:
            username: "dast@example.com"
            password: "${DAST_PASSWORD}"
  parameters:
    failOnError: true
    failOnWarning: false
    progressToStdout: true

jobs:
  - type: passiveScan-config
    parameters:
      maxAlertsPerRule: 10
      scanOnlyInScope: true

  - type: spider
    parameters:
      context: "My Application"
      user: "test-user"
      maxDuration: 5       # minutes
      maxDepth: 10

  - type: spiderClient
    parameters:
      context: "My Application"
      user: "test-user"
      maxDuration: 5       # minutes

  - type: passiveScan-wait
    parameters:
      maxDuration: 5       # minutes

  - type: activeScan
    parameters:
      context: "My Application"
      user: "test-user"
      maxRuleDurationInMins: 5
      maxScanDurationInMins: 60
      policy: "Default Policy"

  - type: report
    parameters:
      template: traditional-html
      reportDir: "/zap/wrk"
      reportFile: "zap-report"
    risks:
      - high
      - medium
      - low
      - info
```

### Running the Automation Framework

```bash
# Local install, no GUI
zap.sh -cmd -autorun zap-automation-plan.yaml

# Docker
docker run --rm -v $(pwd):/zap/wrk ghcr.io/zaproxy/zaproxy:stable \
  zap.sh -cmd -autorun /zap/wrk/zap-automation-plan.yaml

# With environment variable substitution
DAST_PASSWORD=secret docker run --rm \
  -e DAST_PASSWORD \
  -v $(pwd):/zap/wrk \
  ghcr.io/zaproxy/zaproxy:stable \
  zap.sh -cmd -autorun /zap/wrk/zap-automation-plan.yaml
```

### Available Job Types

| Job Type | Purpose |
|---|---|
| `spider` | Traditional link-following spider |
| `spiderClient` | Client Spider (recommended for modern apps) |
| `spiderAjax` | AJAX Spider |
| `passiveScan-config` | Configure passive scan rules |
| `passiveScan-wait` | Wait for passive scanning to complete |
| `activeScan` | Run active vulnerability scan |
| `activeScan-config` | Configure the active scanner |
| `activeScan-policy` | Define an active scan policy |
| `openapi` / `graphql` / `soap` / `postman` | Import API definitions |
| `import` / `export` | Import or export messages and the Sites tree |
| `replacer`, `alertFilter` | Modify traffic; filter or re-rate alerts |
| `report` | Generate report |
| `requestor` | Send specific HTTP requests |
| `script` | Run ZAP scripts |
| `delay` | Wait for a time or condition |
| `exitStatus` | Set exit code from scan results |

The `addOns` job is deprecated and does nothing; use `-addoninstall` / `-addonupdate` on the command line. The framework exits 0 (clean), 1 (error) or 2 (warnings).

---

## Authentication Configuration

Methods in the Automation Framework: `manual`, `http`, `form`, `json`, `script`, `autodetect`, `browser`, `client`. Prefer `browser`; when its heuristics fail, record the login and use `client` script authentication. The Authentication Helper add-on also offers OAuth2 authentication and AI-assisted login discovery (needs the LLM Support add-on; page text is sent to the LLM provider). Avoid hand-building request-level authentication unless you must.

### Form-Based Authentication

```yaml
authentication:
  method: "form"
  parameters:
    loginPageUrl: "https://app.example.com/login"
    loginRequestUrl: "https://app.example.com/login"
    loginRequestBody: "email={%username%}&password={%password%}"
  verification:
    method: "response"
    loggedInRegex: "\\QDashboard\\E"
    loggedOutRegex: "\\QSign In\\E"
```

### Bearer Token (Header Injection)

For a token you already hold, set environment variables on the ZAP process (not in the plan's `env` section) and use `manual` authentication:

```bash
export ZAP_AUTH_HEADER_VALUE="Bearer $API_TOKEN"   # header defaults to Authorization
export ZAP_AUTH_HEADER_SITE="api.example.com"      # limit which sites receive it
```

With Docker, pass both through with `-e`. For tokens that must be fetched dynamically, use `script` or OAuth2 authentication:

```yaml
authentication:
  method: "script"
  parameters:
    script: "/zap/wrk/oauth-auth.js"
    scriptEngine: "Graal.js"
```

### Session Management

```yaml
sessionManagement:
  method: "cookie"    # cookie | http | script | headers | autodetect
```

For token-based sessions, header session management avoids a custom script:

```yaml
sessionManagement:
  method: "headers"
  parameters:
    Authorization: "Bearer {%json:access_token%}"
```

---

## API Scanning

### OpenAPI / Swagger

```yaml
- type: openapi
  parameters:
    apiFile: "/zap/wrk/openapi.yaml"   # Local file
    # apiUrl: "https://api.example.com/openapi.json"  # or remote URL
    targetUrl: "https://api.example.com"
    context: "My API"
```

```bash
# Docker command
docker run --rm -v $(pwd):/zap/wrk ghcr.io/zaproxy/zaproxy:stable \
  zap-api-scan.py \
  -t https://api.example.com/v1/openapi.json \
  -f openapi \
  -r api-report.html \
  -z "-config replacer.full_list(0).description=auth \
       -config replacer.full_list(0).enabled=true \
       -config replacer.full_list(0).matchtype=REQ_HEADER \
       -config replacer.full_list(0).matchstr=Authorization \
       -config replacer.full_list(0).replacement=Bearer\ ${TOKEN}"
```

### GraphQL

```yaml
- type: graphql
  parameters:
    endpoint: "https://api.example.com/graphql"
    schemaUrl: "https://api.example.com/graphql?sdl"
    # or schemaFile: "/zap/wrk/schema.graphql"
    maxArgsDepth: 5
    maxQueryDepth: 5
    queryGenEnabled: true
```

GraphQL ZAP testing covers:
- Introspection enabled (information disclosure)
- Mutation injection testing
- Deep query DoS probing
- Authorization on individual fields/types

---

## Alert Rules Configuration

Control which rules fire and at what severity.

### Rules Configuration File

```text
# rules-config.tsv: rule ID <TAB> IGNORE|INFO|WARN|FAIL <TAB> description
10016	IGNORE	(Web Browser XSS Protection Not Enabled)
10021	WARN	(X-Content-Type-Options Header Missing)
10038	FAIL	(Content Security Policy Header Not Set)
40018	FAIL	(SQL Injection)
```

Columns must be tab separated. Generate a full default file with `-g gen.conf`, and reference it with `-c rules-config.tsv`. Thresholds and strengths are set in an Automation Framework plan, not in this file.

### Common Rules by ID

| ID | Rule Name | Type |
|---|---|---|
| 10016 | Web Browser XSS Protection | Passive |
| 10021 | X-Content-Type-Options | Passive |
| 10038 | Content Security Policy | Passive |
| 10020 | Anti-clickjacking Header | Passive |
| 10054 | Cookie with SameSite Attribute | Passive |
| 10096 | Timestamp Disclosure | Passive |
| 40012 | Cross Site Scripting (Reflected) | Active |
| 40014 | Cross Site Scripting (Persistent) | Active |
| 40018 | SQL Injection | Active |
| 40019 | SQL Injection (MySQL) | Active |
| 90019 | Server Side Code Injection | Active |
| 90020 | Remote OS Command Injection | Active |
| 20019 | External Redirect | Active |
| 30001 | Buffer Overflow | Active |

---

## GitHub Actions Integration

Official ZAP GitHub Actions exist for baseline, full, API, and authenticated (Automation Framework) scans, plus a pattern for uploading SARIF results to the GitHub Security tab. See `references/github-actions.md` for full workflow YAML for each.

---

## Add-ons (Marketplace)

ZAP's functionality is extended via add-ons. Manage via Tools → Marketplace.

| Add-on | Purpose |
|---|---|
| Active Scan Rules | Core active scan rules (required) |
| Passive Scan Rules | Core passive scan rules (required) |
| AJAX Spider | Older browser spider (superseded by the Client Spider) |
| OpenAPI Support | OpenAPI/Swagger import |
| GraphQL Support | GraphQL schema import and testing |
| DOM XSS Active Scan Rule | DOM-based XSS detection |
| Fuzzer | Advanced fuzzing with payload lists |
| Retire.js | Vulnerable JavaScript library detection |
| SOAP Support | WSDL import for SOAP services |
| Technology Detection | Fingerprint web technologies |
| Selenium Integration | Browser automation |
| Client Side Integration | Client Spider and Client Map |
| Authentication Helper | Browser, client script, OAuth2 and AI-assisted authentication |
| LLM Support / MCP Integration | Connect LLM providers; expose or import MCP servers |
| OWASP PTK | SAST, IAST and DAST rules run in the browser |

---

## ZAP API (Daemon Mode)

ZAP can run as a daemon with an HTTP API for programmatic control:

```bash
# Start ZAP as daemon
zap.sh -daemon -host 127.0.0.1 -port 8090 -config api.addrs.addr.name=127.0.0.1 -config api.addrs.addr.enabled=true

# Use API via Python client
pip install zaproxy   # python-owasp-zap-v2.4 was renamed

python3 << 'EOF'
import time
from zapv2 import ZAPv2
zap = ZAPv2(apikey='your-api-key', proxies={'http': 'http://127.0.0.1:8090', 'https': 'http://127.0.0.1:8090'})

# Spider
scan_id = zap.spider.scan('https://app.example.com')
while int(zap.spider.status(scan_id)) < 100:
    time.sleep(5)

# Active scan
scan_id = zap.ascan.scan('https://app.example.com')
while int(zap.ascan.status(scan_id)) < 100:
    time.sleep(10)

# Get alerts
alerts = zap.core.alerts(baseurl='https://app.example.com')
for alert in alerts:
    print(f"{alert['risk']}: {alert['name']} - {alert['url']}")
EOF
```

---

## Common Issues

**Authentication failing in automated scan:**
- Use ZAP GUI first to manually verify the login sequence works
- Check `loggedInRegex` pattern — test with regex tester before using in config
- Add `loginPageWait` time if the login page loads slowly
- CSRF tokens: use script-based auth to extract token from login page before submitting

**Browser-based spider not working in Docker:**
- Use `ghcr.io/zaproxy/zaproxy:stable` (ships Firefox); `bare` does not include what browser add-ons need
- Browser add-ons default to headless Firefox (`browserId: firefox-headless`)

**Active scan taking too long:**
- Set `maxScanDurationInMins` to limit total scan time
- Set `maxRuleDurationInMins` to limit per-rule time
- Use an `activeScan-policy` job (or `policyDefinition`) to enable only the highest-value rules for PR scans
- Reduce spider depth (`maxDepth`)

**Too many alerts from false positives:**
- Create a `rules.tsv` file to IGNORE noisy rules
- Tune per-rule threshold (WARN vs. FAIL vs. IGNORE)
- Check if alerts are from out-of-scope URLs — configure scope more tightly

## Official Vendor Sources
Cite and fetch only these domains for ZAP; anything else needs owner vetting.
- Vendor: ZAP project (Checkmarx)
- Domains: `www.zaproxy.org`, `github.com/zaproxy`, `checkmarx.com`, `docs.checkmarx.com`
- Key pages: https://www.zaproxy.org/docs/desktop/addons/network/options/servercertificates/ , https://www.zaproxy.org/blog/2026-03-19-introducing-deepviolet/ , https://www.zaproxy.org/blog/2026-11-29-zap-2-17-1/ , https://www.zaproxy.org/blog/2026-07-06-client-spider-now-recommended/ , https://www.zaproxy.org/docs/docker/about/

## Post-Quantum Cryptography (PQC)

As of 2026-12, no ZAP documentation for reporting the negotiated TLS key-exchange group or PQC was found (search 2026-12-04). ZAP's own outbound TLS uses the Java runtime it runs on; hybrid ML-KEM in JDK TLS is on by default in JDK 27+ and 25.0.5+ (JEP 527), so on an older JDK ZAP cannot negotiate or observe ML-KEM.

- Always verify PQC with a dedicated probe: `openssl s_client -connect host:443 -groups X25519MLKEM768` (OpenSSL 3.5+) or a current testssl.sh release.
- Never treat ZAP TLS-related passive alerts as PQC evidence; they cover headers and cleartext, not key exchange. See the `dast` and `appsec` skills.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these for deep knowledge on specific topics:

- `references/encryption.md` — Root CA and session storage, MITM transport legs, PQ status, actions and sources.
- `references/github-actions.md` — Full GitHub Actions workflow YAML for baseline, full, API, and authenticated ZAP scans, plus SARIF upload to the GitHub Security tab.

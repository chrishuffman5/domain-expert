---
name: burp-suite
description: "Expert agent for Burp Suite Professional, Community, and Burp Suite DAST (formerly Enterprise Edition). Covers proxy interception, Scanner, Intruder, Repeater, BApp extensions, BCheck custom checks, Bambda filters, REST API, and CI/CD DAST automation. WHEN: \"Burp Suite\", \"Burp Pro\", \"Burp Enterprise\", \"BApp Store\", \"BCheck\", \"Bambda\", \"Intruder\", \"Repeater\", \"Burp proxy\", \"Burp scanner\", \"Burp DAST\", \"burp collaborator\"."
license: MIT
---

# Burp Suite

This skill covers Burp Suite across all editions: Community (free), Professional (manual pen testing), and Burp Suite DAST (automated scanning; named Enterprise Edition until 2025). It covers the full toolset: Proxy, Scanner, Intruder, Repeater, Comparer, Sequencer, BApp extensions, BCheck, and Bambda.

**Current releases (as of December 2026):** Professional / Community 2026.12.4; Burp Suite DAST 2026.12.x. Burp AI adds AI features to Professional, metered with AI credits, and extensions can use AI too. Check https://portswigger.net/burp/releases before quoting a version.

## How to Approach Tasks

1. **Identify the edition:**
   - **Community:** Free, limited Scanner, manual tools available
   - **Professional:** Full manual testing toolkit, active Scanner, BApp Store
   - **DAST (formerly Enterprise):** Automated CI/CD DAST, scheduled scans, centralized management
2. **Identify the task type:**
   - **Manual testing:** Proxy setup, Repeater, Intruder, manual exploration
   - **Automated scanning:** Scanner configuration, CI/CD integration
   - **Extension development:** BCheck custom checks, BApp authoring
   - **Architecture/internals:** Load `references/architecture.md`
3. **Consider the target:** Web app, API (REST/GraphQL/gRPC), mobile app backend.

## Burp Suite Professional — Manual Testing

### Proxy Setup

Burp Proxy intercepts all HTTP/S traffic between browser and application.

**Initial setup:**
1. Launch Burp Suite → Proxy → Proxy Settings
2. Default listener: `127.0.0.1:8080`
3. Configure browser to use `127.0.0.1:8080` as HTTP/S proxy
4. Install Burp CA certificate (navigate to `http://burp` while proxying to download)
5. Import CA cert into browser/OS certificate store

**Upstream proxy (corporate networks):**
Settings → Network → Connections → Upstream Proxy → Add rule for `*`

**Automatic scope management:**
```
Target → Scope → Use advanced scope control
Add: https://app.example.com    # Include
Add: https://cdn.example.com   # Exclude
```

**Proxy intercept:**
- Intercept On: inspect/modify individual requests before they reach server
- Intercept Off: traffic flows through transparently to HTTP history
- Forward/Drop individual requests
- Right-click → Send to Repeater/Intruder/Scanner/Comparer

### Scanner

The Scanner (Professional and DAST) performs active vulnerability detection.

**Scan types:**

| Type | Description | Use |
|---|---|---|
| Passive scan | Analyze existing traffic, no new requests | Continuous background analysis |
| Active scan | Send attack payloads | Explicit scan initiation |
| Crawl | Discover application content | Before active scan |
| Audit | Vulnerability testing only | Against pre-crawled scope |

**Starting a scan:**
```
Dashboard → New Scan
  Type: Crawl and Audit (or Audit only if site already mapped)
  URLs: https://app.example.com
  Scope: Include only https://app.example.com
  Crawl settings: Max links to follow, login sequence
  Audit settings: Issue types to check, insertion points
```

**Audit issue types:** Configure what Burp Scanner checks:
- SQL injection (all DB types)
- Cross-site scripting (reflected, stored, DOM)
- OS command injection
- Path traversal
- XML injection / XXE
- SSRF
- CSRF
- Clickjacking
- Information disclosure
- TLS/SSL issues

**Scan configuration profiles:**
Built-in profiles:
- `Crawl strategy - fastest` — Quick coverage
- `Crawl strategy - most complete` — Maximum coverage
- `Audit checks - all issues` — Full vulnerability testing
- `Audit checks - critical issues only` — Fast, high-severity only
- `Minimize false positives` — Conservative, less noise

Save custom scan configurations for repeatable use across projects.

### Repeater

Manual request editor for precise testing.

**Workflow:**
1. Capture request in Proxy history
2. Right-click → Send to Repeater (Ctrl+R)
3. Modify request parameters, headers, body
4. Send (Ctrl+Enter) and analyze response
5. Use history (◄►) to compare responses

**Key techniques:**
- Manually test injection points (change one parameter at a time)
- Test authorization by swapping session tokens
- Test IDOR by incrementing/changing resource IDs
- Observe timing differences (blind injection, SSRF confirmation)
- Use Render tab to visualize HTML responses

**Repeater groups:** Organize related requests into tabs with color coding. Useful for multi-step workflows.

### Intruder

Automated payload delivery for fuzzing, brute forcing, and enumeration.

**Attack types:**

| Type | Description | Use Case |
|---|---|---|
| Sniper | One payload position, one list | Simple parameter fuzzing |
| Battering Ram | Same payload to all positions | Username = password |
| Pitchfork | Parallel iteration of multiple lists | Username/password pairs |
| Cluster Bomb | Cartesian product of lists | Enumerate combinations |

**Payload types:**
- Simple list (upload wordlist)
- Character sets (brute force)
- Numbers (sequential IDs)
- Dates
- Usernames/passwords (built-in lists)
- Null payloads (repeat request N times)
- Extension-generated (custom generators)

**Practical Intruder workflow:**
```
1. Send request to Intruder
2. Clear § markers (Clear §)
3. Add payload positions around target parameter(s) (Add §)
4. Select attack type
5. Load/define payloads
6. Configure grep-match to identify interesting responses
7. Start attack
8. Sort by Status code, Length, or Grep match to find anomalies
```

**Note:** Intruder is rate-limited in Community edition. Turbo Intruder BApp provides unlimited speed.

### Sequencer

Analyzes randomness/entropy of tokens (session IDs, CSRF tokens, password reset links).

**Workflow:**
1. Capture a request that generates a token
2. Right-click → Send to Sequencer
3. Mark the token in response → Start live capture
4. Capture 100+ samples (200+ for reliable results)
5. Analyze → View results

**Interpreting results:**
- Effective key space: should be >64 bits for session tokens
- FIPS test results: each randomness test (frequency, runs, FFT, etc.) should pass
- Character distribution: should be uniform
- Predictable patterns: date-based, incrementing sequences

### Comparer

Side-by-side diff of requests or responses.

**Use cases:**
- Compare authenticated vs. unauthenticated responses
- Compare responses with/without a specific payload
- Compare different user role responses (BOLA testing)
- Identify subtle changes in error messages

### BApp Store (Extensions)

Extensions that add functionality to Burp Suite. Install from Extensions → BApp Store.

**Security testing essentials:**

| Extension | Purpose |
|---|---|
| Active Scan++ | Additional active scan checks |
| Param Miner | Discover hidden parameters |
| Autorize | Automated authorization testing (IDOR detection) |
| Turbo Intruder | High-speed, scriptable Intruder replacement |
| Logger++ | Enhanced logging and filtering |
| JSON Web Tokens (JWT Editor) | JWT decoding, modification, and attacks |
| HTTP Mock Service | Mock external services during testing |
| InQL | GraphQL introspection and scanning |
| Retire.js | Identify outdated JavaScript libraries |
| GAP | Gather, Analyze, and Parse — enumerate attack surface |
| Hackvertor | Encoding/decoding transformations |
| Collaborator Everywhere | Inject Burp Collaborator into all requests |

**BApp development:** Write new extensions in Java (or another JVM language) against the Montoya API. The legacy Extender API (including Python via Jython and Ruby via JRuby) is for existing extensions only.

### BCheck (Custom Scan Checks)

BCheck is a scripting language for writing custom active and passive scan checks.

**BCheck syntax:**

```
# Check for debug endpoint exposure
metadata:
    language: v2-beta
    name: "Debug endpoint check"
    description: "Detects exposed /debug and /console endpoints"
    author: "Security Team"
    tags: "debug", "information disclosure"

given host then
    send request called check:
        method: "GET"
        path: "/debug"
    
    if {check.response.status_code} is "200" then
        report issue:
            severity: high
            confidence: tentative
            detail: "Debug endpoint is accessible at /debug"
            remediation: "Restrict access to debug endpoints in production"
    end if
end
```

**BCheck capabilities:**
- Make arbitrary HTTP requests
- Reference original request/response
- String matching, regex matching in responses
- Multi-step checks (send request A, use its response in request B)
- Parametric checks (vary payloads)

**Running BCheck:**
Import them as custom scan checks in the Extensions tool (Professional), or upload them to Burp Suite DAST, then include them in the scan.
See https://github.com/PortSwigger/BChecks for examples.

### Bambdas (Java Snippets)

Bambdas are Java snippets that run inside Burp tools:
- Table filters (HTTP history and other tables; also works in Community)
- Custom table columns, Repeater custom actions
- Match and replace rules
- Custom scan checks written in Java (Professional)

Examples: https://github.com/PortSwigger/bambdas

**Example Bambda — filter requests with JSON body containing "password":**
```java
// HTTP history filter
if (!requestResponse.request().hasHeader("Content-Type")) return false;
var contentType = requestResponse.request().headerValue("Content-Type");
if (!contentType.contains("application/json")) return false;
var body = requestResponse.request().bodyToString();
return body.contains("password");
```

**Example — surface IDOR candidates:**
```java
// Table filter: show requests with a numeric ID in the path
var path = requestResponse.request().path();
return path.matches(".*/api/users/\\d+.*");
```

---

## Burp Suite DAST — Automated Scanning

Burp Suite DAST (formerly Burp Suite Enterprise Edition) is the server product for scheduled and CI/CD-triggered scanning, available self-hosted or cloud-hosted.

### Scan Scheduling

- **On-demand:** UI or API
- **Scheduled:** recurring scans of registered sites
- **CI/CD:** either trigger a scan on the DAST server, or run a CI-driven scan in a container inside the pipeline

### API

Burp Suite DAST exposes a REST API and a GraphQL API. Take endpoint paths and payloads from the documentation served for your instance and version rather than from memory:
- https://portswigger.net/burp/documentation/dast/user-guide/api-documentation/rest
- https://portswigger.net/burp/extensibility/dast/graphql-api/queries.html

### CI-Driven Scans (Container)

The CI-driven scan image is `public.ecr.aws/portswigger/enterprise-scan-container`, tagged by release (for example `2026.12.2`; pin the tag). Configure it with a `burp_config.yml` file and environment variables as described in:
- https://portswigger.net/burp/documentation/dast/user-guide/ci-cd/ci-driven-scans/getting-started
- https://portswigger.net/burp/documentation/dast/user-guide/ci-cd/ci-driven-scans/create-config

CI-driven scans can also run without a DAST dashboard.

**Dastardly** is PortSwigger's free, limited CI scanner (`PortSwigger/dastardly-github-action`, image `public.ecr.aws/portswigger/dastardly`). Its newest numbered image tags date from 2025, so check its support status before adopting it.

---

## Official Vendor Sources
Cite and fetch only these domains for Burp Suite; anything else needs owner vetting.
- Vendor: PortSwigger
- Domains: `portswigger.net`, `github.com/PortSwigger`
- Key pages: https://portswigger.net/burp/documentation/desktop/settings/network/tls, https://portswigger.net/burp/documentation/dast/setup/self-hosted/standard/standard-install-prerequisites, https://portswigger.net/burp/releases, https://portswigger.net/blog/meet-burp-suite-dast-a-clearer-name-for-the-industrys-leading-dast-solution, https://portswigger.net/burp/documentation/ai-features

## Post-Quantum Cryptography (PQC)

As of 2026-12, PortSwigger documents no PQC support or TLS key-exchange group reporting for Burp Suite (search 2026-12-04). Burp terminates and re-originates TLS with its bundled Java runtime, so traffic seen through Burp reflects Burp's handshake, not the browser's; hybrid ML-KEM in JDK TLS is on by default in JDK 27+ and 25.0.5+ (JEP 527).

- Always measure PQC outside the proxy: `openssl s_client -connect host:443 -groups X25519MLKEM768` (OpenSSL 3.5+) or a current testssl.sh release against the target.
- Never conclude a server lacks PQC because Burp's upstream connection is classical; Burp's client may not offer ML-KEM. See the `dast` and `appsec` skills.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/encryption.md` — Project-file and DAST database at-rest gaps, upstream TLS settings (Java runtime), DAST front-end TLS, PQ status, actions and sources.
- `references/architecture.md` — Burp Suite internals: proxy engine, scanner architecture, Intruder mechanics, extension API, DAST server architecture, Collaborator server, BCheck runtime

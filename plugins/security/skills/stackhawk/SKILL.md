---
name: stackhawk
description: "Expert agent for StackHawk CI/CD-native DAST. Covers stackhawk.yml configuration, HawkScan Docker runner, authenticated scanning, API scanning, GitHub/GitLab/Jenkins/CircleCI integration, and developer-focused DAST workflows. WHEN: \"StackHawk\", \"HawkScan\", \"stackhawk.yml\", \"hawkscan\", \"StackHawk DAST\", \"hawk scan\", \"stackhawk API scan\"."
license: MIT
---

# StackHawk

This skill covers StackHawk, a developer-centric DAST platform built on OWASP ZAP. StackHawk is designed specifically for CI/CD integration, with a configuration-as-code approach (`stackhawk.yml`) and a developer-friendly experience for finding and fixing API and web application vulnerabilities.

**Current release (as of December 2026):** HawkScan 6.7.21 (`stackhawk/hawkscan` image and `hawk` CLI). Since 6.0 the CLI is a self-contained binary (no separate Java). The GitHub Action is `stackhawk/hawkscan-action@v3.2.0`.

## How to Approach Tasks

1. **Identify the task:** Configuration, CI/CD integration, authentication setup, API scanning, results triage.
2. **Identify the application type:** REST API, web application, GraphQL API.
3. **Understand the environment:** Where will the scan run? (local dev, CI/CD, staging).

## StackHawk Overview

StackHawk wraps OWASP ZAP in a developer-optimized experience:

- **Configuration as code:** All scan settings in `stackhawk.yml` committed to the repository
- **CLI or Docker:** run the `hawk` CLI or the `stackhawk/hawkscan` container
- **API-first:** Strong OpenAPI/Swagger support built in
- **Developer feedback:** Results delivered in the StackHawk platform with contextual fix guidance
- **CI/CD native:** First-class integrations for GitHub Actions, GitLab CI, Jenkins, CircleCI, Bitbucket

---

## stackhawk.yml Configuration

The `stackhawk.yml` file is the core of StackHawk configuration. Check it into your repository.

### Minimal Configuration

```yaml
app:
  applicationId: ${APP_ID}     # From StackHawk platform (env var)
  env: Development
  host: http://localhost:8080   # Where your app is running during CI
```

### Full Configuration Reference

```yaml
app:
  applicationId: ${APP_ID}
  env: ${APP_ENV:Development}   # Environment name (Development, Staging, Production)
  host: http://localhost:8080

  # Authentication configuration
  authentication:
    loggedInIndicator: "LOGGED_IN"    # String in response when logged in
    loggedOutIndicator: "LOGGED_OUT"  # String in response when logged out
    
    usernamePassword:
      type: FORM                # FORM | JSON
      loginPath: /api/v1/login
      usernameField: username
      passwordField: password
      scanUsername: ${HAWK_USERNAME}
      scanPassword: ${HAWK_PASSWORD}
    cookieAuthorization:
      cookieNames: ["JSESSIONID"]
    testPath:                   # proves authentication worked
      path: /account
      success: ".*200.*"

  # API definition for better coverage
  openApiConf:
    filePath: openapi.yaml          # Local file
    # path: /openapi.json           # Or a path on the running app

  # Scope control
  includePaths:
    - /api/v1.*
    - /app/.*
  excludePaths:
    - /api/v1/logout.*
    - /api/v1/health
    - /api/v1/metrics

  antiCsrfParam: _csrf   # CSRF token parameter name if needed

hawk:
  # Scan configuration
  spider:
    base: true         # Use traditional spider
    ajax: false        # AJAX spider, e.g. ajaxBrowser: CHROME_HEADLESS
    maxDurationMinutes: 5
  failureThreshold: HIGH    # INFORMATIONAL | LOW | MEDIUM | HIGH | CRITICAL
                            # HawkScan exits 42 when findings meet this level
```

---

## Running HawkScan

### Locally

```bash
# Install the CLI
brew tap stackhawk/cli
brew install hawk
export API_KEY=<your StackHawk API key>
hawk scan stackhawk.yml

# Or run with Docker
docker run --tty --rm --network host \
  -v $(pwd):/hawk -e API_KEY -e APP_ID \
  stackhawk/hawkscan stackhawk.yml

# Overlay configuration files
hawk scan stackhawk.yml stackhawk-staging.yml
```

**Environment variables:**
- `API_KEY` — StackHawk platform API key (required by the CLI and container; store the secret under any name and map it to `API_KEY`)
- `APP_ID` — Application ID from StackHawk platform (can also be in stackhawk.yml)
- Any other variables referenced in `stackhawk.yml` via `${VAR_NAME}` syntax

### Scanning an API in CI/CD

Typical workflow: start app → wait for ready → run hawkscan → report results

```bash
# Start application
./start-app.sh &

# Wait for app to be ready
until curl -s http://localhost:8080/health | grep -q "UP"; do sleep 2; done

# Run HawkScan
docker run --rm \
  --network=host \
  -v $(pwd):/hawk \
  -e APP_ID=$APP_ID \
  -e API_KEY=$HAWK_API_KEY \
  stackhawk/hawkscan:latest
```

**Network mode:** Use `--network=host` when the app is running on the host (not in Docker). If app is in Docker, use the same Docker network.

---

## Authentication Methods

### Form-Based Login

```yaml
app:
  authentication:
    loggedInIndicator: "Welcome"
    loggedOutIndicator: "Sign In"
    usernamePassword:
      type: FORM
      loginPath: /login
      usernameField: email
      passwordField: password
      scanUsername: ${HAWK_USERNAME}
      scanPassword: ${HAWK_PASSWORD}
```

### Token Login (JSON to Bearer)

```yaml
app:
  authentication:
    usernamePassword:
      type: JSON
      loginPath: /api/v1/auth/token
      usernameField: username
      passwordField: password
      scanUsername: ${HAWK_USERNAME}
      scanPassword: ${HAWK_PASSWORD}
    tokenExtraction:
      type: TOKEN_PATH
      value: "token"            # field in the login response
    tokenAuthorization:
      type: HEADER
      value: Authorization
      tokenType: Bearer
    testPath:
      path: /api/v1/me
      success: ".*200.*"
    loggedInIndicator: "HTTP.*200.*"
    loggedOutIndicator: ".*Location:.*/login.*"
```

### Externally Obtained Token (OAuth 2.0 / OIDC)

Obtain the token in the pipeline and pass it in. Script-based authentication (Kotlin scripts under `hawkAddOn`) covers flows such as client credentials.

```yaml
app:
  authentication:
    external:
      type: TOKEN
      value: ${AUTH_TOKEN}
    tokenAuthorization:
      type: HEADER
      value: Authorization
      tokenType: Bearer
    testPath:
      path: /api/v1/me
      success: ".*200.*"
    loggedInIndicator: "HTTP.*200.*"
    loggedOutIndicator: ".*Location:.*/login.*"
```

### Cookie-Based Session

```yaml
app:
  authentication:
    loggedInIndicator: "Dashboard"
    loggedOutIndicator: "Login"
    usernamePassword:
      type: FORM
      loginPath: /login
      usernameField: username
      passwordField: password
      scanUsername: ${HAWK_USERNAME}
      scanPassword: ${HAWK_PASSWORD}
    cookieAuthorization:
      cookieNames: ["JSESSIONID"]
    testPath:
      path: /dashboard
      success: ".*200.*"
```

---

## API Scanning

StackHawk's strongest use case is API scanning with an OpenAPI definition.

### OpenAPI/Swagger

```yaml
app:
  host: http://localhost:8080
  openApiConf:
    filePath: docs/openapi.yaml    # or path: /openapi.json on the running app
    includedMethods: [POST, PUT]   # optional; includeAllMethods: true for all
    customVariables:               # realistic values for named parameters
      - field: username
        values: ["test-user"]
```

StackHawk reads the OpenAPI schema and:
1. Generates requests for all endpoints and methods defined in the schema
2. Injects test payloads into all parameters (path, query, header, body)
3. Tests each combination for injection vulnerabilities, auth bypass, etc.

### GraphQL

```yaml
app:
  graphQlConf:
    enabled: true
    schemaPath: /graphql           # confirm keys against the HawkScan configuration reference
```

### Fixing Schema Coverage Gaps

If your OpenAPI schema is incomplete:
```yaml
app:
  openApiConf:
    filePath: openapi.yaml
  # Add custom paths not in OpenAPI schema
  includePaths:
    - /api/v1/.*          # Regex pattern
  excludePaths:
    - /api/v1/admin/.*    # Don't scan admin endpoints in this scan profile
```

---

## CI/CD Integration

### GitHub Actions

```yaml
name: StackHawk DAST

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  hawkscan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7

      - name: Start Application
        run: docker-compose up -d
        
      - name: Wait for Application
        run: |
          until curl -sf http://localhost:8080/health; do sleep 2; done

      - name: Run HawkScan
        uses: stackhawk/hawkscan-action@v3.2.0   # pin to a full commit SHA in production
        with:
          apiKey: ${{ secrets.HAWK_API_KEY }}
        env:
          APP_ID: ${{ vars.HAWK_APP_ID }}
          HAWK_USERNAME: ${{ secrets.HAWK_USERNAME }}
          HAWK_PASSWORD: ${{ secrets.HAWK_PASSWORD }}
```

To upload findings to GitHub code scanning, pass `args: --sarif-ghas` (HawkScan 6.6.0+) and upload `stackhawk-ghas.sarif` with `github/codeql-action/upload-sarif`; the `codeScanningAlerts` input is deprecated.

### GitLab CI

```yaml
hawkscan:
  stage: dast
  image:
    name: stackhawk/hawkscan:latest
    entrypoint: [""]            # the image entrypoint is `hawk scan`
  services:
    - name: my-app:latest
      alias: app
  variables:
    API_KEY: $HAWK_API_KEY
    APP_ID: $HAWK_APP_ID
    APP_HOST: http://app:8080
  script:
    - hawk scan stackhawk.yml
```

### Jenkins

```groovy
stage('DAST - HawkScan') {
  environment {
    API_KEY = credentials('hawkscan-api-key')
  }
  steps {
    sh 'docker run --rm --network host -v "$PWD:/hawk" -e API_KEY stackhawk/hawkscan stackhawk.yml'
  }
}
```

### CircleCI

```yaml
jobs:
  hawkscan:
    machine:
      image: ubuntu-2404:current
    steps:
      - checkout
      - run:
          name: Run HawkScan
          command: docker run --rm --network host -v "$PWD:/hawk" -e API_KEY="$HAWK_API_KEY" stackhawk/hawkscan stackhawk.yml
```

---

## StackHawk Platform

### Results and Triage

After a scan, results appear in the StackHawk web platform at `app.stackhawk.com`:

- **Finding list:** All findings sorted by severity with request/response evidence
- **Trend view:** Finding count over time (catching regressions)
- **Fix guidance:** Contextual remediation advice with code examples
- **OWASP/CWE mapping:** Each finding mapped to standards
- **PR comments:** StackHawk can post finding summaries directly to GitHub PRs

### Application Management

- **Applications:** Each scanned system (tied to `applicationId`)
- **Environments:** Separate scan profiles per environment (Development, Staging)
- **API keys:** Per-team or per-user API keys for CI/CD access
- **Integrations:** GitHub, GitLab, Jira, Slack notifications

### Failure Thresholds

Control when HawkScan exits with a non-zero code (breaks the pipeline):

```yaml
hawk:
  failureThreshold: HIGH   # INFORMATIONAL | LOW | MEDIUM | HIGH | CRITICAL
```

This sets the minimum severity that breaks the build. `HIGH` means: fail if any High or Critical finding is new. Common practice:
- Developer feedback: `INFORMATIONAL` (always see all findings)
- PR gate: `HIGH` (only block on high/critical)
- Release gate: `MEDIUM` (stricter threshold before production)

---

## Common Issues

**HawkScan cannot reach application:**
- Verify host setting in `stackhawk.yml` matches where app is listening
- In Docker-to-Docker: use container name or `host.docker.internal` (not `localhost`)
- Use `--network=host` Docker flag when app runs on the host directly

**Authentication not working:**
- Verify login path is correct (the POST endpoint, not the login page)
- Check `loggedInIndicator` value — it should be a unique string in authenticated responses
- Test authentication manually with `curl` before configuring HawkScan
- Ensure test credentials have access to all endpoints you want to scan

**OpenAPI scan missing many endpoints:**
- Verify OpenAPI schema is valid (use swagger-editor.swagger.io)
- Check that `app.host` plus the paths in the schema resolve to real routes
- Ensure the schema is accessible from the scan container

**Too many false positives:**
- Use `excludePaths` to skip endpoints known to trigger false positives
- Adjust `failureThreshold` upward during initial integration
- Review findings in StackHawk platform and mark as accepted/false positive

---

## Official Vendor Sources
Cite and fetch only these domains for StackHawk; anything else needs owner vetting.
- Vendor: StackHawk
- Domains: `stackhawk.com`, `docs.stackhawk.com`, `github.com/stackhawk`, `github.com/kaakaww` (StackHawk's example apps)
- Key pages: https://www.stackhawk.com/security/, https://docs.stackhawk.com/hawkscan/configuration/, https://docs.stackhawk.com/integrations/ci-cd/github-actions/, https://github.com/stackhawk/hawkscan-action

## Post-Quantum Cryptography (PQC)

As of 2026-12, no StackHawk documentation on PQC or TLS key-exchange group reporting was found (vendor search 2026-12-04); StackHawk is ZAP-based and tests application-layer issues.

- Always verify PQC at the TLS edge separately: `openssl s_client -connect host:443 -groups X25519MLKEM768` (OpenSSL 3.5+) or a current testssl.sh release, run in the same pipeline as HawkScan.
- Never read a clean HawkScan as evidence of quantum-safe transport. See the `dast` and `appsec` skills.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

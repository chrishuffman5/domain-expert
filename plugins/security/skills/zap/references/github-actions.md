# ZAP GitHub Actions Integration

### Official ZAP Actions

Latest tags as of December 2026: baseline v0.15.0, full scan v0.13.0, API scan v0.10.0, Automation Framework v0.3.0. All default to `ghcr.io/zaproxy/zaproxy:stable` (override with `docker_name`). Pin to a full commit SHA in production.

**Baseline scan:**
```yaml
- name: ZAP Baseline Scan
  uses: zaproxy/action-baseline@v0.15.0
  with:
    target: 'https://app.example.com'
    rules_file_name: '.zap/rules.tsv'
    cmd_options: '-I'   # Don't fail
```

**Full scan:**
```yaml
- name: ZAP Full Scan
  uses: zaproxy/action-full-scan@v0.13.0
  with:
    target: 'https://test.example.com'
    rules_file_name: '.zap/rules.tsv'
    allow_issue_writing: true   # Create GitHub issues for findings
```

**API scan:**
```yaml
- name: ZAP API Scan
  uses: zaproxy/action-api-scan@v0.10.0
  with:
    target: 'https://api.example.com/openapi.json'
    format: openapi
```

**With authentication (Automation Framework):**
```yaml
- name: ZAP Authenticated Scan
  uses: zaproxy/action-af@v0.3.0
  with:
    plan: '.zap/automation-plan.yaml'
    docker_env_vars: |
      DAST_USERNAME
      DAST_PASSWORD
  env:
    DAST_USERNAME: ${{ secrets.DAST_USERNAME }}
    DAST_PASSWORD: ${{ secrets.DAST_PASSWORD }}
```

### Uploading to GitHub Security Tab

The packaged-scan actions have no SARIF inputs. Produce SARIF with an Automation Framework `report` job (`template: sarif-json`, `reportDir: /zap/wrk`, `reportFile: zap-results.sarif`), run the plan through `action-af` (`/zap/wrk` maps to the workspace), then upload the file:

```yaml
- name: Upload ZAP SARIF
  uses: github/codeql-action/upload-sarif@v4
  with:
    sarif_file: zap-results.sarif
  if: always()
```

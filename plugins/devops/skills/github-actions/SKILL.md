---
name: github-actions
description: "Covers GitHub Actions: workflow YAML, runners, marketplace actions, reusable workflows, composite actions, OIDC authentication, matrix builds, caching, secrets, and environments. WHEN: \"GitHub Actions\", \"workflow\", \".github/workflows\", \"actions/checkout\", \"GitHub runner\", \"reusable workflow\", \"composite action\", \"GitHub OIDC\", \"GitHub secrets\", \"GitHub environments\". Do NOT use for branch strategy, PR review process, or release/tagging policy — use the `github` skill."
license: MIT
---

# GitHub Actions Expert

This skill covers GitHub Actions. GitHub Actions is a managed CI/CD platform integrated into GitHub. It uses YAML workflow files stored in `.github/workflows/`. There is no traditional versioning on github.com — GitHub continuously ships updates. GHES gets features later or not at all; check the server's release before using newer syntax.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for workflow failures, runner issues, and debugging techniques
   - **Architecture** -- Load `references/architecture.md` for runner internals, event system, expression language, and reusable workflow patterns
   - **Best practices** -- Load `references/best-practices.md` for workflow design, security hardening, performance, and cost optimization

2. **Load context** -- Read the relevant reference file.

3. **Analyze** -- Apply GitHub Actions-specific reasoning. Consider event triggers, runner context, permissions, expression syntax.

4. **Recommend** -- Provide YAML workflow examples with explanations.

5. **Verify** -- Suggest validation steps (act for local testing, workflow dispatch for manual triggers, run logs).

## Core Concepts

### Workflow Structure

```yaml
name: CI

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

permissions:
  contents: read
  packages: write

env:
  NODE_VERSION: '26'

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-node@v7
        with:
          node-version: ${{ env.NODE_VERSION }}
          cache: 'npm'
      - run: npm ci
      - run: npm test
      - run: npm run build
```

### Event Triggers

| Event | When | Key Options |
|---|---|---|
| `push` | Code pushed | `branches`, `tags`, `paths`, `paths-ignore` |
| `pull_request` | PR opened/updated | `branches`, `types` (opened, synchronize, closed) |
| `workflow_dispatch` | Manual trigger | `inputs` (parameters) |
| `schedule` | Cron | `cron` expression (UTC by default); runs on the default branch |
| `release` | GitHub release created | `types` (published, created) |
| `workflow_call` | Called by another workflow | `inputs`, `outputs`, `secrets` |
| `repository_dispatch` | API webhook | `types` (custom event types) |

### Runner Types

| Runner | OS | Use Case |
|---|---|---|
| `ubuntu-latest` | Ubuntu 26.04 (moved from 24.04, Oct-Nov 2026) | Default for most workloads |
| `ubuntu-24.04`, `ubuntu-22.04` | As named | Pin when tools or libraries matter |
| `ubuntu-24.04-arm`, `ubuntu-26.04-arm` | Linux arm64 | Native arm builds |
| `ubuntu-slim` | Linux, 1 CPU, 5 GB, container | Small automation jobs |
| `windows-latest` | Windows Server 2025 (Visual Studio 2026) | .NET, PowerShell |
| `windows-2022` | Windows Server 2022 | Older toolchains |
| `windows-11-arm` | Windows 11 arm64 | Windows on Arm |
| `macos-latest` | macOS 26, arm64 | iOS, macOS builds |
| `macos-15`, `macos-26-intel`, `xcode-27` | As named | Pinned macOS, Intel, Xcode 27 |
| `self-hosted` | Any | Private network, GPU, custom tools |

Standard hosted runners are free for public repositories. Standard x64/arm64 runners have 4 vCPU/16 GB on public and 2 vCPU/8 GB on private repositories (`ubuntu-slim` and macOS differ). The `macos-14` image was retired on 2026-10-01.

### Permissions (GITHUB_TOKEN)

Always use least-privilege permissions:

```yaml
permissions:
  contents: read        # Read repo content
  packages: write       # Push container images
  id-token: write       # OIDC for cloud auth
  pull-requests: write  # Comment on PRs
  issues: read          # Read issues
  actions: read         # Read workflow runs
```

**Default**: set by the enterprise, organization, or repository workflow-permissions setting (read-only or read/write). Fork `pull_request` runs are downgraded to read-only unless write tokens for forks are enabled. Always declare `permissions` explicitly.

## Key Patterns

### Matrix Builds

```yaml
jobs:
  test:
    strategy:
      fail-fast: false
      matrix:
        os: [ubuntu-latest, windows-latest]
        node: [24, 26]
        exclude:
          - os: windows-latest
            node: 24
        include:
          - os: ubuntu-latest
            node: 26
            coverage: true
    runs-on: ${{ matrix.os }}
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-node@v7
        with:
          node-version: ${{ matrix.node }}
      - run: npm ci && npm test
      - if: ${{ matrix.coverage }}
        run: npm run coverage
```

### Caching

```yaml
- uses: actions/cache@v6
  with:
    path: ~/.npm
    key: npm-${{ runner.os }}-${{ hashFiles('**/package-lock.json') }}
    restore-keys: |
      npm-${{ runner.os }}-
```

### OIDC Authentication (Keyless Cloud Access)

```yaml
permissions:
  id-token: write
  contents: read

steps:
  - uses: aws-actions/configure-aws-credentials@v6
    with:
      role-to-assume: arn:aws:iam::123456789012:role/GitHubActionsRole
      aws-region: us-east-1
      # No static credentials — uses OIDC federation
```

Repositories created, renamed, or transferred after 2026-07-15 (and any that opt in) use immutable `sub` claims that embed IDs: `repo:OWNER@OWNER_ID/REPO@REPO_ID:ref:refs/heads/main`. Match cloud trust policies to the format the repository emits (not on GHES).

### Reusable Workflows

```yaml
# .github/workflows/reusable-deploy.yml
on:
  workflow_call:
    inputs:
      environment:
        required: true
        type: string
    secrets:
      deploy_key:
        required: true

jobs:
  deploy:
    runs-on: ubuntu-latest
    environment: ${{ inputs.environment }}
    steps:
      - run: echo "Deploying to ${{ inputs.environment }}"

# Caller workflow
jobs:
  deploy-staging:
    uses: ./.github/workflows/reusable-deploy.yml
    with:
      environment: staging
    secrets:
      deploy_key: ${{ secrets.DEPLOY_KEY }}
```

On github.com a chain can be 10 levels deep and call 50 unique reusable workflows (GHES: 4 and 20).

### Composite Actions

```yaml
# .github/actions/setup-project/action.yml
name: Setup project
description: Install dependencies and build
inputs:
  node-version:
    default: '26'
runs:
  using: composite
  steps:
    - uses: actions/setup-node@v7
      with:
        node-version: ${{ inputs.node-version }}
        cache: 'npm'
    - run: npm ci
      shell: bash
    - run: npm run build
      shell: bash
```

### Environments with Approvals

```yaml
jobs:
  deploy-prod:
    runs-on: ubuntu-latest
    environment:
      name: production
      url: https://myapp.example.com
    steps:
      - run: echo "Deploying to production"
```

Configure protection rules in GitHub Settings > Environments:
- Required reviewers
- Wait timer
- Deployment branches and tags
- Custom deployment protection rules

### Concurrency Control

```yaml
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true    # Cancel previous runs on same branch
```

By default only one run waits as `pending` per group. `queue: max` allows up to 100 pending (cannot be combined with `cancel-in-progress: true`; not on every GHES release).

## Changes in 2026 to Check Before Editing Workflows

| Change | Effect / action |
|---|---|
| `pull_request_target` blocked by default in public repositories (2026-12-02) | Allow it with an Actions event policy, or use `pull_request` |
| `actions/checkout@v7` refuses fork PR code under `pull_request_target` / `workflow_run` | `allow-unsafe-pr-checkout: true` only after a security review |
| Low-trust triggers get read-only cache on the default branch | Save caches from `push`; `cache-mode: read\|write\|write-only\|none` controls access (not GHES) |
| Workflow dependency lockfiles GA (2026-10-28, not GHES) | `gh extension install github/gh-actions-lock`, then `gh actions-lock` |
| Node 20 removed from runners (2026-09-23) | Use `node24` action versions; ARM32 and macOS 13.4 or older unsupported |
| Self-hosted runner minimum version (2026-09-29) | Runners below 2.329.0 cannot register |
| Checks, runs, and statuses follow the retention setting (2026-10-01) | Default 90 days; review before relying on history |
| New step keywords `background`, `wait`, `wait-all`, `cancel`, `parallel` | Run steps concurrently in one job (not inside composite actions) |
| `uses: $/path` | Same-repository action at the running commit, no checkout needed (not GHES) |

## Expression Language

```yaml
# Context variables
${{ github.sha }}                    # Commit SHA
${{ github.ref_name }}               # Branch or tag name
${{ github.actor }}                  # User who triggered
${{ github.event.pull_request.number }}  # PR number
${{ runner.os }}                     # Runner OS

# Functions
${{ contains(github.event.head_commit.message, '[skip ci]') }}
${{ startsWith(github.ref, 'refs/tags/v') }}
${{ hashFiles('**/package-lock.json') }}
${{ toJSON(matrix) }}
${{ format('Hello {0}', github.actor) }}
${{ case(github.ref == 'refs/heads/main', 'prod', 'dev') }}

# Status check functions (in if:)
if: ${{ success() }}
if: ${{ failure() }}
if: ${{ always() }}
if: ${{ cancelled() }}
```

## Official Vendor Sources
Cite and fetch only these domains for GitHub Actions; anything else needs owner vetting.
- Vendor: GitHub
- Domains: `docs.github.com`, `github.blog`, `blog.github.com`, `github.com/github`, `github.com/actions`
- Key pages: https://docs.github.com/en/actions/concepts/security/secrets, https://docs.github.com/en/rest/guides/encrypting-secrets-for-the-rest-api

## Post-Quantum Cryptography (PQC)

As of 2026-12, GitHub Actions exposes no PQC setting. PQC is decided by the runner image (its OpenSSH, OpenSSL, language runtimes, and cloud CLIs) for everything your steps do, by GitHub's own endpoints for runner-to-GitHub traffic [UNVERIFIED: GitHub HTTPS endpoint PQ status; GitHub's 2025-09 PQ announcement covers SSH only], and by the cloud endpoint you deploy to. OIDC tokens, artifact attestations (Sigstore), and commit/tag signatures are classical signatures.

- Always run self-hosted runners on an OS with OpenSSH 10+ and OpenSSL 3.5+ (RHEL 10.1+, Debian 13, Ubuntu 26.04), and check `ssh -V` / `openssl version` on hosted images before relying on them.
- Always prefer OIDC federation to cloud providers over stored long-lived secrets; harvested traffic then yields only short-lived tokens. AWS and Google Cloud API endpoints accept hybrid ML-KEM from current CLIs/SDKs.
- Keep signing (cosign, `actions/attest-build-provenance`, release signing) on KMS-backed or keyless flows so the algorithm can change when Sigstore ships ML-DSA; treat signatures as classical today.
- Never pin `KexAlgorithms` or TLS groups to classical-only lists in deploy steps.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` — Event system, runner lifecycle, expression engine, action types, workflow dispatch, webhook payloads
- `references/best-practices.md` — Workflow organization, security hardening (pin actions to SHA), cost optimization, monorepo patterns, reuse strategies
- `references/diagnostics.md` — Workflow debugging, runner connectivity, permission errors, cache misses, action version conflicts
- `references/encryption.md` — Storage (secrets at rest) and transport encryption, post-quantum status, actions, vendor sources


## Diagnostic Scripts

Ready-made gh CLI audits (read-only) in `scripts/`.

- `scripts/01-failed-runs-audit.sh` -- Failed runs and per-workflow failure rates (deterministic vs flaky)
- `scripts/02-workflow-duration-trend.sh` -- Duration stats per workflow (the runner-minutes levers)

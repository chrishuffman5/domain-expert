# GitHub Actions Best Practices

## Security

### Pin Actions to SHA

```yaml
# BAD: Tag can be moved to point to malicious code
- uses: actions/checkout@v7

# GOOD: SHA is immutable
- uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1  # v7.0.1
```

Use Dependabot or Renovate to keep SHA pins updated:

```yaml
# .github/dependabot.yml
version: 2
updates:
  - package-ecosystem: github-actions
    directory: /
    schedule:
      interval: weekly
```

Enforce it with the "Require actions to be pinned to a full-length commit SHA" policy. On github.com, workflow dependency lockfiles (`.github/workflows/actions.lock`, `gh actions-lock`) also lock transitive actions and supersede SHA pinning; reusable workflow calls still need SHA pins.

### Least-Privilege Permissions

```yaml
# Set restrictive defaults at workflow level
permissions:
  contents: read

# Override per-job only where needed
jobs:
  deploy:
    permissions:
      contents: read
      id-token: write    # Only this job needs OIDC
```

### Fork Safety

- `pull_request` events from forks cannot access secrets — by design
- Keep `pull_request_target` blocked (the public-repository default) unless a reviewed workflow needs it
- Never use `pull_request_target` with `actions/checkout` of PR code + secrets
- Require approval for first-time contributors' workflow runs

### Secret Hygiene

- Use environment-scoped secrets for deployment credentials
- Rotate secrets regularly
- Never echo or print secrets (even indirectly via debug output)
- Use OIDC instead of static credentials for cloud providers

## Performance

### Caching Strategy

```yaml
# Cache dependencies with hash-based key
- uses: actions/cache@v6
  with:
    path: |
      ~/.npm
      node_modules
    key: deps-${{ runner.os }}-${{ hashFiles('package-lock.json') }}
    restore-keys: |
      deps-${{ runner.os }}-
```

### Dependency Installation

Use the built-in caching in setup actions when available:

```yaml
# This handles caching automatically
- uses: actions/setup-node@v7
  with:
    node-version: 24
    cache: 'npm'      # Built-in npm/yarn/pnpm cache
```

### Minimize Checkout

```yaml
# Shallow clone for faster checkout
- uses: actions/checkout@v7
  with:
    fetch-depth: 1    # Default (shallow clone)

# Full clone only when needed (release notes, git history)
- uses: actions/checkout@v7
  with:
    fetch-depth: 0    # Full history
```

### Parallel Jobs

```yaml
jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - run: npm run lint

  test:
    runs-on: ubuntu-latest
    steps:
      - run: npm test

  build:
    runs-on: ubuntu-latest
    needs: [lint, test]    # Wait for both, but lint and test run in parallel
    steps:
      - run: npm run build
```

### Skip Unnecessary Runs

```yaml
on:
  push:
    paths-ignore:
      - '**.md'
      - 'docs/**'
      - '.gitignore'
    branches: [main]
```

## Cost Optimization

### Runner Minutes

Private repositories on github.com draw from the plan's included usage, then pay per minute. Standard runners on public repositories are free. Each job rounds up to a whole minute.

| Standard runner | USD per minute |
|---|---|
| Linux 1-core (`ubuntu-slim`) | 0.002 |
| Linux 2-core arm64 | 0.005 |
| Linux 2-core x64 | 0.006 |
| Windows 2-core (x64 or arm64) | 0.010 |
| macOS (M1 or Intel) | 0.062 |

- Use Linux runners unless you specifically need Windows or macOS
- Larger runners are billed even on public repositories
- Self-hosted runners for high-volume workloads (you pay for the infrastructure)
- Use `concurrency` to cancel redundant runs

Check current rates: https://docs.github.com/en/billing/reference/actions-runner-pricing

### Storage

- Set artifact and log retention (default 90 days; public 1-90, private 1-400)
- Cache only what significantly speeds up builds (10 GB per repository included; higher limits are billed)
- A job can create at most 500 artifacts (`actions/upload-artifact`)
- `actions/upload-artifact@v4` and later do not support GHES, per the action's README
- Container registry storage and bandwidth are currently free

## Workflow Organization

### Directory Structure

```
.github/
├── workflows/
│   ├── ci.yml              # Main CI pipeline (build, test, lint)
│   ├── deploy.yml          # Deployment pipeline
│   ├── release.yml         # Release automation
│   └── _reusable-*.yml     # Reusable workflows (prefix convention)
├── actions/
│   └── setup-project/      # Composite actions
│       └── action.yml
└── dependabot.yml           # Dependency updates
```

### Naming Conventions

- Workflow names: descriptive, action-oriented (`CI Pipeline`, `Deploy to Production`, `Release`)
- Job names: short, lowercase (`build`, `test`, `deploy-staging`)
- Step names: verb + noun (`Install dependencies`, `Run tests`, `Build Docker image`)

### Conditional Deployment

```yaml
jobs:
  deploy:
    if: github.ref == 'refs/heads/main' && github.event_name == 'push'
    needs: [test, lint]
    runs-on: ubuntu-latest
    environment: production
    steps:
      - run: echo "Deploy only on main push, after tests pass"
```

## Monorepo Patterns

### Path-Based Triggers

```yaml
on:
  push:
    paths:
      - 'services/api/**'
      - 'libs/shared/**'     # Also trigger on shared lib changes

jobs:
  build-api:
    runs-on: ubuntu-latest
    steps:
      - run: echo "Building API service"
```

### Dynamic Matrix from Changed Files

```yaml
jobs:
  detect-changes:
    runs-on: ubuntu-latest
    outputs:
      services: ${{ steps.filter.outputs.changes }}
    steps:
      - uses: dorny/paths-filter@v4
        id: filter
        with:
          filters: |
            api:
              - 'services/api/**'
            web:
              - 'services/web/**'

  build:
    needs: detect-changes
    if: needs.detect-changes.outputs.services != '[]'
    strategy:
      matrix:
        service: ${{ fromJSON(needs.detect-changes.outputs.services) }}
    runs-on: ubuntu-latest
    steps:
      - run: echo "Building ${{ matrix.service }}"
```

## Common Mistakes

1. **Using `latest` runner tags blindly** — `ubuntu-latest` changes (24.04 to 26.04 in late 2026). Pin to `ubuntu-26.04` or `ubuntu-24.04` if your workflow depends on specific tools.
2. **Not setting `fail-fast: false`** — Default matrix behavior cancels all jobs when one fails. Set `false` to see all failures.
3. **Ignoring `concurrency`** — Without it, every push starts another run alongside the previous one. Use `cancel-in-progress: true` for PR workflows.
4. **Large artifacts** — Uploading GBs of artifacts burns storage quota. Be selective.
5. **Hardcoded values** — Use `env:` at workflow level for tool versions, image names, etc.

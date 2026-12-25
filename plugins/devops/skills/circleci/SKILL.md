---
name: circleci
description: "Covers CircleCI CI/CD platform: config.yml, orbs, workflows, jobs, executors, caching, Docker layer caching, contexts, and self-hosted runners. WHEN: \"CircleCI\", \"config.yml CircleCI\", \"orbs\", \"CircleCI workflow\", \"CircleCI executor\", \"Docker layer caching\", \"CircleCI context\", \"CircleCI runner\"."
license: MIT
---

# CircleCI Expert

This skill covers CircleCI, a managed CI/CD platform optimized for fast builds and Docker-native workflows. Configuration is via `.circleci/config.yml`. CircleCI Cloud is a managed service with continuous updates; CircleCI server (self-hosted) is versioned (4.10.5 is the newest 4.10 release in the docs, December 2026) and lacks several Cloud features (gen2 and Arm Docker classes, hosted macOS).

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Architecture** -- Load `references/architecture.md`
   - **Best practices** -- Load `references/best-practices.md`

2. **Load context** -- Read the relevant reference file.

3. **Recommend** -- Provide `config.yml` examples with `circleci` CLI commands.

## Core Concepts

### Config Structure

```yaml
# .circleci/config.yml
version: 2.1

orbs:
  node: circleci/node@7.3
  aws-cli: circleci/aws-cli@5.5

executors:
  node-executor:
    docker:
      - image: cimg/node:24.18
    resource_class: medium

jobs:
  build:
    executor: node-executor
    steps:
      - checkout
      - node/install-packages:
          pkg-manager: npm
      - run:
          name: Build application
          command: npm run build
      - persist_to_workspace:
          root: .
          paths: [dist]

  test:
    executor: node-executor
    parallelism: 4
    steps:
      - checkout
      - node/install-packages:
          pkg-manager: npm
      - run:
          name: Run tests
          command: |
            circleci tests glob "test/**/*.test.ts" | \
            circleci tests split --split-by=timings | \
            xargs npm test --

  deploy:
    executor: node-executor
    steps:
      - attach_workspace:
          at: .
      - aws-cli/setup
      - run:
          name: Deploy
          command: ./deploy.sh

workflows:
  build-test-deploy:
    jobs:
      - build
      - test:
          requires: [build]
      - deploy:
          requires: [test]
          filters: pipeline.git.branch == "main"   # expression filter; branches/tags filters are deprecated
          context: production-aws
```

### Executors

| Executor | Isolation | Use Case |
|---|---|---|
| **Docker** | Container | Most builds, fast startup |
| **Machine** | Full VM (Linux) | Docker-in-Docker, kernel access |
| **macOS** | macOS VM | iOS/macOS builds |
| **Windows** | Windows VM | .NET, Windows-specific |
| **ARM** | ARM VM | ARM architecture builds |
| **Self-hosted runner** | Your infrastructure | Private networks, custom hardware (machine runner 3 or container runner) |

### Resource Classes

Docker x86 (gen1) on Cloud. Rates are from CircleCI's resource class page (December 2026); re-check before costing.

| Class | CPU | RAM | Cost |
|---|---|---|---|
| `small` | 1 vCPU | 2 GB | 5 credits/min |
| `medium` | 2 vCPU | 4 GB | 10 credits/min |
| `medium+` | 3 vCPU | 6 GB | 15 credits/min |
| `large` | 4 vCPU | 8 GB | 20 credits/min |
| `xlarge` | 8 vCPU | 16 GB | 40 credits/min |
| `2xlarge` | 16 vCPU | 32 GB | 80 credits/min |
| `2xlarge+` | 20 vCPU | 40 GB | 100 credits/min |

- Gen2 classes (`large.gen2` etc., Cloud only) are newer hardware at a higher per-minute rate for Docker x86.
- `machine` classes differ (`medium` 2 vCPU/7.5 GB; `xlarge` costs 100 credits/min, not 40). Arm: `arm.medium` to `arm.2xlarge`. macOS: `m4pro.medium` / `m4pro.large`.
- Always set `resource_class` explicitly; the default can change.

### Orbs (Reusable Packages)

```yaml
orbs:
  node: circleci/node@7.3             # Node.js setup, caching
  docker: circleci/docker@4.0         # Docker build/push
  aws-cli: circleci/aws-cli@5.5       # AWS CLI setup
  kubernetes: circleci/kubernetes@2.0 # kubectl setup
  slack: circleci/slack@6.1           # Slack notifications
  terraform: circleci/terraform@4.0   # Terraform CLI

# Orbs provide commands, jobs, and executors
jobs:
  build:
    docker:
      - image: cimg/base:current
    steps:
      - checkout
      - node/install-packages    # Orb command (handles caching)
```

Check the orb registry before pinning, and read the changelog when crossing a major version.

### Functions and Step Outputs

Functions are versioned, CircleCI-published step packages declared under a top-level `functions` key (`node: github.com/circleci-functions/setup-node@v0.6.0`). Pin exact versions. Only function steps set outputs, read as `${{ steps.<id>.outputs.<name> }}`; `run` steps cannot.

### Caching

```yaml
steps:
  - restore_cache:
      keys:
        - deps-v1-{{ checksum "package-lock.json" }}
        - deps-v1-    # Fallback to partial match
  - run: npm ci
  - save_cache:
      key: deps-v1-{{ checksum "package-lock.json" }}
      paths:
        - node_modules

# Docker Layer Caching (DLC): all plans, 200 credits per job run (Cloud)
jobs:
  build-image:
    machine:
      image: ubuntu-2604:current
      docker_layer_caching: true    # Cache Docker build layers
    steps:
      - checkout
      - run: docker build -t myapp .
```

### Test Splitting

```yaml
jobs:
  test:
    parallelism: 4    # Run 4 containers in parallel
    steps:
      - checkout
      - run:
          name: Split and run tests
          command: |
            # Split tests across containers by historical timing data
            TESTS=$(circleci tests glob "spec/**/*_spec.rb" | circleci tests split --split-by=timings)
            bundle exec rspec $TESTS
      - store_test_results:
          path: test-results    # Upload for timing data (improves future splits)
```

### Workspaces

```yaml
# Persist files between jobs in a workflow
jobs:
  build:
    steps:
      - run: npm run build
      - persist_to_workspace:
          root: .
          paths: [dist, package.json]

  deploy:
    steps:
      - attach_workspace:
          at: .    # Restores dist/ and package.json
      - run: ./deploy.sh
```

### Contexts (Shared Secrets)

```yaml
# Contexts group environment variables for sharing across projects
workflows:
  deploy:
    jobs:
      - deploy:
          context:
            - aws-production     # Injects AWS credentials
            - slack-notifications
```

### Pipeline Parameters

```yaml
# Trigger with parameters via API
parameters:
  deploy_env:
    type: string
    default: staging

jobs:
  deploy:
    steps:
      - run: echo "Deploying to << pipeline.parameters.deploy_env >>"

# Trigger via API
# curl -X POST https://circleci.com/api/v2/project/gh/org/repo/pipeline/run \
#   -H "Circle-Token: $CIRCLECI_TOKEN" -H "Content-Type: application/json" \
#   -d '{"definition_id":"<id>","config":{"branch":"main"},"checkout":{"branch":"main"},"parameters":{"deploy_env":"production"}}'
```

## CLI Reference

```bash
# Validate config
circleci config validate

# Local job execution (`circleci local execute`) exists only in the legacy CLI (v0.1.x);
# CLI v1 removed it. CLI v1 also renames pipeline executions to "runs".

# Process config (expand orbs, parameters)
circleci config process .circleci/config.yml

# Test splitting (inside jobs). Cloud's preferred replacement is `circleci testsuite`;
# Server uses these commands.
circleci tests glob "test/**/*.test.ts"
circleci tests split --split-by=timings < test-files.txt
```

## Official Vendor Sources
Cite and fetch only these domains for CircleCI; anything else needs owner vetting.
- Vendor: CircleCI
- Domains: `circleci.com/docs`, `circleci.com/security`
- Key pages: https://circleci.com/security/, https://circleci.com/docs/guides/security/env-vars/, https://circleci.com/docs/security-supply-chain

## Post-Quantum Cryptography (PQC)

As of 2026-12, no CircleCI PQC statement was verified in this pass. PQC is decided by the executor image (its OpenSSH, OpenSSL, runtimes, and cloud CLIs), the self-hosted runner's OS and Go build [UNVERIFIED], and the endpoints your jobs call.

- Always use OIDC (`$CIRCLE_OIDC_TOKEN_V3` for new trust policies) to assume cloud roles instead of long-lived keys in contexts; harvested traffic then yields only short-lived tokens.
- Build custom images and self-hosted runner hosts on OpenSSH 10+ / OpenSSL 3.5+ (RHEL 10.1+, Debian 13, Ubuntu 26.04); check with `ssh -Q kex | grep mlkem` and `openssl version` in a job.
- Never treat stored context secrets or `add_ssh_keys` deploy keys as quantum-safe; rotate them and prefer short-lived credentials.
- Keep artifact signing on KMS-backed or keyless (Sigstore) flows so it can move to ML-DSA later.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` — Execution model, orb internals, caching architecture, workspace storage, parallelism and test splitting
- `references/best-practices.md` — Config organization, orb usage, caching strategy, Docker optimization, cost management, migration guides
- `references/diagnostics.md` — Config validation errors, cache misses, resource class issues, SSH debugging, orb resolution failures
- `references/encryption.md` — Env vars/contexts at rest, source code and artifacts, transport, PQ status, actions, sources

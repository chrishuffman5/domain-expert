---
name: gitlab-ci
description: "Covers GitLab CI/CD: .gitlab-ci.yml, pipelines, stages, jobs, runners, artifacts, caching, environments, CI/CD components, Auto DevOps, and GitLab DevSecOps integration. WHEN: \"GitLab CI\", \".gitlab-ci.yml\", \"GitLab pipeline\", \"GitLab runner\", \"GitLab stages\", \"GitLab artifacts\", \"GitLab environments\", \"GitLab CI/CD components\", \"Auto DevOps\", \"GitLab SAST\", \"GitLab DAST\"."
license: MIT
---

# GitLab CI/CD Expert

This skill covers GitLab CI/CD on GitLab 19.x (latest 19.7.0, tagged 16 December 2026) and 18.x (end of maintenance). Fixes are maintained for 19.7 (bugs and security), 19.6 and 19.5 (security only); GitLab 20.0 is scheduled for 20 May 2027. GitLab CI is tightly integrated into GitLab — source code, CI/CD, container registry, security scanning, and deployment are unified in one platform. Configuration is via `.gitlab-ci.yml` in the repository root. When a question is version-specific, read the matching file under `references/versions/`.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for pipeline failures, runner issues, YAML errors
   - **Architecture** -- Load `references/architecture.md` for runner architecture, executor types, pipeline types, CI/CD components
   - **Best practices** -- Load `references/best-practices.md` for pipeline design, security scanning, caching, performance

2. **Load context** -- Read the relevant reference file.

3. **Analyze** -- Apply GitLab CI-specific reasoning. Consider pipeline type (basic, DAG, parent-child, multi-project), runner executor, and caching scope.

4. **Recommend** -- Provide `.gitlab-ci.yml` examples with explanations.

5. **Verify** -- Suggest validation (`glab ci lint`, CI Lint API, Pipeline editor > Validate).

## Core Concepts

### Pipeline Structure

```yaml
# .gitlab-ci.yml
stages:
  - build
  - test
  - deploy

variables:
  NODE_VERSION: "24"

default:
  image: node:${NODE_VERSION}
  cache:
    key: ${CI_COMMIT_REF_SLUG}
    paths:
      - node_modules/

build:
  stage: build
  script:
    - npm ci
    - npm run build
  artifacts:
    paths:
      - dist/
    expire_in: 1 hour

test:unit:
  stage: test
  script:
    - npm test
  coverage: '/Lines\s*:\s*(\d+\.?\d*)%/'

test:e2e:
  stage: test
  script:
    - npm run test:e2e
  services:
    - postgres:18
  variables:
    POSTGRES_DB: test
    POSTGRES_USER: runner
    POSTGRES_PASSWORD: secret

deploy:production:
  stage: deploy
  script:
    - ./deploy.sh
  environment:
    name: production
    url: https://myapp.example.com
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
      when: manual
```

### Key Directives

| Directive | Purpose | Example |
|---|---|---|
| `stages` | Define pipeline stages and their order | `stages: [build, test, deploy]` |
| `image` | Docker image for the job | `image: node:22` |
| `script` | Shell commands to execute | `script: [npm ci, npm test]` |
| `artifacts` | Files to pass between jobs | `artifacts: { paths: [dist/] }` |
| `cache` | Persistent files across pipeline runs | `cache: { paths: [node_modules/] }` |
| `services` | Docker services (databases, etc.) | `services: [postgres:18, redis:8]` |
| `variables` | Environment variables | `variables: { NODE_ENV: production }` |
| `rules` | When to run the job (`only/except` is deprecated) | `rules: [{ if: '$CI_COMMIT_BRANCH == "main"' }]` |
| `needs` | DAG dependencies (skip stage ordering) | `needs: [build]` |
| `environment` | Deployment target | `environment: { name: staging }` |
| `trigger` | Trigger child/multi-project pipelines | `trigger: { include: child.yml }` |
| `extends` | Inherit from another job definition | `extends: .deploy-template` |
| `include` | Include external YAML files | `include: { template: Jobs/SAST.gitlab-ci.yml }` |

### Rules (Conditional Execution)

```yaml
deploy:
  rules:
    - if: $CI_COMMIT_TAG                     # Run on tags
      when: always
    - if: $CI_COMMIT_BRANCH == "main"        # Manual on main
      when: manual
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"  # Run on MRs
    - when: never                            # Default: don't run
```

### Pipeline Types

| Type | How | When |
|---|---|---|
| **Basic** | Linear stages: build → test → deploy | Simple projects |
| **DAG** | `needs:` keyword bypasses stage ordering | Complex dependencies, faster pipelines |
| **Parent-Child** | `trigger: { include: ... }` spawns child pipeline | Monorepos, modular config |
| **Multi-Project** | `trigger: { project: org/other-repo }` triggers another project | Cross-repo dependencies |
| **Merge Request** | `rules: [{ if: '$CI_PIPELINE_SOURCE == "merge_request_event"' }]` | PR-style CI |

### DAG Pipelines

```yaml
build:frontend:
  stage: build
  script: npm run build:frontend

build:backend:
  stage: build
  script: npm run build:backend

test:frontend:
  stage: test
  needs: [build:frontend]    # Starts as soon as build:frontend finishes
  script: npm run test:frontend

test:backend:
  stage: test
  needs: [build:backend]     # Doesn't wait for build:frontend
  script: npm run test:backend

deploy:
  stage: deploy
  needs: [test:frontend, test:backend]
  script: ./deploy.sh
```

## Runners and Executors

| Executor | Isolation | Speed | Use Case |
|---|---|---|---|
| **Docker** | Container per job | Fast | Default for most workloads |
| **Docker Machine** | VM per job (autoscaling) | Medium | Deprecated in 17.5; removal targeted for 20.0 (under reassessment). Never use for new runners |
| **Docker Autoscaler** | Containers on autoscaled VMs | Medium | Replaces Docker Machine |
| **Kubernetes** | Pod per job | Medium | K8s-native, autoscaling |
| **Shell** | None (runs on host) | Fastest | Simple, trusted environments |
| **VirtualBox / Parallels** | VM per job | Slowest | Local VM isolation |
| **Instance** | Autoscaled VMs, job runs on the host | Medium | Jobs needing full host access (replaces Docker Machine) |

### Runner Registration

```bash
# Register with a runner authentication token (glrt-...) created in the UI or API.
# Legacy registration tokens are disabled unless an admin or group owner re-enables them.
gitlab-runner register \
  --url https://gitlab.example.com \
  --token <RUNNER_TOKEN> \
  --executor docker \
  --docker-image alpine:latest

# Verify runner connectivity
gitlab-runner verify
gitlab-runner status
```

## CI/CD Components (Reusable Templates)

```yaml
# Include a CI/CD component from the catalog
include:
  - component: $CI_SERVER_FQDN/components/sast/sast@<version>   # pin a release or commit SHA
    inputs:
      stage: test

# Include project templates
include:
  - project: 'mygroup/ci-templates'
    ref: main
    file: '/templates/docker-build.yml'

# Include GitLab-maintained templates
include:
  - template: Jobs/SAST.gitlab-ci.yml
  - template: Jobs/Dependency-Scanning.v2.gitlab-ci.yml
```

### Template Inheritance

```yaml
# Define reusable templates with dot-prefix (hidden jobs)
.deploy-template:
  script:
    - echo "Deploying to $ENVIRONMENT"
    - ./deploy.sh
  environment:
    name: $ENVIRONMENT

deploy:staging:
  extends: .deploy-template
  variables:
    ENVIRONMENT: staging
  rules:
    - if: $CI_COMMIT_BRANCH == "main"

deploy:production:
  extends: .deploy-template
  variables:
    ENVIRONMENT: production
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
      when: manual
```

## Security Scanning Integration

GitLab includes built-in security scanning:

```yaml
include:
  - template: Jobs/SAST.gitlab-ci.yml                    # Static analysis
  - template: Jobs/Dependency-Scanning.v2.gitlab-ci.yml  # SBOM-based dependency scanning (Ultimate, GA 19.0)
  - template: Jobs/Container-Scanning.gitlab-ci.yml      # Container image scanning
  - template: Security/DAST.gitlab-ci.yml                # Dynamic testing (needs a `dast` stage and target)
  - template: Jobs/Secret-Detection.gitlab-ci.yml        # Secrets in code
```

The Gemnasium-based `Jobs/Dependency-Scanning.gitlab-ci.yml` is deprecated (17.9), with removal proposed for 20.0. Move to the v2 template or the dependency scanning component.

Results appear in the merge request security widget and the security dashboard.

## Official Vendor Sources
Cite and fetch only these domains for GitLab CI/CD; anything else needs owner vetting.
- Vendor: GitLab
- Domains: `docs.gitlab.com`, `about.gitlab.com`, `gitlab.com/gitlab-org`
- Key pages: https://docs.gitlab.com/administration/backup_restore/backup_gitlab/, https://docs.gitlab.com/development/application_secrets/, https://about.gitlab.com/security/faq/

## Post-Quantum Cryptography (PQC)

The Linux package and Helm chart set `GODEBUG=tlsmlkem=0` on their Go components (Gitaly, Workhorse, Pages, KAS, registry and others) from 18.2 to 19.6, which turns off `X25519MLKEM768`; 19.7 removes that default. On 18.2-19.6, set `GODEBUG=tlsmlkem=1` or upgrade. GitLab Runner is a Go program, so its TLS to GitLab offers hybrid `X25519MLKEM768` when built with Go 1.24+ and a `go.mod` `go` line >= 1.24, which current releases meet (Runner 18.7.0 moved to Go 1.24.11; `main` go.mod is `go 1.26.11`); self-managed GitLab terminates HTTPS in its bundled NGINX/OpenSSL and SSH in OpenSSH or `gitlab-sshd` [UNVERIFIED: versions]. Job steps inherit the job image's OpenSSH/OpenSSL.

- Always check the negotiated group against your instance: `openssl s_client -connect gitlab.example.com:443 -tls1_3 -groups X25519MLKEM768` and `ssh -v -T git@gitlab.example.com 2>&1 | grep 'kex: algorithm'`.
- For self-managed instances that are not yet PQ, front them with a PQ-capable load balancer or proxy (OpenSSL 3.5+, or a cloud LB PQ policy).
- Always prefer ID tokens (`id_tokens:` OIDC) over stored CI/CD variables for cloud access; harvested job traffic then yields only short-lived tokens.
- Build job images on OpenSSH 10+ / OpenSSL 3.5+ bases; signing (cosign, GPG) stays classical until ML-DSA tooling ships.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Reference | Status | What's new |
|---|---|---|---|
| 19.x | `references/versions/19.md` | 19.5-19.7 maintained | Dependency scanning with SBOM GA, Secrets Manager GA, new pipeline limits, breaking changes in 19.0 |
| 18.x | `references/versions/18.md` | End of maintenance | Job token allowlist enforced, component context, job inputs |

## Reference Files

- `references/architecture.md` — Runner internals, executor deep dive, pipeline processing, CI/CD variables hierarchy, component catalog architecture
- `references/best-practices.md` — Pipeline optimization, caching strategies, security scanning integration, monorepo patterns, compliance pipelines
- `references/diagnostics.md` — Pipeline debugging, runner troubleshooting, YAML validation, cache issues, artifact problems
- `references/encryption.md` — Storage (secrets at rest) and transport encryption, post-quantum status, actions, vendor sources

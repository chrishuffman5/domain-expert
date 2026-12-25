---
name: cicd
description: "Routes CI/CD requests to the correct technology skill and compares GitHub Actions, GitLab CI, Azure DevOps, Jenkins, and CircleCI for platform selection. WHEN: \"CI/CD comparison\", \"which CI/CD\", \"pipeline design\", \"CI/CD platform\", \"GitHub Actions vs\", \"Jenkins vs\", \"build pipeline\", \"release pipeline\", \"CI/CD strategy\". Do NOT use for platform-specific syntax or debugging — use the `github-actions`, `gitlab-ci`, `azure-devops`, `jenkins`, or `circleci` skill directly."
license: MIT
---

# CI/CD Platform Router

This skill routes CI/CD requests to the right technology skill and covers cross-platform comparison. Determine which technology best matches the request, then read that skill's SKILL.md for implementation depth.

## Decision Matrix

| Signal | Skill |
|--------|----------|
| GitHub Actions, workflows, `.github/workflows/`, runners, marketplace actions | `github-actions` |
| GitLab CI, `.gitlab-ci.yml`, GitLab runners, stages, artifacts, GitLab DevSecOps | `gitlab-ci` |
| Azure DevOps, Azure Pipelines, `azure-pipelines.yml`, boards, repos, artifacts | `azure-devops` |
| Jenkins, Jenkinsfile, Jenkins plugins, shared libraries, Jenkins skills/nodes | `jenkins` |
| CircleCI, config.yml, orbs, CircleCI workflows, Docker layer caching, contexts | `circleci` |
| CI/CD comparison, "which platform", pipeline architecture | Handle directly (below) |

## How to Route

1. **Extract technology signals** — platform names, config file names, CLI tools, terminology.
2. **Check for version specifics** — read the matched technology skill; version-specific nuance lives in its `references/versions/` directory when applicable (e.g. `gitlab-ci`).
3. **Comparison requests** — handle directly using the framework below.
4. **Ambiguous requests** — if the user says "set up CI/CD" without specifying a tool, gather context (source code hosting, cloud provider, team size) before routing.

## CI/CD Fundamentals

Load `references/concepts.md` when the user needs foundational understanding of CI/CD patterns that apply across all platforms.

## Platform Comparison

### Feature Matrix

| Feature | GitHub Actions | GitLab CI | Azure DevOps | Jenkins |
|---|---|---|---|---|
| **Config format** | YAML (per-workflow) | YAML (single file) | YAML or classic UI | Groovy (Declarative/Scripted) |
| **Hosting** | GitHub.com + self-hosted runners | GitLab.com + self-hosted runners | Azure + self-hosted agents | Self-hosted only |
| **Source integration** | GitHub native | GitLab native | Azure Repos, GitHub, Bitbucket | Any SCM (Git, SVN, etc.) |
| **Marketplace/Plugins** | Marketplace (Actions) | CI/CD components, templates | Task extensions (Marketplace) | 2,000+ plugins |
| **Container support** | Docker-native, services | Docker-native, services, DinD | Container jobs, Docker tasks | Docker plugin, K8s plugin |
| **Secrets** | Repository/org/env secrets | CI/CD variables, Vault integration (Premium/Ultimate) | Variable groups, Azure Key Vault | Credentials plugin, Vault |
| **Artifacts** | Upload/download actions | Job artifacts, packages | Pipeline artifacts, feeds | Archive artifacts, Artifactory |
| **Caching** | actions/cache | Cache directive | Pipeline caching | Custom (stash/unstash) |
| **RBAC** | Org/repo permissions | Group/project roles | Project-level security | Role-based (Matrix Auth) |
| **Cost** | Free for public repos; included usage + per-minute | Free tier + compute minutes | 5 free Basic users, 1 free hosted job (1,800 min/month) + per parallel job | Free (OSS) + infrastructure cost |
| **OIDC/Keyless** | Native (`id-token: write`) | Native (`id_tokens`) | Native (workload identity federation service connections) | Plugin-based |

### Platform Selection Guide

| Scenario | Recommended | Why |
|---|---|---|
| **Code on GitHub, cloud-native** | GitHub Actions | Native integration, marketplace ecosystem, OIDC for cloud auth |
| **Code on GitLab, full DevSecOps** | GitLab CI | Integrated SCM + CI + CD + security scanning + container registry |
| **Azure/.NET shop, enterprise governance** | Azure DevOps | Boards + Repos + Pipelines + Artifacts unified, Microsoft Entra ID integration |
| **Maximum flexibility, existing investment** | Jenkins | Plugin ecosystem, any SCM, any target, full control |
| **Multi-SCM, fast Docker builds** | CircleCI or GitLab CI | Docker-layer caching, orbs/components for reuse |
| **Air-gapped / on-premises only** | Jenkins or GitLab Self-Managed | Full self-hosted capability |

### Migration Paths

GitHub Actions Importer plans and converts pipelines from Azure DevOps, Bamboo, Bitbucket Pipelines, CircleCI, GitLab, Jenkins, and Travis CI. Expect manual fixes after conversion.

| From | To | Key Considerations |
|---|---|---|
| Jenkins → GitHub Actions | Rewrite Jenkinsfiles as YAML workflows, replace plugins with Actions, migrate credentials |
| Jenkins → GitLab CI | Map stages to GitLab stages, replace plugins with CI components, migrate job configs |
| Travis CI → GitHub Actions | Similar YAML concepts; review every converted workflow |
| Azure DevOps → GitHub Actions | Variable groups → secrets/variables, service connections → OIDC |
| CircleCI → GitHub Actions | Orbs → marketplace Actions, config.yml → workflow YAML |

## Pipeline Design Principles

### Stages

A well-designed pipeline has clear stages:

```
┌─────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐
│  Build   │──▶│   Test   │──▶│   Scan   │──▶│  Stage   │──▶│  Deploy  │
│          │   │          │   │          │   │          │   │          │
│ Compile  │   │ Unit     │   │ SAST     │   │ Deploy   │   │ Canary   │
│ Package  │   │ Integ    │   │ DAST     │   │ to stage │   │ or B/G   │
│ Artifact │   │ E2E      │   │ SCA      │   │ Smoke    │   │ Monitor  │
└─────────┘   └──────────┘   └──────────┘   └──────────┘   └──────────┘
```

### Reuse Patterns

| Pattern | GitHub Actions | GitLab CI | Azure DevOps | Jenkins |
|---|---|---|---|---|
| **Reusable unit** | Reusable workflow, composite action | CI/CD component, include template | Template (YAML); task group (classic only) | Shared library |
| **Parameterization** | `inputs:` | `spec.inputs:` | `parameters:` | Method parameters |
| **Sharing** | Marketplace or org-private repos | CI/CD catalog | Task extensions | Shared library repo |

## Anti-Patterns

1. **"Works on my machine" CI** — CI environment must be reproducible. Pin all tool versions, use containers.
2. **Unparallelized pipelines** — Tests that can run concurrently should. Matrix/parallel jobs exist for this.
3. **No artifact versioning** — Every build should produce a versioned, immutable artifact. Don't rebuild for each environment.
4. **Secrets in logs** — Mask secrets, use `::add-mask::` or equivalent. Audit pipeline logs.
5. **No caching** — Downloading dependencies on every run wastes minutes. Cache aggressively.
6. **Manual approvals as the only gate** — Automated quality gates (tests, scans, coverage thresholds) should be the primary gate.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

CI/CD platforms rarely expose PQC settings; quantum exposure sits in the runner/agent image, the credentials pipelines hold, and the artifacts they sign.

- Always build runners and job images on OpenSSH 10+ / OpenSSL 3.5+ so `git`, `ssh`, and cloud CLIs negotiate hybrid ML-KEM key exchange; pipeline traffic carrying secrets is a harvest-now-decrypt-later target.
- Always prefer OIDC/workload identity federation to cloud providers over stored long-lived secrets.
- Keep artifact signing and provenance (cosign/Sigstore, SLSA attestations, GPG) on KMS-backed or keyless flows; signatures are classical today, so design for an algorithm swap.
- Self-hosted controllers with their own transport (Jenkins) need the most work; see the `jenkins` skill. Platform-specific notes live in the `github-actions`, `gitlab-ci`, `azure-devops`, and `circleci` skills; standards detail is in the security plugin's `pki` and `overview` skills.

## Reference Files

- `references/concepts.md` — CI/CD pipeline theory (stages, artifacts, caching, matrix builds, security scanning integration, deployment strategies). Read for architecture and comparison questions.

# GitHub Actions Architecture

## Event System

### Event Flow

```
GitHub Event (push, PR, etc.)
        │
        ▼
┌──────────────────┐
│  Event Matching  │  Match event type + filters (branches, paths, types)
└──────┬───────────┘
       │
┌──────▼───────────┐
│  Workflow Queue   │  Queue matching workflows for execution
└──────┬───────────┘
       │
┌──────▼───────────┐
│  Runner Dispatch  │  Assign jobs to available runners
└──────┬───────────┘
       │
┌──────▼───────────┐
│  Job Execution    │  Execute steps sequentially on the runner
└──────────────────┘
```

### Event Types and Contexts

| Category | Events | Context Data |
|---|---|---|
| **Code** | `push`, `pull_request`, `pull_request_target` | Commits, branch, diffs, PR metadata |
| **Release** | `release`, `create`, `delete` | Tag, release body, assets |
| **Issue** | `issues`, `issue_comment` | Issue body, labels, assignees |
| **Workflow** | `workflow_dispatch`, `workflow_call`, `workflow_run` | Inputs, caller context |
| **Schedule** | `schedule` | Cron expression, default branch context |
| **External** | `repository_dispatch` | Custom `client_payload` |

### pull_request vs pull_request_target

| Aspect | `pull_request` | `pull_request_target` |
|---|---|---|
| **Workflow and default checkout** | PR merge ref | Default branch of the base repo |
| **Secrets access** | No (forks) | Yes (base repo secrets) |
| **GITHUB_TOKEN** | Read-only (forks) | Base repo's permissions, can write |
| **Use case** | Safe CI for untrusted code | Labeling, commenting on fork PRs |
| **Cache** | Scoped to the merge ref | Read-only on default-branch scope |
| **Security risk** | Low | High — never run PR code with these permissions |

`pull_request_target` is blocked by default in public repositories since 2026-12-02 unless an Actions event policy allows it.

## Runner Architecture

### GitHub-Hosted Runner Lifecycle

1. **Provisioning** — Fresh VM created for each job (`ubuntu-slim` uses a container on a shared VM)
2. **Tool setup** — Pre-installed tools: Node, Python, Go, .NET, Docker, kubectl, Terraform, etc.
3. **Checkout** — Runner downloads repo code
4. **Step execution** — Steps run sequentially in the runner's shell
5. **Cleanup** — VM destroyed after job completes (ephemeral)

### Self-Hosted Runner Architecture

```
GitHub.com ◄──(long poll)──► Runner Application
                                    │
                              ┌─────▼─────┐
                              │  Listener  │  Polls for jobs
                              └─────┬─────┘
                                    │
                              ┌─────▼─────┐
                              │   Worker   │  Executes job steps
                              └─────┬─────┘
                                    │
                              ┌─────▼─────┐
                              │  Actions   │  Downloads and runs actions
                              └───────────┘
```

### Actions Runner Controller (ARC)

Kubernetes-based autoscaling for self-hosted runners, installed with two Helm charts (controller, then one release per runner scale set). Latest runner scale set chart: 0.15.1.

```bash
helm install arc --namespace arc-systems --create-namespace \
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set-controller

helm install arc-runner-set --namespace arc-runners --create-namespace \
  --set githubConfigUrl="https://github.com/ORG/REPO" \
  --set githubConfigSecret=my-github-app-secret \
  --set minRunners=1 --set maxRunners=20 \
  oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set
```

**How ARC scales:**
- A listener pod holds an HTTPS long poll to the Actions service (no inbound webhooks)
- On a `Job Available` message it patches the EphemeralRunnerSet replica count
- `minRunners: 0` scales to zero when idle
- Each runner pod takes one job and is then removed
- `runs-on` matches the scale set name or its labels (multiple labels since 0.14.0)

## Action Types

### JavaScript Actions

```yaml
# action.yml
name: My JS Action
inputs:
  token:
    required: true
runs:
  using: node24
  main: dist/index.js
```

- Fastest startup (no container pull)
- Cross-platform (Linux, Windows, macOS)
- Must bundle dependencies (ncc or esbuild)

### Docker Container Actions

```yaml
# action.yml
name: My Docker Action
runs:
  using: docker
  image: Dockerfile
```

- Runs in a container (isolation)
- Linux runners only (self-hosted needs Docker installed)
- Slower startup (image pull/build)
- Full control over environment

### Composite Actions

```yaml
# action.yml
runs:
  using: composite
  steps:
    - run: echo "step 1"
      shell: bash
    - uses: actions/setup-node@v7
```

- Compose multiple steps and actions
- No custom runtime needed
- Ideal for sharing setup patterns across workflows

## Workflow Reuse Model

```
                    ┌─────────────────────┐
                    │  Caller Workflow     │
                    │  (workflow_dispatch) │
                    └──────────┬──────────┘
                               │
                    ┌──────────▼──────────┐
                    │  Reusable Workflow   │
                    │  (workflow_call)     │
                    │  - inputs/outputs    │
                    │  - secrets           │
                    └──────────┬──────────┘
                               │
              ┌────────────────┼────────────────┐
              │                │                │
     ┌────────▼──────┐  ┌─────▼───────┐  ┌─────▼───────┐
     │  Job 1        │  │  Job 2      │  │  Job 3      │
     │  (uses: step) │  │  (matrix)   │  │  (deploy)   │
     └───────────────┘  └─────────────┘  └─────────────┘
```

### Reuse Hierarchy

| Level | Mechanism | Scope | Share Via |
|---|---|---|---|
| **Step** | Action (JS, Docker, Composite) | Single step | Marketplace, org repos |
| **Job** | Reusable workflow | Entire job | `uses: org/repo/.github/workflows/x.yml@v1` |
| **Template** | Workflow templates | Copied into new workflows | `.github` repository |

### Limitations of Reusable Workflows

- Max 10 levels of nesting and 50 unique reusable workflows per file (GHES: 4 and 20)
- Cannot pass environment variables from caller to reusable
- Secrets must be explicitly passed (or use `secrets: inherit`)
- Outputs limited to string values
- A called workflow can only keep or reduce the caller's `GITHUB_TOKEN` permissions

## Secrets and Variables Architecture

| Type | Scope | Encrypted | Use Case |
|---|---|---|---|
| **Secrets** (Actions) | Repo, Org, Environment | Yes (Libsodium sealed box) | API keys, passwords, tokens |
| **Variables** (Actions) | Repo, Org, Environment | No | Non-sensitive config (region, env name) |
| **GITHUB_TOKEN** | Workflow run | Auto-generated | GitHub API access, scoped by permissions |
| **OIDC token** | Job | Auto-generated | Cloud provider authentication |

### Secret Masking

- Secrets are automatically masked in logs (`***`)
- Use `::add-mask::value` to mask dynamic values
- Multi-line secrets are masked per-line
- Secrets are not passed to workflows triggered by forked PRs (security)

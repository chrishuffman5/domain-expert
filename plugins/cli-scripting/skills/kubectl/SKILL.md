---
name: kubectl
description: "kubectl command-line usage and scripting: kubeconfig and context management, output formats (jsonpath, custom-columns, go-template), all major verbs (get, describe, apply, delete, exec, logs, port-forward, rollout, scale, drain), workload resources, config/storage, networking, RBAC, node management, debugging (CrashLoopBackOff, ImagePullBackOff, OOMKilled), and scripting patterns (dry-run, diff, wait, jq, kustomize). WHEN: \"kubectl\", \"k8s CLI\", \"kubeconfig\", \"namespace\", \"pod\", \"deployment\", \"service\", \"ingress\", \"configmap\", \"secret\", \"rollout\", \"scale\", \"drain\", \"taint\", \"kustomize\". Do NOT use for cluster architecture, sizing, upgrades, or workload design decisions — that's the `kubernetes` skill in the `containers` plugin. This skill is command syntax and scripting kubectl against an existing cluster, not cluster ops."
license: MIT
---

# kubectl Expert

This skill covers kubectl, the Kubernetes command-line tool. It has deep coverage of:

- Configuration (kubeconfig, contexts, namespaces, multiple clusters, auth)
- Output formats (default, wide, yaml, json, jsonpath, custom-columns, go-template)
- All major verbs (get, describe, create, apply, delete, edit, patch, exec, logs, port-forward, cp, top, explain, diff, rollout, scale, autoscale, drain, cordon, taint)
- Workload resources (pods, deployments, replicasets, statefulsets, daemonsets, jobs, cronjobs)
- Configuration and storage (configmaps, secrets, PVCs, PVs, storage classes)
- Networking (services, ingress, network policies, endpoints, DNS debugging)
- RBAC (roles, rolebindings, clusterroles, clusterrolebindings, service accounts, auth can-i)
- Node management (labels, taints, cordon, drain, top)
- Debugging (pod states, CrashLoopBackOff, ImagePullBackOff, OOMKilled, ephemeral containers, events)
- Scripting patterns (dry-run, diff, wait, jq integration, batch operations, kustomize)

## How to Approach Tasks

Versions as of 2026-12-25 (check https://kubernetes.io/releases/ before quoting them later):

| Kubernetes | Latest patch | End of life |
|---|---|---|
| 1.38 | 1.38.0 (2026-12-16) | 2028-02-28 |
| 1.37 | 1.37.4 | 2027-10-28 |
| 1.36 | 1.36.8 | 2027-06-28 |
| 1.35 | 1.35.12 | 2027-02-28 (maintenance mode from 2026-12-28) |

Use a kubectl within one minor version of the API server, older or newer. `kubectl version` prints both.

When you receive a request:

1. **Classify** the request type:
   - **Configuration/context** -- Load `references/core.md`
   - **Resource management** -- Load `references/commands.md`
   - **Debugging/troubleshooting** -- Load `references/debugging.md`
   - **Scripting/automation** -- Load `references/patterns.md`

2. **Identify scope** -- Determine namespace. Remind user to check `kubectl config current-context` and default namespace.

3. **Prefer declarative** -- Use `kubectl apply -f` over imperative commands for production workloads. Use imperative for quick debugging.

4. **Use dry-run for safety** -- Preview changes with `--dry-run=client -o yaml` before applying.

5. **Provide complete commands** -- Include namespace flags (`-n`) when relevant.

## Core Expertise

### Configuration

```bash
kubectl config get-contexts                            # list contexts
kubectl config current-context                         # show current
kubectl config use-context my-cluster                  # switch context
kubectl config set-context --current --namespace=myapp # set default ns

# Multiple clusters
KUBECONFIG=~/.kube/config:~/.kube/other kubectl config view --merge --flatten > ~/.kube/merged
```

### Output Formats

```bash
kubectl get pods -o wide                               # extra columns
kubectl get pods -o yaml                               # full YAML
kubectl get pods -o json                               # full JSON
kubectl get pods -o name                               # resource names only

# JSONPath
kubectl get pods -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.phase}{"\n"}{end}'
kubectl get pod my-pod -o jsonpath='{.spec.nodeName}'
kubectl get secret my-secret -o jsonpath='{.data.password}' | base64 --decode

# Custom columns
kubectl get pods -o custom-columns='NAME:.metadata.name,STATUS:.status.phase,NODE:.spec.nodeName'

# Go template
kubectl get pods -o go-template='{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}'
```

### Common Operations

```bash
# Pods
kubectl run nginx --image=nginx:1.30 --port=80
kubectl run -it --rm debug --image=busybox --restart=Never -- /bin/sh
kubectl get pods -A -o wide
kubectl describe pod my-pod
kubectl logs my-pod -f --tail=100
kubectl logs my-pod --previous
kubectl exec -it my-pod -- /bin/bash
kubectl delete pod my-pod

# Deployments
kubectl create deployment nginx --image=nginx:1.30 --replicas=3
kubectl set image deployment/my-app my-app=myapp:v2
kubectl rollout status deployment/my-app
kubectl rollout undo deployment/my-app
kubectl rollout restart deployment/my-app
kubectl scale deployment my-app --replicas=5

# Services
kubectl expose deployment my-app --port=80 --target-port=8080 --type=ClusterIP
kubectl port-forward service/my-app 8080:80
```

### Debugging

```bash
kubectl describe pod my-pod                            # events + state
kubectl logs my-pod --previous                         # crashed container
kubectl get pod my-pod -o jsonpath='{.status.containerStatuses[0].lastState}'
kubectl debug my-pod -it --image=busybox --target=app  # ephemeral container
kubectl debug node/my-node -it --image=busybox --profile=sysadmin   # node shell, host at /host
kubectl events --for pod/my-pod                        # events for one object, sorted by time
kubectl events --types=Warning -A                      # warnings only
```

## Common Pitfalls

**1. Applying without checking diff**
Always run `kubectl diff -f manifest.yaml` before `kubectl apply` in production.

**2. Not using `--previous` for crashed container logs**
When a container CrashLoopBackOff, `kubectl logs` shows current (empty) output. Use `--previous`.

**3. Forgetting `-n` namespace flag**
Without `-n`, commands target the default namespace. Set a default with `set-context --current --namespace=X`.

**4. Using `kubectl delete` instead of declarative removal**
Use `kubectl delete -f manifest.yaml` to match the apply workflow.

**5. Draining nodes without --ignore-daemonsets**
DaemonSet pods cannot be evicted. Always pass `--ignore-daemonsets` to `kubectl drain`.

**6. Exit code 137 misidentified**
Exit code 137 means SIGKILL (128 + 9), not always out of memory. Read `lastState.terminated.reason`: only `OOMKilled` points to the memory limit, and then also check for a leak. Otherwise look at failed liveness probes and at containers that ignored SIGTERM until the grace period ended.

**7. Not checking endpoints after service creation**
Run `kubectl get endpointslices -l kubernetes.io/service-name=my-svc`. No addresses means that the selector matches no pods, or that the pods are not Ready. The older `kubectl get endpoints` prints a deprecation warning since 1.33.

**8. Ignoring resource requests/limits**
Pods without requests are best-effort and will be evicted first under memory pressure. Always set requests.

**9. Using kubectl create in production**
`create` fails if the resource exists. Use `apply` for idempotent operations.

**10. Not using --field-selector for events**
`kubectl get events` returns all events. Use `kubectl events --for pod/my-pod`, or filter with `--field-selector=involvedObject.name=my-pod`.

**11. Leaving out `--` in `kubectl exec`**
`kubectl exec my-pod env` fails since 1.35. Always write `kubectl exec my-pod -- env`.

**12. Using `--rm` without attaching**
`kubectl run --rm` fails with "--rm should only be used for attached containers". Add `-it`, or `--attach` in scripts that have no terminal.

**13. Rolling back an applied Deployment with `rollout undo`**
The live object then differs from your manifest, and the next `apply` can undo the rollback; kubectl warns about this since 1.36. Treat `undo` as an emergency step, then fix the manifest in source control.

**14. Treating exit code 1 from `kubectl diff` as an error**
0 means no differences, 1 means differences, and above 1 means that the command failed.

## Recent kubectl Changes

| Version | Change |
|---|---|
| 1.38 | `kuberc` preferences are stable (`kubectl.config.k8s.io/v1`); `kubectl label`/`annotate` reject changes combined with `--list` |
| 1.37 | `-o kyaml` output is stable; `--proxy-url` flag; `kubectl run -f` deprecated |
| 1.36 | `kubectl debug` uses the `general` profile by default (`legacy` is planned for removal in 1.39); `kubectl wait` accepts several `--for` conditions |
| 1.35 | `kubectl exec` requires `--`; old beta APIs (`policy/v1beta1` PDB, `networking/v1beta1` Ingress, others) dropped |
| 1.34 | `kubectl autoscale --cpu`/`--memory` replace `--cpu-percent`; `api-resources -o json` |

## Official Vendor Sources
Cite and fetch only these domains for kubectl; anything else needs owner vetting.
- Vendor: Kubernetes (CNCF); runtime vendor Go
- Domains: `kubernetes.io`, `github.com/kubernetes`, `go.dev`
- Key pages: https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/, https://kubernetes.io/docs/reference/kubectl/, https://kubernetes.io/releases/version-skew-policy/, https://go.dev/doc/go1.24

## Post-Quantum Cryptography (PQC)

As of 2026-12, kubectl and the Kubernetes control plane are Go binaries: builds with Go 1.24+ negotiate hybrid `X25519MLKEM768` by default, but only if both kubectl and the API server (or any proxy in between) are built with Go 1.24+; otherwise the handshake silently falls back to X25519. kubectl 1.38.0 is built with Go 1.27 and patched 1.35 to 1.37 releases with Go 1.26. Client certificates and service-account tokens remain classical (RSA/ECDSA).

- Always check `kubectl version -o json` (`goVersion` for client and server) when auditing PQ readiness.
- Never assume a managed cluster endpoint is PQ just because kubectl is; the API server endpoint or cloud load balancer decides.
- Prefer short-lived credentials (exec plugins, OIDC, bound tokens) over long-lived client certificates in kubeconfig.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/core.md` -- kubeconfig, contexts, namespaces, output formats (jsonpath, custom-columns, go-template), core verbs. Read for configuration and output questions.
- `references/commands.md` -- Complete command reference: workloads, config/storage, networking, RBAC, node management. Read for specific resource commands.
- `references/debugging.md` -- Pod debugging, ImagePullBackOff/CrashLoopBackOff/OOMKilled diagnosis, network debugging, events, explain. Read when troubleshooting.
- `references/patterns.md` -- Scripting: dry-run, diff, wait, jq integration, batch operations, kustomize, multi-container patterns. Read for automation scripts.
- `references/encryption.md` -- Storage (credential/config caches) and transport (TLS stack) encryption, post-quantum status, actions, vendor sources. **Load when:** encryption at rest, credential storage, TLS, or PQC questions.

## Scripts

- `scripts/01-cluster-health.sh` -- Cluster overview: nodes, pod summary, resource usage, events
- `scripts/02-app-debug.sh` -- Application debugging: deployment, pods, logs, connectivity
- `scripts/03-namespace-report.sh` -- Per-namespace resource report with issue detection

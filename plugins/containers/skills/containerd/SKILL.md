---
name: containerd
description: "Expert coverage of containerd across all supported versions: CRI implementation, snapshotter architecture, content store, namespaces, NRI plugin framework, Sandbox API, nerdctl CLI, and Kubernetes integration. Use for \"containerd\", \"nerdctl\", \"CRI\", \"snapshotter\", \"NRI\", \"Sandbox API\", \"containerd config\", \"ctr\", \"crictl\", \"containerd 2\"."
license: MIT
---

# containerd

This skill covers containerd 1.7 through 2.4, including:

- CRI (Container Runtime Interface) implementation for Kubernetes
- Snapshotter architecture (overlayfs, stargz, nydus, btrfs, zfs)
- Content-addressable store and metadata management
- containerd namespaces (resource isolation between clients)
- NRI (Node Resource Interface) plugin framework
- Sandbox API for Pod lifecycle management
- Transfer Service for content movement
- nerdctl (Docker-compatible CLI for containerd)
- containerd 2.x breaking changes and migration

## Release Support (as of 2026-12)

| Line | Latest | Status | End of life |
|---|---|---|---|
| 2.4 | 2.4.4 | Active | 2027-05-16 |
| 2.3 | 2.3.9 | LTS (recommended for production stability) | 2028-04-30 |
| 2.0 | 2.0.15 | LTS, extended support focused on Kubernetes 1.33 / GKE | March 2027 |
| 2.2 | 2.2.10 | End of life | 2026-11-06 |
| 2.1 | 2.1.9 | End of life | 2026-07-03 |
| 1.7 | 1.7.36 | End of life | 2026-09-30 |

Minor releases ship every 4 months (April, August, December); 2.5 is planned for 2027-01-06. Kubernetes pairing: 1.35 and 1.36 use 2.3.0+, 1.37 uses 2.4.0+ or 2.3.0+. Related tools: nerdctl 2.4.5, runc 1.6.1.

## How to Approach Tasks

1. **Classify** the request:
   - **CRI/Kubernetes** -- Load `references/architecture.md` for CRI plugin, runtime configuration, snapshotter setup
   - **Standalone usage** -- Guide using nerdctl or ctr CLI
   - **Plugin development** -- NRI plugin framework, Sandbox API
   - **Migration** -- containerd 1.7 to 2.x upgrade paths
   - **Performance** -- Snapshotter selection, lazy pulling, content store optimization

2. **Identify version** -- Determine containerd version. Key boundaries: v1.7 (Transfer Service), v2.0 (major breaking changes, config v3), v2.1 (Schema 1 removal, CRI pulls use the Transfer Service), v2.2 (mount manager, cgroup v1 deprecated), v2.3 (config v4, first LTS on the 4-month cadence), v2.4 (deprecated CRI/tracing options removed). If unclear, ask.

3. **Load context** -- Read `references/architecture.md` for deep architectural knowledge, and `references/versions/<v>.md` for 2.3 or 2.4 specifics.

4. **Analyze** -- Apply containerd-specific reasoning. containerd is a low-level runtime, not a user-facing tool like Docker.

5. **Recommend** -- Provide actionable guidance with config.toml snippets, CLI examples, and Kubernetes manifests.

## Core Architecture

```
Clients (dockerd, kubelet, nerdctl)
         | gRPC (CRI or containerd API)
  containerd daemon
    |-- Content Store (OCI layers, compressed blobs, content-addressable)
    |-- Metadata Store (BoltDB: images, containers, leases, snapshots)
    |-- Snapshotter (overlayfs, stargz, nydus, btrfs, native)
    |-- Runtime Service
    |     |-- containerd-shim-runc-v2 --> runc
    |     |-- containerd-shim-kata-v2 --> Kata Containers
    |     |-- containerd-shim-runsc-v1 --> gVisor
    |-- Transfer Service (image import/export)
    |-- NRI (Node Resource Interface plugins)
    +-- CRI Plugin (Kubernetes kubelet integration)
```

### Namespaces

containerd namespaces isolate resources between clients sharing the same containerd instance. These are **containerd-level namespaces**, not Linux kernel namespaces.

| Namespace | Client | Purpose |
|---|---|---|
| `moby` | Docker Engine | Docker's containers and images |
| `k8s.io` | Kubernetes kubelet | Kubernetes pods and images |
| `default` | ctr CLI | Default namespace for ctr commands |

```bash
ctr --namespace moby containers ls      # Docker's containers
ctr --namespace k8s.io containers ls    # Kubernetes containers
ctr --namespace k8s.io images ls        # Kubernetes images
```

This allows Docker and Kubernetes to share a single containerd instance without interference.

### Content Store

The content store is a content-addressable store of immutable blobs (image layers, manifests, configs):

```bash
# List content
ctr content ls

# Fetch image to content store (no unpack)
ctr content fetch docker.io/library/nginx:latest

# Content stored at:
# /var/lib/containerd/io.containerd.content.v1.content/blobs/sha256/
```

Content is immutable and shared across all namespaces. Garbage collection removes unreferenced content via leases.

## CRI Implementation

containerd's built-in CRI plugin is the standard Container Runtime Interface for Kubernetes. The kubelet communicates with containerd over a gRPC socket.

### Configuration (config.toml v3)

```toml
# /etc/containerd/config.toml (containerd 2.x; `version = 3` works on every 2.x line)
version = 3

[plugins.'io.containerd.cri.v1.images']
  snapshotter = "overlayfs"

  [plugins.'io.containerd.cri.v1.images'.pinned_images]
    sandbox = "registry.k8s.io/pause:3.10.2"

  [plugins.'io.containerd.cri.v1.images'.registry]
    config_path = "/etc/containerd/certs.d"

[plugins.'io.containerd.cri.v1.runtime'.containerd]
  default_runtime_name = "runc"

  [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc]
    runtime_type = "io.containerd.runc.v2"
    [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc.options]
      SystemdCgroup = true    # recommended on systemd hosts; must match the kubelet cgroup driver

  [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.kata]
    runtime_type = "io.containerd.kata.v2"

  [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.gvisor]
    runtime_type = "io.containerd.runsc.v1"
```

The 1.x plugin ID `io.containerd.grpc.v1.cri` no longer holds these settings in 2.x. Config version 4 (2.3+) keeps the CRI IDs above and moves `[grpc]`, `[ttrpc]`, `[debug]`, and metrics server settings into `io.containerd.server.v1.*` plugins. Older versions are migrated in memory at startup; `containerd config migrate` prints the latest form.

### Registry Mirror Configuration

```
/etc/containerd/certs.d/
  docker.io/
    hosts.toml:
      server = "https://registry-1.docker.io"
      [host."https://mirror.internal.example.com"]
        capabilities = ["pull", "resolve"]
  registry.internal:5000/
    hosts.toml:
      server = "http://registry.internal:5000"
      [host."http://registry.internal:5000"]
        capabilities = ["pull", "push", "resolve"]
```

### crictl (CRI Debugging CLI)

```bash
# crictl talks directly to the CRI endpoint
export CONTAINER_RUNTIME_ENDPOINT=unix:///run/containerd/containerd.sock

crictl pods                        # list pods
crictl ps                          # list containers
crictl images                      # list images
crictl logs <container-id>         # container logs
crictl inspect <container-id>      # container details
crictl stats                       # resource usage
crictl pull docker.io/library/nginx:latest
```

## Snapshotter Architecture

Snapshotters manage the layered filesystem for containers. They unpack image layers and present a union view to the container.

| Snapshotter | Mechanism | Use Case | Lazy Pull |
|---|---|---|---|
| overlayfs | Kernel OverlayFS | Default, general purpose | No |
| native | Bind mounts (copy) | Older kernels without OverlayFS | No |
| btrfs | Btrfs subvolumes | Btrfs filesystems | No |
| zfs | ZFS datasets | ZFS filesystems | No |
| stargz | eStargz format, lazy pulling | Large images, reduce startup time | Yes |
| nydus | RAFS format, lazy pulling | Large images | Yes |
| erofs | EROFS layer blobs under OverlayFS | Read-only image layers, dm-verity (2.3+) | No |
| devmapper, blockfile | Block devices | VM-based runtimes | No |

### Lazy Pulling (stargz / nydus)

Traditional image pull downloads and unpacks all layers before starting a container. Lazy pulling mounts the remote image and downloads layer content on-demand:

```bash
# Lazy pull with the stargz snapshotter (ctr-remote ships with stargz-snapshotter)
ctr-remote images rpull registry.example.com/nginx:esgz
ctr run --rm -t --snapshotter stargz registry.example.com/nginx:esgz mynginx /bin/sh

# Convert image to eStargz format
ctr-remote image optimize docker.io/library/nginx:latest \
  registry.example.com/nginx:esgz
```

**Benefits**: Container starts in seconds even with multi-GB images. Only accessed files are downloaded.
**Trade-off**: First file access may have latency; requires registry to stay available.

## NRI (Node Resource Interface)

NRI is a framework for domain-specific plugins that react to container lifecycle events. Enabled by default in containerd 2.0.

### Plugin Capabilities

- **CPU affinity/pinning**: Pin containers to specific CPU cores based on annotations
- **NUMA topology**: Allocate memory from the correct NUMA node
- **GPU/accelerator allocation**: Assign GPU devices to containers
- **Device injection**: Add custom devices to container specs
- **OCI hook injection**: Modify container OCI spec at creation time
- **Resource balancing**: Adjust resource limits based on node utilization

### How NRI Works

```
Container lifecycle event (CreateContainer, StartContainer, etc.)
  |
  containerd --> NRI broker --> NRI plugin (Unix socket)
  |                              |
  |                              +-- returns ContainerAdjustment
  |                                  (modified OCI spec, resources, devices)
  +-- applies adjustments to container
```

containerd 2.2 added WASM NRI plugins; 2.3 passes extended container status, seccomp policy, sysctls, and CDI devices to plugins.

### NRI Plugin Configuration

```toml
# /etc/containerd/config.toml
[plugins."io.containerd.nri.v1.nri"]
  disable = false
  socket_path = "/var/run/nri/nri.sock"
  plugin_path = "/opt/nri/plugins"
```

## Sandbox API

The Sandbox API provides explicit lifecycle management for Pod sandboxes, separating sandbox creation from container creation:

```
Traditional: CreatePodSandbox creates both the sandbox (pause container) and network namespace
Sandbox API: Sandbox lifecycle is explicit -- Create, Start, Update, Stop, Delete
```

This decoupling is critical for VM-based runtimes (Kata Containers, Firecracker) where the sandbox IS the VM:
- Sandbox creation starts the VM
- Container creation runs processes inside the VM
- Sandbox can be updated (resource adjustment) independently

containerd 2.0 added an Update endpoint for modifying sandbox spec, runtime, extensions, and labels on running sandboxes.

## Transfer Service

A unified API for moving content between stores, registries, and local archives. `ctr images pull`, `push`, `import`, and `export` use it, and CRI image pulls use it by default from 2.1:

```bash
ctr -n k8s.io images pull docker.io/library/nginx:latest
ctr -n k8s.io images export nginx.tar docker.io/library/nginx:latest
ctr -n k8s.io images import nginx.tar

# Transfer handles:
# - Registry authentication
# - Parallel layer downloads
# - Content verification (digest matching)
# - Decompression
# - Snapshotter integration
```

From 2.0.15, 2.3.9, and 2.4.4, pulls and pushes enforce a destination policy by default: redirects, token realms, and layer URLs cannot move to a different non-public IP class or downgrade from HTTPS to HTTP. Set `enforce_destination_policy = false` (transfer plugin) or `enforce_local_pull_destination_policy = false` (CRI local pulls) for report-only mode.

## nerdctl (Docker-compatible CLI)

nerdctl is the recommended user-facing CLI for containerd, providing Docker-compatible commands:

```bash
# Container lifecycle
nerdctl run -d --name nginx nginx:latest
nerdctl ps
nerdctl exec -it nginx bash
nerdctl logs nginx
nerdctl stop nginx && nerdctl rm nginx

# Image management
nerdctl build -t myapp:latest .
nerdctl push registry.example.com/myapp:latest
nerdctl pull registry.example.com/myapp:latest

# Compose
nerdctl compose up -d
nerdctl compose down

# Rootless: set up once, then run nerdctl as the unprivileged user
containerd-rootless-setuptool.sh install

# Snapshotter selection
nerdctl run --snapshotter stargz -d nginx:latest

# Image encryption (OCI)
nerdctl image encrypt --recipient jwe:public.pem myapp:latest myapp:encrypted

# Namespace selection
nerdctl --namespace k8s.io ps    # view Kubernetes containers
```

nerdctl is the recommended CLI for:
- Development and CI/CD with containerd
- Debugging Kubernetes node containers
- Edge computing (K3s, which bundles containerd)

## containerd 2.x Breaking Changes

| Area | Change | Migration |
|---|---|---|
| Config | Version 3 introduced (2.0), version 4 (2.3); older versions auto-migrate | `containerd config migrate` once rollback is no longer needed |
| Shims | shim v1 removed | Use `containerd-shim-runc-v2` |
| Storage | AUFS snapshotter removed | Switch to overlayfs |
| Images | Schema 1 disabled (2.0), removed (2.1) | Re-push as OCI/Docker schema 2 |
| API | Legacy v1 API surface removed | Update gRPC clients |
| cgroup | v1 deprecated (2.2); no support after May 2029 | Migrate to cgroup v2 |
| NRI | Enabled by default | Audit NRI plugins |
| CRI options (2.4) | `enable_cdi` and CNI `bin_dir` removed | Delete `enable_cdi`; use `bin_dirs` |

## Common Pitfalls

1. **Mixed config versions**: Writing 1.x plugin IDs (`io.containerd.grpc.v1.cri`) under `version = 3` or `4`. Use the 2.x IDs, and check the result with `containerd config dump`.
2. **SystemdCgroup not set**: On cgroup v2 systems with systemd, a `SystemdCgroup` value that does not match the kubelet cgroup driver makes the node unstable.
3. **Namespace confusion**: containerd namespaces are NOT Linux namespaces. Docker images are in "moby", K8s in "k8s.io". Querying the wrong namespace shows empty results.
4. **ctr vs nerdctl vs crictl**: `ctr` is the low-level debug CLI (not user-friendly). `nerdctl` is Docker-compatible. `crictl` is for Kubernetes CRI debugging. Use the right tool.
5. **Registry config path**: containerd 2.x uses `/etc/containerd/certs.d/` for registry mirrors, not inline config in config.toml.
6. **Schema 1 images**: Extremely old images will fail to pull on containerd 2.1+. Re-push in modern format.

## Version-specific guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 2.4 (Active) | `references/versions/2.4.md` | Removed CRI/tracing options, newly masked paths, destination policy |
| 2.3 (LTS) | `references/versions/2.3.md` | Config v4, upgrade path from 1.7, EROFS and NRI additions |

## Official Vendor Sources
Cite and fetch only these domains for containerd; anything else needs owner vetting.
- Vendor: containerd project (CNCF); Go toolchain (go.dev) for inherited TLS behavior
- Domains: `containerd.io`, `github.com/containerd`, `go.dev`
- Key pages: https://github.com/containerd/containerd/blob/main/docs/hosts.md, https://github.com/containerd/containerd/blob/main/go.mod

## Post-Quantum Cryptography (PQC)

As of 2026-12, containerd has no PQC setting or vendor statement. Registry pulls/pushes inherit Go `crypto/tls`, which in Go 1.24+ builds offers hybrid `X25519MLKEM768` by default. ocicrypt encrypted images wrap layer keys with RSA/EC/PGP only, and signatures stay classical.

- Always run supported containerd releases built with Go 1.24+ on every node, and verify registry endpoints with OpenSSL 3.5+ `s_client -groups X25519MLKEM768`. Why: older builds or registries silently fall back to classical key exchange.
- Never use `skip_verify` or `http://` mirrors in `hosts.toml`. Front non-PQC registries with a PQC-capable pull-through proxy.
- Never rely on ocicrypt image encryption for long-lived secrecy. Why: stored ciphertext is a direct harvest-now-decrypt-later target.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification, and interim hardening.

## Reference Files

Read these for implementation depth:

- `references/architecture.md` -- CRI internals, snapshotter details, NRI, namespaces, nerdctl, containerd 2.x changes. Read for architecture and Kubernetes integration questions.
- `references/versions/2.4.md`, `references/versions/2.3.md` -- Release dates, support end, headline and breaking changes, upgrade notes. Read for upgrades.
- `references/pqc-security.md` -- Post-quantum TLS inheritance (Go) for registry pulls, ocicrypt exposure, verification. Read for PQC/quantum-safe questions.
- `references/encryption.md` -- Storage and transport encryption baseline, PQ status, actions, vendor sources. Read for encryption-at-rest, TLS/mTLS, or quantum-safe questions.

---
name: runtimes
description: "Compares container runtimes -- Docker, Podman, and containerd -- to help select the right runtime for a use case. Use for \"container runtime\", \"Docker vs Podman\", \"which runtime\", \"containerd vs Docker\", \"OCI runtime\", \"daemonless\", \"rootless containers\", \"container engine\", \"runtime comparison\", \"crun vs runc\". Do NOT use for implementation questions about a specific runtime -- use the `docker`, `podman`, or `containerd` skill."
license: MIT
---

# Container Runtimes Overview

This skill covers container runtime technology selection. Use it to compare runtimes and architectures, then read a technology-specific skill for deep implementation questions.

## When to Use This Skill vs. a Technology Skill

**Use this skill when:**
- Comparing runtimes (Docker vs Podman vs containerd)
- Selecting a runtime for a new project or migration
- Understanding OCI standards and how runtimes relate
- Cross-runtime questions (rootless support, cgroup v2 compatibility)

**Read a technology skill when:**
- Docker-specific: Dockerfile optimization, Compose, BuildKit --> the `docker` skill
- Podman-specific: Quadlet, rootless setup, podman machine --> the `podman` skill
- containerd-specific: CRI configuration, snapshotters, NRI --> the `containerd` skill

## How to Approach Tasks

1. **Classify** the request: comparison, selection, migration, or architecture
2. **Gather context**: deployment target (dev/CI/production), OS (RHEL/Ubuntu/macOS/Windows), Kubernetes involvement, security requirements, team expertise
3. **Load** `references/concepts.md` for OCI fundamentals if the question involves standards or low-level runtime mechanics
4. **Analyze** with runtime-specific reasoning, not generic advice
5. **Recommend** with trade-offs and point to the appropriate technology skill

## Current Versions (as of 2026-12)

| Component | Latest | Support notes |
|---|---|---|
| Docker Engine | 29.10.2 | Compose 5.8.1, Buildx 0.39.1, BuildKit 0.35.2 |
| Podman | 6.2.1 | 5.8 is the LTS line, until 2027-06-07; Buildah 1.46.1, Skopeo 1.25.2 |
| containerd | 2.4.4 | LTS: 2.3 until April 2028, 2.0 until March 2027; 1.7, 2.1 and 2.2 are end of life |
| nerdctl / runc / crun | 2.4.5 / 1.6.1 / 1.32 | |

## Runtime Architecture Comparison

### Execution Models

```
Docker:      CLI --> dockerd (daemon) --> containerd --> shim --> runc
Podman:      CLI --> conmon --> crun/runc (no daemon)
containerd:  Client (kubelet/nerdctl) --> containerd --> shim --> runc
```

### Docker Engine
- **Architecture**: Client-server with a long-running daemon (`dockerd`) that delegates to containerd
- **Strengths**: Largest ecosystem, BuildKit for builds, Docker Compose, Docker Desktop, extensive documentation
- **Weaknesses**: Daemon is a single point of failure, daemon runs as root by default, Docker Desktop licensing for large organizations
- **Best for**: Development workflows, CI/CD pipelines, teams already invested in Docker tooling

### Podman
- **Architecture**: Daemonless, fork/exec model -- each `podman` invocation spawns processes directly
- **Strengths**: Rootless by design, native systemd integration (Quadlet), Kubernetes YAML generation, no daemon SPOF, Apache 2.0 license
- **Weaknesses**: Smaller ecosystem, some Docker Compose compatibility gaps, macOS/Windows requires a Linux VM (`podman machine`)
- **Best for**: RHEL/Fedora production servers, security-sensitive environments, systemd-managed services

### containerd
- **Architecture**: Minimal daemon focused on container execution and image management, no build tools
- **Strengths**: CNCF graduated, Kubernetes CRI native, lightweight, snapshotter architecture, NRI plugin system
- **Weaknesses**: No built-in build capability (use BuildKit separately), lower-level CLI (`ctr`), requires nerdctl for Docker-compatible UX
- **Best for**: Kubernetes nodes (CRI backend), minimal runtime footprint, custom container platforms

## Decision Matrix

| Requirement | Docker | Podman | containerd |
|---|---|---|---|
| Development workflow | Best | Good | Fair (nerdctl) |
| CI/CD builds | Best (BuildKit) | Good | Fair (external BuildKit) |
| Kubernetes CRI | N/A (uses containerd) | N/A (use CRI-O) | Best |
| Rootless production | Supported | Best | Supported |
| systemd integration | Restart policies | Best (Quadlet) | Unit files |
| RHEL/Fedora default | Available | Default | Available |
| macOS/Windows dev | Docker Desktop | podman machine | nerdctl + Lima |
| Image building | BuildKit (built-in) | Buildah (integrated) | External BuildKit |
| Multi-arch builds | `docker buildx` | `podman build --platform` | BuildKit |
| License (commercial) | Engine: Apache 2.0, Desktop: paid for large orgs | Apache 2.0 | Apache 2.0 |
| Pod support | No (Compose only) | Yes (K8s-compatible) | Via CRI |

## OCI Runtime Selection

The OCI runtime is the low-level component that creates containers. All three engines support swapping runtimes:

| Runtime | Language | Strengths | Use Case |
|---|---|---|---|
| runc | Go | OCI reference implementation, widest compatibility | Default for Docker/containerd |
| crun | C | Faster startup, lower memory | Default for Podman, performance-critical |
| youki | Rust | Memory safety, growing ecosystem | Experimental alternative |
| gVisor (runsc) | Go | Application kernel sandbox, syscall filtering | Multi-tenant, untrusted workloads |
| Kata Containers | Go/Rust | VM-isolated containers, hardware-level isolation | Strict isolation requirements |

## Migration Patterns

### Docker to Podman
- CLI is nearly identical (`alias docker=podman` works for most commands)
- Docker Compose files work via `podman compose`, which calls an external provider (`docker-compose` or `podman-compose`)
- Dockerfiles work unchanged with `podman build`
- Key differences: no daemon socket, rootless by default, Quadlet replaces restart policies
- Watch for: volume SELinux labels (`:z`/`:Z`), networking stack differences (Netavark, nftables only since Podman 6)

### Docker to containerd (Kubernetes)
- Kubernetes dropped dockershim in 1.24; containerd is the standard CRI
- Images are fully compatible (OCI format)
- CLI migration: `docker` commands map to `nerdctl` or `crictl` for debugging
- containerd namespaces separate Docker ("moby") from Kubernetes ("k8s.io") when both coexist

## Common Pitfalls

1. **Assuming Docker == containers**: Docker is one implementation. OCI standards ensure image and runtime portability across all engines.
2. **Ignoring cgroup v2**: Modern distros default to cgroup v2. cgroup v1 is a blocker now: Podman 6 dropped it, the kubelet refuses to start on it by default since Kubernetes 1.35, and Docker deprecates it.
3. **Rootless != rootful permissions**: Rootless containers cannot bind ports < 1024 (unless `net.ipv4.ip_unprivileged_port_start` is lowered), use macvlan/ipvlan, or access host devices without configuration.
4. **Docker Desktop licensing**: Free for small businesses, education, and personal use. Organizations > 250 employees or > $10M revenue require a paid subscription.
5. **Mixing runtimes on Kubernetes**: Use one CRI implementation per node. Do not mix containerd and CRI-O on the same node.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, container runtimes (Docker, Podman, containerd, CRI-O) are Go programs whose registry and API TLS inherit Go `crypto/tls`. Go 1.24+ builds offer hybrid `X25519MLKEM768` by default; the Docker CLI does so only from 29.10.2. Mirantis Container Runtime 29.6.1+ is the only runtime found with explicit PQC controls (`CC_PQC_TLS_MODE`). Image signatures (DCT, cosign, Notation, GPG) and ocicrypt key wrapping remain classical.

- Always check the runtime's Go version and the registry's TLS front end. Why: both ends must support ML-KEM, or pulls fall back to classical key exchange.
- Always sign with KMS-backed keys for algorithm agility. Never rely on encrypted images for long-term secrecy.
- See the PQC sections of the `docker`, `podman`, and `containerd` skills for verification and hardening.

## Related Skills

Read these for deep implementation expertise:

- `docker` -- Docker Engine, Dockerfile, Compose, BuildKit, networking, security (version-specific guidance for 29.x in `references/versions/29.md`)
- `podman` -- Podman, rootless, Quadlet, pods, podman machine (version-specific guidance for 5.8, 6.0 and 6.2 in its `references/versions/`)
- `containerd` -- containerd, CRI, snapshotters, NRI, nerdctl (version-specific guidance for 2.3 and 2.4 in its `references/versions/`)

## Reference Files

- `references/concepts.md` -- OCI spec, Linux namespaces, cgroups, union filesystems, image format, registries. Read for "how do containers work" questions.

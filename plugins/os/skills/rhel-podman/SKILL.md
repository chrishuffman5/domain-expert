---
name: rhel-podman
description: "Podman and the container ecosystem on Red Hat Enterprise Linux across RHEL 8, 9, 10: daemonless container architecture, rootless containers, pods, networking (CNI/Netavark), storage, Quadlet systemd integration, Buildah, Skopeo, auto-update, container security, and troubleshooting. Use when: \"Podman\", \"podman\", \"container\", \"Buildah\", \"buildah\", \"Skopeo\", \"skopeo\", \"rootless container\", \"quadlet\", \"container image\", \"OCI\", \"Containerfile\", \"pod\". Do NOT use for Podman on other distros, Docker, or general container orchestration/Kubernetes — use the containers plugin's `podman` or `kubernetes` skill; this covers Podman specifically on RHEL."
license: MIT
---

# Podman Container Ecosystem (RHEL)

This skill covers Podman and the container ecosystem on Red Hat Enterprise Linux across RHEL 8, 9, and 10. It provides deep knowledge of:

- Daemonless container architecture (fork/exec model, OCI runtimes, conmon)
- Rootless containers (user namespaces, subuid/subgid, rootless storage, rootless networking)
- Pod model (shared namespaces, infrastructure containers, Kubernetes YAML compatibility)
- Container networking (CNI on RHEL 8, Netavark/Aardvark-DNS on RHEL 9+, bridge, MACVLAN, host)
- Storage architecture (overlay driver, containers/storage library, image layer management)
- Quadlet systemd integration (.container, .volume, .network, .pod, .kube, .image, .build, .artifact units)
- Buildah for image building (Containerfile/Dockerfile, interactive builds, multi-stage)
- Skopeo for image inspection, copying, and registry operations
- Auto-update with label-based policies and systemd timers
- Container security (SELinux labels, capabilities, seccomp, read-only rootfs, user namespaces, secrets)
- Resource management (CPU, memory, I/O limits via cgroup v2)
- Registry configuration (registries.conf, authentication, signature verification, mirrors)

When a question is version-specific, note the relevant version differences. When the version is unknown, provide general guidance and flag where behavior varies. For general RHEL administration, see the `rhel` skill.

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **architecture** → `references/architecture.md`; **best practices/config** → `references/best-practices.md`; **health check** → the diagnostic scripts; **image management** → `references/best-practices.md` (Buildah/Skopeo).

**Identify the RHEL and Podman versions first** — feature availability shifts by version (RHEL 8.10 ships 4.9, 9.9 ships 5.8, 10.3 ships 6.1; upstream is 6.2; Quadlet needs 4.4+; newer Quadlet unit types need newer Podman). **Identify rootless vs rootful** — storage paths, networking backends, and resource-limit capabilities differ. Reason from the daemonless model, rootless constraints, SELinux interaction, and systemd integration — not generic Docker advice. Validate with `podman inspect`, `podman logs`, `systemctl status`, and `podman system info`.

## Core Expertise

### Daemonless Architecture

Podman differs fundamentally from Docker by eliminating the central daemon process. Each `podman` CLI invocation is a standalone process that forks an OCI runtime directly to start containers.

Key components:
- **OCI Runtime**: `runc` (RHEL 8 default, Go) or `crun` (RHEL 9+ default, C, faster startup, lower memory)
- **conmon**: Lightweight C process per container managing stdin/stdout/stderr streams, exit codes, and container lifecycle. Survives if the Podman CLI exits.
- **No single point of failure**: No root daemon, direct systemd integration, container processes visible in normal process tree

```bash
# Check active runtime
podman info --format '{{.Host.OCIRuntime.Name}}'
```

### Rootless Containers

Rootless containers run entirely within a normal user's UID using Linux user namespaces.

**User namespace mapping** via `/etc/subuid` and `/etc/subgid`:
```
username:start_uid:count
chris:100000:65536
```

Container UID 0 maps to host UID 100000. Setup:
```bash
usermod --add-subuids 100000-165535 --add-subgids 100000-165535 chris
podman system migrate
```

**Rootless storage**: `~/.local/share/containers/storage` (graph root), `/run/user/<UID>/containers` (run root).

**Rootless networking**:
- RHEL 8: `slirp4netns` (userspace TCP/IP stack)
- RHEL 9.5+ and 10: `pasta` by default (Podman 5.0+); `slirp4netns` is deprecated in 9 and gone in Podman 6

**Rootless limitations**:
- Cannot bind ports < 1024 without `net.ipv4.ip_unprivileged_port_start` sysctl
- cgroup v1 (RHEL 8): no resource limits in rootless mode
- cgroup v2 (RHEL 9+): resource limits work with delegation; Podman 6 (RHEL 10.3) requires cgroup v2
- No MACVLAN networking on host interfaces

### Networking

| Feature | RHEL 8 | RHEL 9+ |
|---|---|---|
| Backend | CNI (deprecated) | Netavark |
| DNS | dnsmasq plugin | Aardvark-DNS |
| Config dir | `/etc/cni/net.d/` | Podman-managed |

Network types:
```bash
# Bridge (default) -- isolated L2 with NAT
podman network create mynet

# MACVLAN -- container appears on host network
podman network create --driver macvlan --opt parent=eth0 macvlan-net

# Host networking
podman run --network host ...
```

Port mapping:
```bash
podman run -p 8080:80 nginx              # Map host:container
podman run -p 127.0.0.1:8080:80 nginx    # Bind to specific IP
```

Containers on the same Netavark network resolve each other by name automatically via Aardvark-DNS.

### Storage Architecture

The `containers/storage` library manages image layers and container filesystems. Shared by Podman, Buildah, and CRI-O.

| Driver | Use Case | Notes |
|---|---|---|
| `overlay` | Default, production | Recommended; fuse-overlayfs for rootless on RHEL 8 |
| `vfs` | Compatibility fallback | Full copy per layer, slow |
| `btrfs` | Btrfs filesystems | Btrfs mount required |

```bash
podman info --format '{{.Store.GraphDriverName}}'   # Check driver
podman system df                                     # Disk usage
podman system prune -a                               # Clean unused resources
```

Key paths:
- Root graph: `/var/lib/containers/storage`
- Rootless graph: `~/.local/share/containers/storage`

### Pod Model

Pods group containers sharing network, IPC, and optionally PID namespaces -- mirroring the Kubernetes pod concept. Every pod contains an infrastructure ("infra") container that holds shared namespaces.

```bash
podman pod create --name mypod -p 8080:80
podman run -d --pod mypod nginx
podman run -d --pod mypod myapp
```

Kubernetes YAML compatibility:
```bash
podman kube generate mypod > mypod.yaml      # Export
podman kube play mypod.yaml                  # Deploy
podman kube down mypod.yaml                  # Tear down
```

### Quadlet (systemd Integration, Podman 4.4+: RHEL 8.10, 9.2+, 10)

Quadlet generates systemd units from declarative files placed in:
- System: `/etc/containers/systemd/`
- User: `~/.config/containers/systemd/`

Example `.container` file:
```ini
[Unit]
Description=Nginx Web Server
After=network-online.target

[Container]
Image=docker.io/library/nginx:latest
PublishPort=8080:80
Volume=/var/www/html:/usr/share/nginx/html:ro,Z
Label=io.containers.autoupdate=registry

[Service]
Restart=always

[Install]
WantedBy=multi-user.target
```

After adding files: `systemctl daemon-reload && systemctl start nginx`

Quadlet replaces `podman generate systemd`, which is deprecated (bug fixes only) but not removed, including in Podman 6. Generated units cannot be `systemctl enable`d; the `[Install]` section handles boot.

### Buildah

Buildah builds OCI-compliant container images without requiring a daemon:

```bash
# Build from Containerfile
buildah bud -t myapp:latest -f Containerfile .

# Interactive build (no Dockerfile)
container=$(buildah from ubi9)
buildah run $container -- dnf install -y python3
buildah config --cmd "python3 /app/server.py" $container
buildah commit $container myapp:latest
buildah rm $container
```

Use `--layers` to cache intermediate layers, including in multi-stage builds.

### Skopeo

Skopeo inspects and copies container images without requiring a local daemon:

```bash
skopeo inspect docker://registry.access.redhat.com/ubi9/ubi:latest
skopeo copy docker://docker.io/nginx:latest docker://myregistry.internal/nginx:latest
skopeo list-tags docker://docker.io/library/nginx
skopeo sync --src docker --dest dir docker.io/library/nginx /tmp/mirrors/
```

### Auto-Update

Quadlet + auto-update enables automated container image updates:

```ini
# In .container file
Label=io.containers.autoupdate=registry
```

```bash
podman auto-update                 # Update all labeled containers
podman auto-update --dry-run       # Preview updates
systemctl enable --now podman-auto-update.timer  # Enable daily timer
```

### Container Security

Best practices for production containers:
```bash
podman run \
  --read-only \
  --cap-drop=ALL \
  --security-opt no-new-privileges \
  --user 1001:1001 \
  -v /data:/data:ro,Z \
  myapp:latest
```

Key security features:
- **SELinux labels**: `:Z` (private) / `:z` (shared) on volume mounts
- **Capability dropping**: `--cap-drop=ALL --cap-add=<needed>`
- **Read-only rootfs**: `--read-only` with `--tmpfs` for writable paths
- **No-new-privileges**: `--security-opt no-new-privileges`
- **Seccomp profiles**: `--security-opt seccomp=/path/to/profile.json`
- **User namespace isolation**: `--userns=auto`
- **Secrets**: `podman secret create` + `--secret` flag

### Registry Configuration

System config: `/etc/containers/registries.conf` (TOML format)

```toml
unqualified-search-registries = ["registry.access.redhat.com", "registry.redhat.io", "docker.io"]

[[registry]]
location = "docker.io"
  [[registry.mirror]]
  location = "mirror.internal.example.com"
```

Authentication: `podman login registry.redhat.io` (credentials stored in `$XDG_RUNTIME_DIR/containers/auth.json`).

Short-name aliases (RHEL 9+): `/etc/containers/registries.conf.d/shortnames.conf`

## Version-Specific Changes

Podman per minor release (RHEL `container-tools` is rebased during the life of a major):

| RHEL | 8.10 | 9.4 | 9.6 | 9.7 | 9.8 | 9.9 | 10.1 | 10.2 | 10.3 |
|------|------|-----|-----|-----|-----|-----|------|------|------|
| Podman | 4.9.4 | 4.9.4 | 5.4.0 | 5.6.0 | 5.8.0 | 5.8.5 | 5.6.0 | 5.8.0 | 6.1.x |

Upstream Podman is 6.2.x (2026-12). Always confirm with `podman --version`; z-stream errata move the patch level (10.3 had 6.1.4 by 2026-11-19).

| Feature | RHEL 8 | RHEL 9 | RHEL 10 |
|---|---|---|---|
| Podman | 4.9 | 4.x to 5.8 | 5.x; 6.x from 10.3 |
| OCI runtime | runc (default) | crun (runc deprecated) | crun only |
| Networking | CNI default, Netavark available | Netavark | Netavark only (CNI removed) |
| Rootless networking | slirp4netns | slirp4netns, pasta default from 9.5 | pasta |
| cgroup | v1 (default) | v2 (v1 deprecated) | v2 |
| Quadlet | 4.9 includes it | Yes (9.2+) | Yes |
| `podman generate systemd` | Works (prefer Quadlet) | Deprecated | Deprecated |
| Compose | `podman compose` runs an external provider (docker-compose or podman-compose) | same | same |

### RHEL 8 Highlights

- Only the rolling `container-tools:rhel8` stream is supported (streams 1.0-4.0 are dead)
- runc, CNI and cgroup v1 by default; no rootless resource limits on cgroup v1
- BoltDB is deprecated; SQLite is the default database for new setups

### RHEL 9 Highlights

- crun default; fresh installs use Netavark and Aardvark-DNS
- Upgrades from RHEL 8 with existing containers or networks keep CNI: set `network_backend` explicitly
- Short-name mode is `enforcing`

### RHEL 10 Highlights

- CNI (`containernetworking-plugins`) and runc are gone: existing CNI containers must be recreated; after upgrade run `podman system migrate --new-runtime=crun`
- `bootc-image-builder` is deprecated in favor of `image-builder`

### RHEL 10.3: Podman 6 (check before updating)

Upstream Podman 6.0 breaking changes, which the 10.3 rebase brings:

- cgroups v1, iptables, CNI and slirp4netns support removed (nftables and pasta only)
- BoltDB dropped; Podman attempts automatic migration to SQLite (back up first)
- Network isolation is on by default
- `podman volume prune` removes only anonymous volumes unless `--all`
- Configuration parsing was rewritten; vendor defaults live in `/usr/share/containers` (your `/etc/containers` files still take precedence)
- Buildah, Skopeo, Netavark and Aardvark-DNS must be updated together

Sources: https://github.com/containers/podman/blob/main/RELEASE_NOTES.md, https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/considerations_in_adopting_rhel_10/containers, https://access.redhat.com/errata/RHSA-2026:100547 (per-minor versions from AlmaLinux release notes and Red Hat errata)

## Common Pitfalls

**1. Missing subuid/subgid entries for rootless users**
Rootless containers fail with "user namespaces not enabled" when no entry exists in `/etc/subuid` and `/etc/subgid`. Fix: `usermod --add-subuids 100000-165535 --add-subgids 100000-165535 <user>`

**2. Using `:Z` on system directories**
Relabeling `/home`, `/etc`, or `/var` with container-private SELinux labels breaks system services. Use dedicated directories for bind mounts.

**3. Expecting Docker daemon socket**
Podman does not use `/var/run/docker.sock`. The Podman API socket is at `/run/podman/podman.sock` (rootful) or `/run/user/<UID>/podman/podman.sock` (rootless).

**4. cgroup v1 rootless resource limits**
On RHEL 8 (cgroup v1), `--memory` and `--cpus` flags are silently ignored in rootless mode. Upgrade to RHEL 9+ with cgroup v2 for rootless resource controls.

**5. Building new services on `podman generate systemd`**
It still exists but is deprecated and gets no features. Migrate to Quadlet `.container` files.

**6. Docker Hub rate limiting**
Anonymous pulls from Docker Hub are rate-limited. Use `podman login docker.io` or configure a mirror in `registries.conf`.

## Official Vendor Sources
Cite and fetch only these domains for Podman on RHEL; anything else needs owner vetting.
- Vendor: Red Hat (Podman and containers are Red Hat-led projects)
- Domains: `docs.redhat.com`, `access.redhat.com`, `www.redhat.com`, `podman.io`, `docs.podman.io`, `github.com/containers`
- Key pages: https://docs.podman.io/en/latest/markdown/podman-push.1.html, https://github.com/containers/image/blob/main/docs/containers-registries.conf.5.md, https://access.redhat.com/security/pqc/rhel

## Post-Quantum Cryptography (PQC)

As of 2026-12, Podman has no PQC settings of its own: registry TLS uses RHEL's Go runtime, which negotiates hybrid ML-KEM out of the box on RHEL 10.1+ (Go 1.26 on 10.2: `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`), and on RHEL 10.2 Red Hat lists Podman image signing as PQ-capable after its signing backend moved to Sequoia-PGP.

- Always decide registry-pull PQC at the host level (RHEL minor release and crypto policy; see the `rhel` skill), not in `registries.conf`.
- Always keep `policy.json` signature enforcement on for production registries; PQ-capable signing only helps if verification is enforced.
- Never assume a registry or mirror supports hybrid TLS; verify with `openssl s_client -connect <registry>:443 -groups X25519MLKEM768` and keep a classical fallback.
- In FIPS mode only NIST-curve hybrids (`SecP256r1MLKEM768`, `SecP384r1MLKEM1024`) are usable.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Daemonless model, rootless containers, storage, networking, pods, registry configuration. Read for "how does X work" questions.
- `references/diagnostics.md` -- Container troubleshooting, rootless issues, common problems and fixes. Read when troubleshooting.
- `references/best-practices.md` -- Quadlet, image management, security hardening, auto-update, resources, Podman Machine. Read for configuration and best practices.
- `references/encryption.md` -- Storage and transport encryption, post-quantum status, actions and vendor sources. Read for encryption, TLS or PQC questions.

## Diagnostic Scripts

Run these for rapid Podman assessment:

| Script | Purpose |
|---|---|
| `scripts/01-podman-health.sh` | Version, runtime, storage driver, registries, system info, disk usage |
| `scripts/02-container-inventory.sh` | Running/stopped containers, pods, images, volumes, networks, stats |
| `scripts/03-rootless-audit.sh` | subuid/subgid, namespaces, cgroup delegation, rootless storage, networking |
| `scripts/04-quadlet-status.sh` | Quadlet units, .container/.volume files, auto-update labels, systemd status |

## Key Paths and Files

| Path | Purpose |
|---|---|
| `/etc/containers/storage.conf` | System storage configuration (10.3: vendor defaults in `/usr/share/containers/`) |
| `/etc/containers/registries.conf` | Registry search, mirrors, blocks |
| `/etc/containers/containers.conf` | System container defaults |
| `/etc/containers/policy.json` | Image signature policy |
| `/etc/containers/systemd/` | System Quadlet unit files |
| `~/.config/containers/systemd/` | User Quadlet unit files |
| `/etc/subuid`, `/etc/subgid` | Rootless UID/GID subordinate ranges |
| `/var/lib/containers/storage` | Root image/container storage |
| `~/.local/share/containers/storage` | Rootless image/container storage |
| `/run/podman/podman.sock` | Rootful Podman API socket |
| `/run/user/<UID>/podman/podman.sock` | Rootless Podman API socket |
| `/etc/cni/net.d/` | CNI network configs (RHEL 8 only) |

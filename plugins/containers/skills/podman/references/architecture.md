# Podman Architecture

## Daemonless Execution Model

### Process Lifecycle

```
User invokes: podman run myimage
  |
  podman (CLI process)
  |-- resolves image (containers/image library)
  |-- creates container spec (OCI runtime spec)
  |-- creates conmon process
  |     |
  |     conmon (container monitor)
  |     |-- creates crun/runc process
  |     |     |
  |     |     crun --> sets up namespaces, cgroups, seccomp --> exec container process
  |     |
  |     |-- monitors container stdout/stderr
  |     |-- captures exit code
  |     |-- stays alive for container lifetime
  |
  podman CLI exits (container continues running via conmon)
```

**Key insight**: After `podman run -d`, the `podman` CLI process exits. The container runs under `conmon`, which is a small C program that monitors the container process. This is fundamentally different from Docker, where the container runs under the daemon.

### conmon (Container Monitor)

conmon is a minimal C program (~1 MB) that:
- Forks the OCI runtime (crun/runc) to create the container
- Holds the container's terminal pty (if applicable)
- Captures stdout/stderr to log files
- Monitors the container process and records exit status
- Handles `podman attach` and `podman logs` by reading log files
- Stays alive as long as the container runs
- Allows `podman` CLI to exit without affecting the container

### crun vs runc

| Aspect | crun | runc |
|---|---|---|
| Language | C | Go |
| Speed | Faster (about half the time in crun's 100-run `/bin/true` benchmark) | Slower |
| Memory footprint | Much lower | Higher |
| cgroup v2 | Supported | Supported |
| User namespace | Full support | Full support |
| Default in | Podman, CRI-O | Docker, containerd |
| OCI compliant | Yes | Yes (reference implementation) |

Most distributions ship Podman with crun as the runtime because it starts faster and uses less memory.

## Networking: Netavark + Aardvark-DNS

### Netavark Architecture

Netavark is a Rust-based network stack purpose-built for Podman. It arrived in 4.0 and is the only backend since 6.0 (CNI removed):

```
podman --> Netavark (network setup)
             |-- Creates bridge networks (Linux bridge + veth pairs)
             |-- Configures nftables (or firewalld) rules for port mapping; iptables removed in 6.0
             |-- Manages macvlan/ipvlan networks
             |-- Handles firewall rules per container
             |
             +-- Aardvark-DNS (DNS resolution)
                  |-- Per-network DNS server
                  |-- Resolves container names to IPs
                  |-- Supports aliases and network-scoped DNS
```

### Network Types

```bash
# Default bridge (automatic)
podman network create mynet

# Bridge with custom subnet
podman network create \
  --subnet 172.20.0.0/16 \
  --gateway 172.20.0.1 \
  mynet

# Macvlan (rootful only)
podman network create -d macvlan \
  --subnet 192.168.1.0/24 \
  --gateway 192.168.1.1 \
  -o parent=eth0 \
  macvlan-net
```

### Rootless Networking

In rootless mode, Podman cannot modify the host firewall or create host veth pairs. It uses pasta (slirp4netns exists only on 5.x and older):

```
Rootless: podman --> pasta --> container network namespace
                      |
                  Translates between host and container
                  using unprivileged network namespace operations
```

**pasta** (default since 5.0): connects the container network namespace to the host without privileges.

**Rootless bridge networks** forward ports with `rootlessport` by default, which does not preserve client source IPs. `rootless_port_forwarder="pasta"` under `[network]` preserves them (experimental as of 2026-12, needs a passt build that ships `pesto`).

Since 6.0, network isolation between bridge networks is on by default.

## Storage Architecture

### containers/storage Library

Podman uses the `containers/storage` library for layered image and container storage:

```
Storage root:
  Rootful: /var/lib/containers/storage/
  Rootless: ~/.local/share/containers/storage/

Directory structure:
  overlay-images/       <-- image metadata (manifests, configs)
  overlay-layers/       <-- layer metadata
  overlay/              <-- actual layer filesystems
    <layer-id>/
      diff/             <-- layer content
      merged/           <-- union mount (when container running)
      upper/            <-- writable layer (container)
      work/             <-- overlayfs work directory
  volumes/              <-- named volumes
```

### Storage Drivers

| Driver | Mechanism | Notes |
|---|---|---|
| overlay | OverlayFS (kernel) | Default; native rootless needs kernel 5.12.9+ |
| overlay + fuse-overlayfs | FUSE mount program | Rootless on older kernels |
| btrfs | Btrfs subvolumes | Native CoW |
| zfs | ZFS datasets | Enterprise features |
| vfs | Simple copy | No CoW, slow, works everywhere |

### Configuration

```toml
# /etc/containers/storage.conf (rootful)
# ~/.config/containers/storage.conf (rootless)

[storage]
driver = "overlay"
runroot = "/run/containers/storage"
graphroot = "/var/lib/containers/storage"

[storage.options.overlay]
mount_program = "/usr/bin/fuse-overlayfs"   # only needed for rootless on old kernels
mountopt = "nodev,metacopy=on"
```

## containers.conf Configuration

Global Podman configuration. 6.0 rewrote config-file parsing: a user `containers.conf`, `storage.conf` or `registries.conf` replaces the `/etc` and `/usr/share` main file, while `*.conf.d/` drop-ins still layer on top. Put partial overrides in drop-ins.

```toml
# /etc/containers/containers.conf (system)
# ~/.config/containers/containers.conf (user)

[containers]
default_capabilities = [
  "CHOWN", "DAC_OVERRIDE", "FOWNER", "FSETID",
  "KILL", "NET_BIND_SERVICE", "SETFCAP", "SETGID",
  "SETPCAP", "SETUID", "SYS_CHROOT"
]
log_driver = "k8s-file"          # or journald
pids_limit = 2048
userns = "host"                   # or "auto"
ipcns = "private"
seccomp_profile = "/usr/share/containers/seccomp.json"

[engine]
runtime = "crun"                  # or "runc"
cgroup_manager = "systemd"        # or "cgroupfs"
events_logger = "journald"

[network]
network_backend = "netavark"      # the only value since 6.0
dns_bind_port = 53
```

## registries.conf Configuration

```toml
# /etc/containers/registries.conf

# Search registries (when no registry specified in image name)
unqualified-search-registries = ["docker.io", "quay.io"]

# Registry mirrors
[[registry]]
prefix = "docker.io"
location = "docker.io"

[[registry.mirror]]
location = "mirror.internal.example.com"

# Insecure registry (no TLS)
[[registry]]
location = "registry.internal:5000"
insecure = true

# Blocked registry
[[registry]]
location = "untrusted.registry.io"
blocked = true
```

## Podman Machine (macOS / Windows)

On macOS and Windows, containers require a Linux kernel. Podman runs a lightweight Linux VM:

```
macOS/Windows:
  podman CLI --> REST API over SSH --> podman machine VM
                                        |
                                        podman (inside VM) --> OCI runtime --> containers
```

### VM Providers (6.x)

| Platform | Providers | Notes |
|---|---|---|
| macOS (Apple silicon) | `libkrun` (default), `applehv` | Intel Macs unsupported since 6.0; nested virtualization on by default with `libkrun`, M3+, macOS 15+ (5.6+) |
| Windows 11 | `wsl` (default), `hyperv` | Windows 10 unsupported since 6.0; WSL 2.5.1+ for 6.2 |
| Linux | `qemu` | virtiofs host mounts (needs `virtiofsd`) |

On 6.0+, `podman machine init --provider <name>` picks the provider per machine, and every `machine` command sees machines from all providers. On 5.x, macOS defaults to `applehv`.

### Machine Management

```bash
podman machine init --cpus 4 --memory 8192 --disk-size 100
podman machine start
podman machine stop
podman machine ssh                    # SSH into the VM
podman machine set --rootful          # enable rootful access
podman machine ls
podman machine inspect
podman machine restart                # 6.1+
podman machine os update              # 6.0+, not for the wsl provider
```

### Volume Mounts

Host directories are shared into the VM (set at creation with `podman machine init -v host:vm`):
```bash
# Default shared paths (e.g. /Users on macOS) are available inside the VM
podman run -v /Users/myuser/data:/data myimage
```

## Podman API

Podman exposes a REST API compatible with Docker's API plus Podman-specific extensions:

```bash
# Enable API socket (rootless)
systemctl --user enable --now podman.socket
# Socket at: $XDG_RUNTIME_DIR/podman/podman.sock

# Enable API socket (rootful)
systemctl enable --now podman.socket
# Socket at: /run/podman/podman.sock

# Query API
curl --unix-socket $XDG_RUNTIME_DIR/podman/podman.sock \
  http://localhost/v6.0.0/libpod/containers/json
```

The API has two endpoint namespaces:
- `/v6.0.0/libpod/` -- Podman-native endpoints (pods, Quadlet, etc.); the version tracks the Podman release, minimum 4.0.0
- `/v1.44/` -- Docker-compatible endpoints (compat API 1.44 as of 6.2)

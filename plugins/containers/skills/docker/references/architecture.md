# Docker Engine Architecture

## Daemon Architecture

### dockerd Process Model

```
dockerd (Docker Daemon)
  |-- API Server (REST over Unix socket / TCP)
  |     |-- /var/run/docker.sock (default)
  |     |-- tcp://0.0.0.0:2376 (TLS, remote access)
  |
  |-- Image Service
  |     |-- BuildKit (build engine)
  |     |-- Content Store (containerd-managed in v29+)
  |     |-- Distribution (pull/push to registries)
  |
  |-- Container Service
  |     |-- Lifecycle management (create, start, stop, remove)
  |     |-- Exec management
  |     |-- Logging drivers (json-file, journald, syslog, fluentd, gelf, etc.)
  |
  |-- Network Controller
  |     |-- Bridge driver (libnetwork)
  |     |-- Overlay driver (VXLAN)
  |     |-- Macvlan / IPvlan drivers
  |     |-- Embedded DNS server (127.0.0.11)
  |
  |-- Volume Manager
  |     |-- Local driver
  |     |-- Plugin drivers (NFS, GlusterFS, etc.)
  |
  +-- containerd client (gRPC)
        |
        containerd
          |-- Content store (content-addressable blobs)
          |-- Metadata store (BoltDB)
          |-- Snapshotter (overlayfs default)
          |-- Runtime service
                |
                containerd-shim-runc-v2
                  |
                  runc --> Linux kernel
```

### Daemon Configuration

```json
// /etc/docker/daemon.json
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  },
  "default-address-pools": [
    { "base": "172.17.0.0/12", "size": 24 }
  ],
  "dns": ["8.8.8.8"],
  "live-restore": true,
  "userland-proxy": false,
  "features": {
    "containerd-snapshotter": true
  },
  "default-runtime": "runc",
  "runtimes": {
    "gvisor": { "runtimeType": "io.containerd.runsc.v1" },
    "kata": { "runtimeType": "io.containerd.kata.v2" }
  }
}
```

### Live Restore

When `"live-restore": true`, containers continue running if the daemon restarts. This is critical for production to avoid container downtime during daemon upgrades. The shim process keeps containers alive independently of the daemon.

### Contexts

Docker contexts allow switching between multiple Docker endpoints:

```bash
docker context create remote --docker "host=ssh://user@remote-host"
docker context use remote
docker context ls
```

Contexts store connection info in `~/.docker/contexts/`.

## BuildKit Architecture

BuildKit is a concurrent, cache-efficient build engine:

```
Dockerfile --> Frontend (dockerfile.v0) --> LLB (Low-Level Build)
LLB --> Solver (DAG execution) --> Snapshotter --> Image Export
```

### LLB (Low-Level Build)

BuildKit compiles Dockerfiles into LLB, a directed acyclic graph of build operations. This enables:
- **Parallel execution**: Independent instructions run concurrently
- **Content-addressable caching**: Cache keyed on instruction + input content, not instruction order
- **Lazy evaluation**: Only builds what is needed for the requested output

### Builder Instances

```bash
docker buildx ls                              # list builders
docker buildx create --name mybuilder --use   # create and activate
docker buildx inspect --bootstrap             # ensure builder is running

# Builder drivers:
# - docker: uses dockerd's bundled BuildKit (single-platform only)
# - docker-container: runs BuildKit in a container (multi-platform, remote cache)
# - kubernetes: runs BuildKit pods in K8s
# - remote: connects to a remote BuildKit instance
```

### Supply Chain Security

```bash
# Build with provenance attestation (SLSA)
docker buildx build --provenance=true --sbom=true --push -t myapp:v1.0 .

# Inspect attestations
docker buildx imagetools inspect myapp:v1.0 --format '{{json .Provenance}}'
```

Provenance records the build environment, source, and steps. SBOM records all packages in the image. Both are attached to the image index as attestation manifests (the `docker` driver needs the containerd image store to keep them locally).

## Networking Internals

### Bridge Network Architecture

```
Host Network Namespace:
  eth0 (physical) --> Internet
  docker0 (bridge, 172.17.0.0/16) --> default network
  br-abc123 (bridge, 172.20.0.0/16) --> custom network
    |
    veth-pair <--> container network namespace
    veth-pair <--> container network namespace

Per Container:
  eth0@if5 (veth pair, inside container NS)
  lo (loopback)
```

### iptables / nftables Rules

With the default iptables backend, Docker creates rules for:
- **MASQUERADE**: NAT for outbound container traffic (POSTROUTING chain)
- **DNAT**: Port publishing (`-p 8080:80`) via DOCKER chain in nat table
- **FORWARD**: Allow inter-container traffic on the same bridge
- **DROP**: Isolate containers on different bridges (and, with `--icc=false`, containers on the same bridge)

The experimental nftables backend (29.0+, `"firewall-backend": "nftables"`) creates its own `ip docker-bridges` and `ip6 docker-bridges` tables instead.

### Embedded DNS

On custom bridge networks (not the default `docker0`), Docker runs an embedded DNS server at `127.0.0.11`:
- Resolves container names to their IPs on the same network
- Resolves service names in Compose to the container(s) implementing that service
- Falls through to host DNS for external resolution
- Container `/etc/resolv.conf` points to `127.0.0.11`

### Overlay Network (Swarm)

Overlay uses VXLAN encapsulation (UDP port 4789):
- Each overlay network gets a unique VXLAN Network Identifier (VNI)
- `docker_gwbridge` connects overlay to the host network for external access
- Control plane encryption (--opt encrypted) uses IPsec ESP for data plane

## Storage Architecture

### containerd Image Store (default on fresh Docker Engine 29+ installs)

The containerd image store replaces Docker's legacy graphdriver-based storage:

```
containerd content store:
  /var/lib/containerd/io.containerd.content.v1.content/
    blobs/sha256/     <-- compressed layers, manifests, configs

containerd snapshotter:
  /var/lib/containerd/io.containerd.snapshotter.v1.overlayfs/
    snapshots/        <-- unpacked layer filesystems
```

Benefits over legacy storage:
- Shared store between Docker and Kubernetes (if same containerd instance)
- Native multi-platform image support (image index handling)
- Lazy pulling with stargz/nydus snapshotters
- Better garbage collection

### Volume Internals

Named volumes are stored at `/var/lib/docker/volumes/<name>/_data/`.

Volume mount propagation controls how mounts propagate between host and container:
- `rprivate` (default): No propagation
- Propagation applies to bind mounts on Linux hosts, not to named volumes
- `rshared`: Bidirectional propagation
- `rslave`: Host-to-container propagation only

```bash
docker run -v /mnt/data:/app/data:rshared myimage   # bidirectional
```

### Logging Architecture

Docker supports pluggable logging drivers:

| Driver | Output | Notes |
|---|---|---|
| json-file | `/var/lib/docker/containers/<id>/<id>-json.log` | Default; supports `max-size`, `max-file` |
| journald | systemd journal | Queryable via `journalctl` |
| syslog | syslog daemon | RFC 5424 |
| fluentd | Fluentd collector | Structured logging |
| gelf | Graylog | UDP/TCP to GELF endpoint |
| awslogs | CloudWatch | AWS native |
| gcplogs | Cloud Logging | GCP native |
| local | Compressed binary format | More efficient than json-file |

`json-file`, `local`, and `journald` are read directly by `docker logs`; for other drivers, dual logging (on by default) keeps a local cache that `docker logs` reads.

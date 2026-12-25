# containerd Architecture Deep Dive

## Daemon Architecture

### Process Model

```
containerd (single daemon process)
  |-- gRPC Server (unix:///run/containerd/containerd.sock)
  |     |-- Content Service
  |     |-- Images Service
  |     |-- Containers Service
  |     |-- Tasks Service (runtime operations)
  |     |-- Snapshots Service
  |     |-- Leases Service (garbage collection)
  |     |-- Namespaces Service
  |     |-- Events Service
  |     |-- Transfer Service (image movement)
  |     |-- Sandbox Service (pod lifecycle)
  |     +-- Introspection Service (plugins)
  |
  |-- Plugin System (everything is a plugin)
  |     |-- CRI plugins (io.containerd.cri.v1.images / .runtime, io.containerd.grpc.v1.cri)
  |     |-- Runtime plugin (io.containerd.runtime.v2.task)
  |     |-- Snapshotter plugins
  |     |-- Content plugin
  |     |-- Metadata plugin (BoltDB)
  |     |-- NRI plugin
  |     +-- Differ plugin
  |
  +-- Shim Management
        |-- containerd-shim-runc-v2 (one per container/pod)
        |-- containerd-shim-kata-v2
        +-- containerd-shim-runsc-v1
```

### Configuration (config.toml v4, containerd 2.3+)

On 2.0.x use `version = 3`, with `[grpc]`, `[debug]`, and `[metrics]` as top-level tables; 2.3+ migrates that form automatically.

```toml
# /etc/containerd/config.toml
version = 4

# Global settings
root = "/var/lib/containerd"
state = "/run/containerd"
oom_score = -999

[plugins.'io.containerd.server.v1.grpc']
  address = "/run/containerd/containerd.sock"
  max_recv_message_size = 16777216
  max_send_message_size = 16777216

[plugins.'io.containerd.server.v1.debug']
  address = "/run/containerd/debug.sock"

[debug]
  level = "info"    # debug, info, warn, error

[plugins.'io.containerd.server.v1.metrics']
  address = "127.0.0.1:1338"

# CRI image and runtime plugins
[plugins.'io.containerd.cri.v1.images']
  snapshotter = "overlayfs"
  [plugins.'io.containerd.cri.v1.images'.pinned_images]
    sandbox = "registry.k8s.io/pause:3.10.2"
  [plugins.'io.containerd.cri.v1.images'.registry]
    config_path = "/etc/containerd/certs.d"

[plugins.'io.containerd.cri.v1.runtime']
  max_container_log_line_size = 16384

  [plugins.'io.containerd.cri.v1.runtime'.containerd]
    default_runtime_name = "runc"

    [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc]
      runtime_type = "io.containerd.runc.v2"
      [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runc.options]
        SystemdCgroup = true
        BinaryName = "/usr/bin/runc"

    [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.kata]
      runtime_type = "io.containerd.kata.v2"
      pod_annotations = ["io.katacontainers.*"]

    [plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.gvisor]
      runtime_type = "io.containerd.runsc.v1"

  [plugins.'io.containerd.cri.v1.runtime'.cni]
    bin_dirs = ["/opt/cni/bin"]
    conf_dir = "/etc/cni/net.d"

# NRI configuration
[plugins.'io.containerd.nri.v1.nri']
  disable = false
  socket_path = "/var/run/nri/nri.sock"
  plugin_path = "/opt/nri/plugins"
  plugin_registration_timeout = "5s"
  plugin_request_timeout = "2s"

# Proxy plugin example (stargz snapshotter)
[proxy_plugins.stargz]
  type = "snapshot"
  address = "/run/containerd-stargz-grpc/containerd-stargz-grpc.sock"
```

## CRI Implementation Details

### Kubernetes Integration Flow

```
kubelet
  |-- CRI gRPC call (RunPodSandbox, CreateContainer, StartContainer, etc.)
  |
  containerd CRI plugin
  |-- RunPodSandbox
  |     |-- Pull pause image
  |     |-- Create sandbox container (pause)
  |     |-- Set up network namespace (CNI)
  |     |-- Start sandbox (holds network namespace)
  |
  |-- CreateContainer
  |     |-- Pull container image
  |     |-- Prepare snapshotter (unpack layers)
  |     |-- Create OCI spec (from CRI ContainerConfig)
  |     |-- Create containerd container
  |
  |-- StartContainer
  |     |-- Create shim process
  |     |-- Shim calls runc to create container process
  |     |-- Container joins sandbox's network namespace
  |
  |-- StopContainer
  |     |-- Send SIGTERM, wait for graceful shutdown
  |     |-- Send SIGKILL if timeout exceeded
  |
  |-- RemoveContainer
  |     |-- Delete shim
  |     |-- Remove snapshotter artifacts
  |
  +-- StopPodSandbox / RemovePodSandbox
        |-- Stop/remove all containers in the sandbox
        |-- Tear down CNI network
        |-- Remove sandbox container
```

### RuntimeClass (Multiple Runtimes)

Kubernetes can select different runtimes per Pod via RuntimeClass:

```yaml
# RuntimeClass definition
apiVersion: node.k8s.io/v1
kind: RuntimeClass
metadata:
  name: kata
handler: kata    # matches runtime name in config.toml

---
# Pod using RuntimeClass
apiVersion: v1
kind: Pod
metadata:
  name: secure-pod
spec:
  runtimeClassName: kata    # runs in Kata VM
  containers:
  - name: app
    image: myapp:latest
```

## Snapshotter Deep Dive

### overlayfs Snapshotter (Default)

```
Image layer 1 (base): /var/lib/containerd/.../snapshots/1/fs/
Image layer 2:        /var/lib/containerd/.../snapshots/2/fs/
Image layer 3:        /var/lib/containerd/.../snapshots/3/fs/
Container (active):   /var/lib/containerd/.../snapshots/4/fs/  (writable)

Overlay mount:
  lowerdir=snapshots/1/fs:snapshots/2/fs:snapshots/3/fs
  upperdir=snapshots/4/fs
  workdir=snapshots/4/work
  merged -> container rootfs
```

### Stargz Remote Snapshotter

eStargz (seekable tar gzip) format enables lazy pulling:

1. Image is pushed in eStargz format with a table of contents (TOC)
2. On pull, the TOC is read first instead of whole layers
3. Container starts immediately
4. File contents are fetched on-demand from the registry via HTTP range requests
5. Prefetch hints in the TOC optimize access patterns

```bash
# Convert standard image to eStargz
ctr-remote image optimize docker.io/library/node:22 \
  registry.example.com/node:22-esgz

# Configure in config.toml
[proxy_plugins.stargz]
  type = "snapshot"
  address = "/run/containerd-stargz-grpc/containerd-stargz-grpc.sock"
```

### Nydus Snapshotter

Nydus uses the RAFS (Registry Acceleration File System) format:
- Chunk-based deduplication
- Lazy pulling through `nydus-snapshotter`, run as a proxy snapshot plugin
- Can use EROFS (Enhanced Read-Only File System) in the kernel

## NRI Architecture

### Plugin Lifecycle

```
1. containerd starts -> NRI broker initializes
2. NRI plugin connects via Unix socket
3. Plugin receives Synchronize() with current state
4. Plugin receives lifecycle events:
   - RunPodSandbox / StopPodSandbox
   - CreateContainer / PostCreateContainer
   - StartContainer / PostStartContainer
   - UpdateContainer / PostUpdateContainer
   - StopContainer
   - RemoveContainer / RemovePodSandbox
5. Plugin returns adjustments (modify OCI spec, resources, devices)
```

### ContainerAdjustment

Plugins can modify container specifications via ContainerAdjustment:

```go
type ContainerAdjustment struct {
    Annotations map[string]string
    Mounts      []*Mount
    Env         []*KeyValue
    Hooks       *Hooks
    Linux       *LinuxContainerAdjustment  // resources, devices, cgroups
    Rlimits     []*POSIXRlimit
    CDIDevices  []*CDIDevice
    Args        []string
}

type LinuxContainerAdjustment struct {
    Devices   []*LinuxDevice
    Resources *LinuxResources   // CPU, memory, hugepages
    CgroupsPath string
    // also: OomScoreAdj, IoPriority, SeccompPolicy, Namespaces, Sysctl,
    // NetDevices, Scheduler, Rdt, MemoryPolicy
}
```

### Common NRI Plugin Use Cases

Sample plugins in `github.com/containerd/nri/tree/main/plugins`:

| Plugin | Purpose |
|---|---|
| `device-injector`, `network-device-injector` | Add devices or network devices to containers |
| `hook-injector` | Inject OCI hooks |
| `ulimit-adjuster` | Set rlimits |
| `rdt`, `writable-cgroups` | Adjust Intel RDT settings or cgroup mount writability |
| `default-validator` | Restrict what other plugins may adjust |
| `logger`, `differ`, `template` | Debugging and starting points |

The default validator is built into containerd and configured under `[plugins.'io.containerd.nri.v1.nri'.default_validator]`.

## Sandbox API Deep Dive

### API Operations

```protobuf
service Controller {
  rpc Create(ControllerCreateRequest) returns (ControllerCreateResponse);
  rpc Start(ControllerStartRequest) returns (ControllerStartResponse);
  rpc Platform(ControllerPlatformRequest) returns (ControllerPlatformResponse);
  rpc Stop(ControllerStopRequest) returns (ControllerStopResponse);
  rpc Wait(ControllerWaitRequest) returns (ControllerWaitResponse);
  rpc Status(ControllerStatusRequest) returns (ControllerStatusResponse);
  rpc Shutdown(ControllerShutdownRequest) returns (ControllerShutdownResponse);
  rpc Metrics(ControllerMetricsRequest) returns (ControllerMetricsResponse);
  rpc Update(ControllerUpdateRequest) returns (ControllerUpdateResponse);  // containerd 2.0+
}
```

### VM-Based Runtime Integration

For Kata Containers / Firecracker:
1. `Create` starts the VM (allocates vCPUs, memory)
2. `Start` boots the VM kernel
3. Container operations (`CreateContainer`) run processes inside the VM
4. `Update` can resize VM resources (add vCPUs, memory)
5. `Stop` shuts down the VM

This separation enables clean resource lifecycle management that the traditional pod sandbox model cannot provide.

## Transfer Service

### Architecture

```
Transfer source (registry, archive, OCI dir)
  |
  Transfer Service
  |-- Authentication (credentials, tokens)
  |-- Content negotiation (OCI vs Docker media types)
  |-- Parallel layer downloads (configurable concurrency)
  |-- Verification (digest matching, signature checking)
  |-- Decompression (gzip, zstd)
  |-- Snapshotter integration (unpack layers)
  |
  Transfer destination (content store, registry, archive)
```

### Usage

```bash
# These ctr commands go through the Transfer Service
ctr images pull docker.io/library/nginx:latest
ctr images import archive.tar
ctr images export /tmp/nginx.tar docker.io/library/nginx:latest
```

Registry-to-registry mirroring is not implemented in the local transfer plugin.

## Garbage Collection

containerd garbage-collects resources that are not reachable from images, containers, or leases:

```bash
# List leases
ctr leases ls

# A synchronous image delete triggers collection before returning
ctr images delete --sync docker.io/library/nginx:latest

# Garbage collection removes:
# - Unreferenced content blobs
# - Unused snapshotter data
# - Expired leases
```

Leases protect in-progress content (for example during a pull) from collection. The scheduler is configured under `io.containerd.gc.v1.scheduler`.

## Metrics and Monitoring

containerd exposes Prometheus metrics at the configured metrics address:

```
# Metric families:
containerd_build_info_total                   # version and revision
containerd_cri_*                              # CRI operations, image pulls
containerd_gc_*                               # garbage collection
containerd_transfer_*                         # transfer service
containerd_nri_*                              # NRI
container_*                                   # per-container cgroup metrics
grpc_server_handled_total                     # gRPC call counts
```

```bash
# Query metrics
curl http://127.0.0.1:1338/v1/metrics
```

## Operational Commands

```bash
# Check containerd status
systemctl status containerd

# Check containerd version and plugins
ctr version
ctr plugins ls

# Check available snapshotters
ctr plugins ls | grep snapshotter

# List namespaces
ctr namespaces ls

# List containers across all namespaces
for ns in $(ctr namespaces ls -q); do
  echo "=== $ns ==="
  ctr -n $ns containers ls
done

# Check containerd logs
journalctl -u containerd -f

# Validate config
containerd config dump    # show effective config
containerd config default # show default config
containerd config migrate # print the config in the latest version
```

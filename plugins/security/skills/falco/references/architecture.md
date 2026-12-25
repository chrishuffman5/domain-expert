# Falco Architecture Reference

## Kernel-Level Monitoring Architecture

### How Falco Sees Syscalls

Linux processes interact with the kernel through system calls. Every meaningful action a container takes — reading files, spawning processes, making network connections — goes through a syscall. Falco intercepts these syscalls to build a comprehensive picture of container behavior.

```
Container Process
  └── read("/etc/shadow")
        ↓ [user-to-kernel transition]
Linux Kernel
  └── sys_openat (or sys_open) syscall handler
        ├── Kernel executes the syscall
        └── eBPF hook fires:
              ├── Captures: PID, UID, arguments, return value
              ├── Enriches with: container ID, cgroup info
              └── Writes event to BPF ring buffer
                    ↓
Falco Userspace
  └── Reads event from ring buffer
  └── Enriches with: pod name (K8s API), container name, image
  └── Evaluates against Falco rules
  └── If rule matches → generates alert
```

### Monitored Syscalls

Falco monitors hundreds of syscalls but focuses on security-relevant ones:

**Process lifecycle:**
- `execve`, `execveat` — Process execution (with arguments)
- `fork`, `clone`, `vfork` — Process creation
- `exit`, `exit_group` — Process termination

**File operations:**
- `open`, `openat`, `openat2` — File open
- `read`, `write` — File read/write
- `unlink`, `unlinkat` — File deletion
- `rename`, `renameat` — File rename
- `chmod`, `fchmod`, `fchmodat` — Permission change
- `chown`, `fchown`, `lchown` — Ownership change
- `mmap` — Memory mapping (library loading detection)
- `link`, `linkat` — Hardlink creation

**Network:**
- `connect` — Outbound connection initiation
- `accept`, `accept4` — Inbound connection acceptance
- `bind` — Port binding
- `sendto`, `sendmsg` — Data sending
- `recvfrom`, `recvmsg` — Data receiving

**Credentials / security:**
- `setuid`, `setgid` — UID/GID changes
- `setresuid`, `setresgid` — Saved UID/GID changes
- `capset` — Capability changes
- `ptrace` — Process tracing (potential for container escape)
- `setns` — Namespace change (container escape vector)

**Memory:**
- `mprotect` — Memory protection change (shellcode injection indicator)
- `ptrace` — Debugging/tracing

### Modern eBPF Probe Architecture

```
┌──────────────────────────────────────────────────────┐
│                 LINUX KERNEL                          │
│  Process execve()                                    │
│       ↓                                              │
│  eBPF program on syscall tracepoints (verified)      │
│  ├── Reads arguments and task_struct                 │
│  ├── Builds the event in a per-CPU auxiliary map     │
│  └── Writes to a BPF ring buffer                     │
└────────────────────│─────────────────────────────────┘
                     │ (shared memory)
┌────────────────────│─────────────────────────────────┐
│              FALCO USERSPACE                         │
│  libscap reads events → libsinsp keeps process,      │
│  fd and container state → rule engine                │
└──────────────────────────────────────────────────────┘
```

Ring buffers are shared by a configurable number of CPUs (`engine.modern_ebpf.cpus_for_each_buffer`, default 2). Since 0.45 the probe allocates two 128 KiB auxiliary map segments per possible CPU to protect events on preemptible kernels.

**eBPF program safety:**
The kernel verifier rejects eBPF programs that access arbitrary kernel memory or loop without bound.

### Driver Options Comparison

| Driver (`engine.kind`) | Kernel requirement | Build | Notes |
|---|---|---|---|
| `modern_ebpf` (default) | BPF ring buffer and BTF, usually 5.8+ | Bundled in the binary | No headers or downloads; x86_64 and aarch64 |
| `kmod` | 3.10+ | Per kernel (DKMS or `falcoctl driver`) | Needs full privileges |

The legacy eBPF probe and the gVisor engine were removed in 0.44.0.

**CO-RE (Compile Once, Run Everywhere):**
Traditional eBPF required the eBPF program to be compiled for the exact kernel version it would run on (because kernel struct layouts vary between versions). CO-RE uses BTF (BPF Type Format) — metadata embedded in the kernel that describes struct layouts — allowing a single compiled eBPF program to run on any compatible kernel. This is why modern eBPF is the recommended choice.

**Checking BTF availability:**
```bash
# If this file exists, BTF is supported
ls /sys/kernel/btf/vmlinux

# Or check kernel config
grep CONFIG_DEBUG_INFO_BTF /boot/config-$(uname -r)
# Should return: CONFIG_DEBUG_INFO_BTF=y
```

## Falco Rule Evaluation Pipeline

### Event Processing Flow

```
Raw syscall event from ring buffer
  ↓
libscap: decodes the event
  ↓
libsinsp: maintains process tree and fd table (/proc and BPF iterators at startup and for gaps)
  ↓
container plugin: container.* and basic k8s.* fields from the container runtime socket
k8smeta plugin (optional): workload metadata from k8s-metacollector
  ↓
Rule engine: evaluates loaded rules; by default the first matching rule wins (rule_matching: first)
  ↓
Output handlers: stdout, file, syslog, program, HTTP (Falcosidekick)
```

### Rule Condition Evaluation

The rule engine evaluates conditions using a compiled expression tree:

```
condition: spawned_process and container and proc.name in (shell_binaries)

Compiled AST:
  AND
  ├── spawned_process (macro → IN(evt.type, [execve, execveat]))
  ├── container (macro → container.id != host)
  └── IN(proc.name, [bash, sh, zsh, ksh, tcsh, csh, fish])

Evaluation per event:
  1. Check evt.type            → if no match, short-circuit (rules are indexed by event type)
  2. Check container.id != host → if false, short-circuit
  3. Check proc.name in list   → set lookup
```

**Short-circuit evaluation:** Write `evt.type` checks first and expensive string operations last.

## Falco Plugin Framework

### Plugin Architecture

Falco's plugin system enables extensibility without modifying core Falco:

```
Plugin (shared library .so)
  Implements:
    ├── plugin_get_name()          → "cloudtrail"
    ├── plugin_get_description()   → description string
    ├── plugin_get_event_source()  → "aws_cloudtrail"
    ├── plugin_open()              → Opens event source (SQS queue, file, etc.)
    ├── plugin_next_batch()        → Returns next batch of events
    ├── plugin_get_fields()        → Field descriptors (name, type, description)
    └── plugin_extract_fields()    → Field extractor for event data

Falco loads plugin via:
  dlopen(libcloudtrail.so)
  dlsym(plugin_get_name)
```

**Plugin isolation:** Plugins run in the same process as Falco but in their own execution context. A crashing plugin can destabilize Falco — use tested, stable plugins in production.

### Writing a Custom Plugin

Falco maintains Go, C++ and Rust plugin SDKs (`falcosecurity/plugin-sdk-go`, `-cpp`, `-rs`). The plugin developer guide names the Go SDK as the production-ready one and walks through a source plugin with field extraction. There is no official Python SDK.

## Falcosidekick Internal Architecture

### Message Flow

```
Falco → HTTP POST (JSON) → Falcosidekick

Falcosidekick receives:
{
  "output": "Shell spawned in container (user=root container=myapp ...)",
  "priority": "WARNING",
  "rule": "Terminal shell in container",
  "time": "2024-01-15T10:30:00.000Z",
  "output_fields": {
    "container.id": "abc123",
    "container.name": "myapp",
    "proc.name": "bash",
    "user.name": "root",
    "k8s.pod.name": "myapp-7d9f8b-xyz",
    "k8s.ns.name": "production"
  },
  "hostname": "k8s-node-01",
  "tags": ["container", "shell", "process"]
}

Falcosidekick:
  ├── Applies output filters (priority threshold, rule whitelist/blacklist)
  ├── Formats message per output type (Slack rich message, PagerDuty incident, etc.)
  └── Sends to all configured outputs concurrently (goroutines)
```

### Output Formatters

Falcosidekick ships custom formatters for each output type:

**Slack formatter:**
```json
{
  "attachments": [{
    "color": "warning",
    "title": "Falco Alert: Terminal shell in container",
    "fields": [
      {"title": "Rule", "value": "Terminal shell in container", "short": true},
      {"title": "Priority", "value": "WARNING", "short": true},
      {"title": "Container", "value": "myapp (abc123)", "short": true},
      {"title": "Pod", "value": "myapp-7d9f8b-xyz / production", "short": true},
      {"title": "User", "value": "root", "short": true},
      {"title": "Time", "value": "2024-01-15T10:30:00Z", "short": true}
    ],
    "footer": "Falco | Kubernetes: my-cluster"
  }]
}
```

**PagerDuty formatter:**
- Maps CRITICAL/ALERT → trigger (page on-call)
- Maps WARNING/NOTICE → trigger (low urgency)
- Maps INFORMATIONAL/DEBUG → not triggered (below threshold)
- Deduplication key: rule name + container ID (prevents flood from same container)

### Falcosidekick Configuration File

```yaml
# /etc/falcosidekick/config.yaml
listenaddress: 0.0.0.0
listenport: 2801
debug: false

# Custom fields added to every alert
customfields:
  cluster: "production-eks"
  environment: "production"

# Output field formatting
outputfieldformat: "text"
bracketreplacer: ""

# Priority threshold (applies globally if per-output not set)
minimumpriority: "warning"

# Outputs
slack:
  webhookurl: "https://hooks.slack.com/services/..."
  channel: "#security"
  footer: "Falco"
  minimumpriority: "warning"
  messageformat: "Alert : rule=%rule priority=%priority"

pagerduty:
  routingkey: "abc123"
  minimumpriority: "critical"

elasticsearch:
  hostport: "http://elasticsearch:9200"
  index: "falco"
  minimumpriority: "debug"
  mutualtls: false

talon:
  address: "http://falco-talon:2803"
  minimumpriority: "warning"
```

## falco-talon Engine Architecture

### Response Rule Processing

```
Alert received from Falco or Falcosidekick (HTTP POST, port 2803)
  ↓
Deduplication (time window; leader election across replicas)
  ↓
Rule matching: rule name, priority, tags, output fields
  ↓
Actions run in order, each through an actionner; results go to notifiers,
and produced artifacts (logs, captures) go to outputs such as S3-compatible storage
```

### Built-in Actionners

- **Kubernetes:** `terminate`, `delete`, `label`, `annotation`, `networkpolicy`, `exec`, `script`, `log`, `tcpdump`, `sysdig`, `download`, `cordon`, `drain`
- **Network policy engines:** `calico:networkpolicy`, `cilium:networkpolicy`
- **Cloud functions:** `aws:lambda`, `gcp:function`

falco-talon 0.3.0 is an incubating project. Check its documentation (https://falco-talon.github.io/docs) for parameters before writing rules.

## Falco in Production: Operational Considerations

### High Availability

Falco itself is a DaemonSet — one pod per node. For the control plane:
- **Falcosidekick:** Deploy with 2+ replicas; it's stateless
- **falco-talon:** Run more than one replica with `deduplication.leader_election: true`

### Log Management

Falco generates JSON alerts that should be retained:
```yaml
# falco.yaml: JSON output for log aggregation
json_output: true
json_include_output_property: true
json_include_tags_property: true

# File output for log forwarding
file_output:
  enabled: true
  keep_alive: false
  filename: /var/log/falco/falco.log
  # Rotate: external log rotation via logrotate or Fluentd
```

**Fluentd / Fluent Bit integration:**
```yaml
# Fluent Bit: tail Falco log file and forward to Elasticsearch/SIEM
[INPUT]
    Name tail
    Path /var/log/falco/falco.log
    Parser json
    Tag falco

[OUTPUT]
    Name es
    Match falco
    Host elasticsearch
    Port 9200
    Index falco-logs
    Type _doc
```

### Kernel Upgrade Impact

When Kubernetes nodes get a new kernel:
- Modern eBPF: no action needed; the probe is bundled and portable
- Kernel module: a module for the new kernel must be built or downloaded (`falcoctl driver`, or the chart's driver-loader init container)

**Recommendation:** Use modern eBPF to eliminate kernel upgrade disruption. Upgrading Falco itself can require a matching kernel module (0.45.0 needs driver API 11.0.0).

### Security of Falco Itself

Falco requires elevated privileges — it's important to secure it:
- Kernel module deployments need `privileged: true`; modern eBPF can run with capabilities (chart: `driver.modernEbpf.leastPrivileged=true`)
- Falco's ServiceAccount should have minimal RBAC (only what's needed for K8s metadata)
- Falcosidekick should not run with elevated privileges (it's just an HTTP relay)
- Restrict access to Falco configuration (rules can be weakened if tampered with)
- Integrity monitoring: use OPA/Kyverno to prevent modification of Falco DaemonSet without approval

Sources: https://falco.org/docs/concepts/event-sources/kernel/, https://falco.org/docs/concepts/plugins/architecture/, https://github.com/falcosecurity/falco-talon

# Sysdig Platform Architecture Reference

## Agent Architecture

### Sysdig Shield Components

Sysdig Shield (chart `sysdig/shield`) replaces the separate agent, node-analyzer, KSPM collector, admission controller and rapid response charts.

```
Kubernetes cluster
  ├── Host shield (DaemonSet, every node; agent 14.9.1 in chart 1.59.5)
  │     ├── Kernel collector (universal eBPF, kernel module or legacy eBPF)
  │     ├── Falco-based detections (drift, malware, ML policies, FIM)
  │     ├── Host and node posture, host vulnerability scanning, in-use packages
  │     ├── Captures, activity audit, rapid response
  │     └── Metrics (Sysdig Monitor)
  │
  └── Cluster shield (Deployment)
        ├── Admission control
        ├── Kubernetes audit collection and metadata
        ├── Cluster posture
        └── Container image vulnerability scanning
```

### eBPF Data Collection Pipeline

```
Linux Kernel
  └── eBPF hooks (kprobes, tracepoints, LSM)
        ├── sys_enter / sys_exit (syscall entry/exit)
        │     └── open, read, write, execve, connect, accept, clone, etc.
        ├── sched_process_exec (process execution events)
        └── net events (TCP connect, accept, close)
              ↓
eBPF Ring Buffer (shared memory between kernel and userspace)
              ↓
Sysdig Agent (userspace)
  └── Event consumer reads ring buffer
  └── Event filtering (drop noisy/irrelevant events)
  └── Event enrichment:
        ├── Container metadata (which container ID? which pod? which namespace?)
        ├── Process metadata (full command line, user, parent process)
        ├── Kubernetes metadata (labels, deployment, service account)
        └── Cloud metadata (instance ID, region, cloud account)
              ↓
Falco Rules Engine
  └── Evaluates each event against loaded rules
  └── Alert generated on rule match
              ↓
Sysdig Agent Forwarder
  └── Batches and compresses events
  └── TLS transmission to Sysdig backend (SaaS or on-prem collector)
```

### Driver Selection (`host.driver`)

| Value | What it is | Use when |
|---|---|---|
| `universal_ebpf` | CO-RE eBPF using BTF | Default choice on modern kernels; required for unprivileged mode |
| `kmod` | Kernel module (chart default) | Universal eBPF unavailable |
| `legacy_ebpf` | Older eBPF probe | Older kernels without universal eBPF support |

With `kmod` or `legacy_ebpf`, the chart adds an init container (`sysdig-host-shield-kmodule`) that prepares the driver. Check minimum kernel versions in Sysdig's agent driver documentation before choosing.

**Checking which driver is active:**
```bash
kubectl logs -n sysdig-agent ds/<host-shield-daemonset> | grep -i "ebpf\|driver\|probe"
```

## Vulnerability Scanning on Nodes

- **Host scanning:** OS packages on the node (`features.vulnerability_management.host_vulnerability_management`)
- **Container scanning:** images pulled from the registry (default) or read from the node's runtime (`image_source: node`)
- **In use:** `features.vulnerability_management.in_use` reports which packages are running, so findings can be filtered to what is loaded

**"In Use" data flow:**
```
Container starts
  ↓
Host shield observes which packages are loaded at runtime
  ↓
Scan results are matched with that list
  ↓
Vulnerability A: CVSS 9.8, IN USE = true  → Priority: Critical
Vulnerability B: CVSS 9.8, IN USE = false → Priority: Lower
```

## Sysdig Backend Pipeline

```
Sysdig Agent (customer cluster)
  └── Encrypted event stream (Sysdig protocol over TCP/443)
        ↓
Sysdig Ingestion Layer (SaaS)
  └── Event validation and schema enforcement
  └── Tenant routing (multi-tenant isolation)
        ↓
Event Processing Pipeline
  ├── Falco rule evaluation at scale (centralized rule engine + edge agent evaluation)
  ├── ML anomaly detection (behavioral baseline deviation)
  ├── CDR correlation engine (workload + K8s audit + cloud audit correlation)
  ├── Insights engine (automated threat detection across event streams)
  └── Metric aggregation pipeline (for Sysdig Monitor)
        ↓
Storage Layer
  ├── Hot storage: recent events (last 7-30 days, queryable in UI)
  ├── Cold storage: long-term event archive (for compliance and investigation)
  └── Time-series database: metrics (for Sysdig Monitor)
        ↓
Sysdig Secure UI / API
  ├── Threat detection alerts
  ├── Vulnerability findings with "in use" context
  ├── Compliance posture
  ├── CDR incidents
  └── Sysdig Monitor dashboards
```

## Kubernetes Audit Log Integration

### How K8s Audit Events Reach Sysdig

Enable `features.detections.kubernetes_audit` on the cluster shield and pick a method:

| `method` | How it works |
|---|---|
| `validating_webhook` (default) | The cluster shield intercepts API requests through an admission webhook |
| `audit_backend` | The API server sends audit events through its audit webhook backend (needs control-plane configuration) |

For managed control planes and cloud audit logs, follow Sysdig's cloud account onboarding for that provider.

### Kubernetes Audit Rules (Examples)

Sysdig ships Falco rules that operate on Kubernetes audit log data:

```yaml
- rule: K8s Namespace Created
  desc: Detect any new Kubernetes namespace creation
  condition: >
    ka.verb = create and ka.target.resource = namespaces
    and not ka.user.name in (known_namespace_creators)
  output: >
    Namespace created (user=%ka.user.name ns=%ka.target.name)
  priority: INFORMATIONAL
  source: k8s_audit

- rule: Attach to cluster-admin Role
  desc: Detect any attempt to attach a user/group/SA to cluster-admin
  condition: >
    ka.verb in (create,update)
    and ka.target.resource in (clusterrolebindings, rolebindings)
    and ka.req.binding.role = cluster-admin
    and not ka.user.name in (allowed_k8s_users)
  output: >
    Attached to cluster-admin role (user=%ka.user.name resource=%ka.target.resource
    subject=%ka.req.binding.subjects)
  priority: WARNING
  source: k8s_audit

- rule: Create Privileged Pod
  desc: Detect creation of privileged pods
  condition: >
    ka.verb = create and ka.target.resource = pods
    and ka.req.pod.containers.privileged = true
    and not ka.user.name in (allowed_privileged_users)
  output: >
    Privileged pod created (user=%ka.user.name pod=%ka.target.name
    ns=%ka.target.namespace image=%ka.req.container.image)
  priority: WARNING
  source: k8s_audit
```

## CDR Correlation Architecture

Sysdig CDR is powered by a correlation engine that links events across multiple data sources:

```
Data Sources (ingested in real-time):
  ├── Kernel syscall events (from Sysdig agent)
  │     Context: container, pod, namespace, node, process, user
  ├── Kubernetes audit log events
  │     Context: K8s resource type, verb, user, service account, namespace
  ├── AWS CloudTrail events
  │     Context: API call, IAM identity, source IP, region, affected resource
  ├── Azure Activity Logs
  │     Context: operation, identity, subscription, resource
  └── GCP Audit Logs
        Context: method, principal, project, resource
          ↓
Sysdig CDR Correlation Engine
  ├── Entity resolution: "this container" runs on "this EC2 instance" = same entity
  ├── Timeline reconstruction: events from different sources ordered chronologically
  ├── Attack chain detection: sequence of events matching known attack patterns
  │     e.g., [container shell] + [cloud API call from same instance] = lateral movement
  └── Confidence scoring: how likely is this sequence to be malicious?
          ↓
Sysdig Insights
  ├── Automated threat scenarios (mapped to MITRE ATT&CK)
  ├── Entity timeline (complete attack story: workload → cloud → impact)
  └── Investigation workflow (built-in queries for common scenarios)
```

### Example CDR Correlation: Compromised Container

```
Timeline (Sysdig automatically correlates):

T+0:00  [K8s Audit] kubectl exec into pod "payment-api" (user: dev@company.com)
T+0:15  [Kernel] bash process spawned in container "payment-api"
T+0:23  [Kernel] curl process executing: curl http://169.254.169.254/latest/meta-data/iam/
         (IMDS credential access attempt)
T+0:25  [Kernel] AWS credentials written to /tmp/.aws_credentials
T+0:30  [CloudTrail] API call: DescribeBuckets from EC2 instance i-abc123
         (IAM user: AROAXXXXXXX — EC2 instance role)
T+00:45 [CloudTrail] API call: GetObject s3://prod-customer-data/users.csv
         from EC2 instance i-abc123

Sysdig CDR Alert:
  Title: "Credential Theft and Cloud Data Exfiltration"
  Severity: CRITICAL
  MITRE: T1552.004 (Unsecured Credentials: Cloud Instance Metadata API)
         T1530 (Data from Cloud Storage Object)
  Entities involved:
    - Pod: payment-api (namespace: production)
    - Node: ip-10-0-1-55 (i-abc123)
    - IAM Role: prod-ec2-role
    - S3 Bucket: prod-customer-data
  Evidence timeline: [all events linked]
```

## Sysdig Rapid Response (Live Terminal)

Rapid Response gives responders a shell for live investigation from the Sysdig UI. In Shield it is `features.respond.rapid_response` with a session password (`password` or `password_existing_secret`). Treat it as privileged remote access: enable it only where needed, restrict who holds the permission and password, and review session records. `features.respond.response_actions` separately controls automated response actions.

## Sysdig SaaS Regions

Set `sysdig_endpoint.region` in the Shield chart:

| Region | UI / Secure API host |
|---|---|
| `us1` | secure.sysdig.com |
| `us2` | us2.app.sysdig.com |
| `us3`, `us4` | app.us3.sysdig.com, app.us4.sysdig.com |
| `eu1`, `eu2` | eu1.app.sysdig.com, app.eu2.sysdig.com |
| `au1` | app.au1.sysdig.com |
| `in1` | app.in1.sysdig.com |
| `jp1` | app.jp1.sysdig.com |
| `me2` | app.me2.sysdig.com |

**On-premises deployment:**
Sysdig also offers a self-hosted platform on Kubernetes; use `region: custom` with your own API URL and collector.

## Vulnerability Database

Sysdig maintains its own vulnerability database aggregating from:
- NVD + OS vendor advisories (same as Trivy)
- GitHub Security Advisories
- Language-specific advisories
- Sysdig Threat Research Team intelligence (exploitation analysis, weaponized CVE tracking)

**Key enrichment Sysdig adds:**
- Runtime "in use" correlation (the major differentiator)
- EPSS scores
- CISA KEV membership
- Exploitation context (is this being actively exploited in cloud-native environments?)
- Fix availability and patch timing recommendations

**Vulnerability scoring formula:**
```
Sysdig Risk Score = f(
  CVSS base score,
  EPSS score,
  CISA KEV membership,
  "In Use" status,
  Network exposure of the affected workload,
  Publicly available exploit,
  Time since vulnerability disclosure
)
```

Sources: https://github.com/sysdiglabs/charts/tree/main/charts/shield, https://docs.sysdig.com/en/release-notes/

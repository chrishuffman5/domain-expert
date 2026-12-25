---
name: falco
description: "Expert agent for Falco CNCF runtime security. Covers kernel syscall monitoring via modern eBPF/kernel module, rule syntax (conditions, macros, lists, exceptions), the stable, incubating and sandbox rulesets, plugins (CloudTrail, K8s Audit, Okta, GitHub), Falcosidekick routing to 60+ outputs, and falco-talon automated response. WHEN: \"Falco\", \"Falco rules\", \"Falco eBPF\", \"Falco kernel module\", \"Falcosidekick\", \"falco-talon\", \"Falco plugins\", \"Falco CloudTrail\", \"Falco runtime detection\", \"CNCF Falco\"."
license: MIT
---

# Falco

This skill covers Falco — the CNCF graduated open-source project for cloud-native runtime security. Falco monitors kernel-level syscall activity and generates alerts when behavior matches security rules. It has deep knowledge of Falco's architecture, rule syntax, kernel monitoring mechanisms, plugin system, and the ecosystem tools (Falcosidekick, falco-talon).

**Current release (as of December 2026):** Falco 0.45.2 (libs 0.26.1, driver 11.0.1+driver, falcoctl 0.14.3, container plugin 0.7.6), Helm chart `falco` 9.2.2, stable rules `falco-rules` 5.2.0, Falcosidekick 2.35.1 (v3 is in beta; its configuration is not compatible with v2), falco-talon 0.3.0 (incubating). Recent breaking changes:

- 0.44.0 removed the legacy eBPF probe, the gVisor engine and the gRPC output and server.
- 0.45.0 requires driver API 11.0.0, so older kernel modules and probes are refused; `container_engines.*` settings are gone (configure the `container` plugin); field values keep their raw bytes for rule matching.
- 0.45.2 bundles OpenSSL 3.5.9 with TLS security level 2 (RSA/DSA/DH 2048+ bits, EC 224+), and refreshes CA trust stores.
- `evt.dir` is deprecated since 0.42.0: `evt.dir='<'` matches everything and `'>'` matches nothing. Remove it from custom rules.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Rule Authoring** -- Write custom Falco rules with conditions, macros, lists, output fields
   - **Deployment** -- Falco installation (Helm, DaemonSet, OS service), driver selection
   - **Debugging** -- Falco performance, noisy rules, false positives, rule conflicts
   - **Plugins** -- CloudTrail, K8s Audit, Okta, GitHub plugins — configuration and custom plugins
   - **Falcosidekick** -- Alert routing configuration, output channels, filtering
   - **falco-talon** -- Automated response rules (response engine)
   - **Integration** -- SIEM, SOAR, alerting integration via Falcosidekick
   - **Performance** -- modern eBPF vs kernel module, ring buffer tuning, event dropping

2. **Identify environment** -- Kubernetes version and platform? Kernel version? Existing Falco deployment? What events need to be detected?

3. **Load context** -- Read `references/architecture.md` for deep architectural knowledge when needed.

4. **Analyze** -- Apply Falco-specific reasoning. Falco is a detection tool, not a prevention tool (by default). Focus on detection logic, signal quality (low false positives), and response integration.

5. **Recommend** -- Provide specific, tested rule syntax and configuration. Bad Falco rules cause alert fatigue — quality over quantity.

## Falco Architecture Overview

Falco monitors Linux kernel syscalls in real time using one of two drivers (`engine.kind`):
- **Modern eBPF (CO-RE), the default:** bundled in the Falco binary; needs BPF ring buffer and BTF (usually kernel 5.8+); no per-kernel build
- **Kernel module (`kmod`):** kernel 3.10+; built or downloaded per kernel

Events flow from kernel → Falco engine → rule evaluation → alerts → Falcosidekick → destinations.

## Falco Rule Syntax

### Rule Structure

```yaml
- rule: Shell spawned in a container
  desc: >
    A shell was spawned in a container. This may indicate an attack or
    administrative action. Investigate immediately.
  condition: >
    container.id != host
    and proc.name in (shell_binaries)
    and not proc.pname in (allowed_parent_processes)
  output: >
    Shell spawned in container
    (user=%user.name user_loginuid=%user.loginuid
     container_id=%container.id container_name=%container.name
     image=%container.image.repository:%container.image.tag
     shell=%proc.name parent=%proc.pname cmdline=%proc.cmdline)
  priority: WARNING
  tags: [container, shell, process]
```

**Rule fields:**
- `rule`: Unique name (string); referenced by other rules for exceptions
- `desc`: Human-readable description; shown in alerts
- `condition`: Boolean expression evaluated against each event; if true → alert
- `output`: Alert message; uses event fields (`%field.name`)
- `priority`: EMERGENCY, ALERT, CRITICAL, ERROR, WARNING, NOTICE, INFORMATIONAL, DEBUG
- `tags`: Labels for categorization and filtering
- `enabled`: true/false — disable without removing rule
- `exceptions`: Named exception conditions that suppress the alert

### Condition Operators and Logic

```yaml
# Logical operators
condition: >
  evt.type = execve                # event type equals
  and container.id != host         # AND not the host
  and not proc.name = "bash"       # AND NOT bash specifically
  or proc.name = "sh"              # OR sh

# Comparison operators
condition: proc.args contains "--privileged"
condition: fd.typechar in ('4', '6')    # in list
condition: proc.name startswith "kube"
condition: container.image.repository glob "*/suspicious-*"
condition: proc.args regex ".*--listen.*[0-9]{4,5}.*"      # RE2, POSIX syntax, full match
condition: fd.name pmatch (/etc, /boot)                     # path prefix match, not a regex

# Arithmetic
condition: evt.buflen > 10000000   # greater than

# Existence checks
condition: fd.name exists          # field has a value
condition: container.id != ""      # non-empty string check
```

### Event Fields Reference

**Process fields:**
| Field | Description | Example |
|---|---|---|
| `proc.name` | Process name (basename) | `bash`, `python3` |
| `proc.cmdline` | Full command line | `bash -c "curl attacker.com"` |
| `proc.args` | Process arguments | `-c "curl attacker.com"` |
| `proc.pid` | Process ID | `12345` |
| `proc.ppid` | Parent process ID | `100` |
| `proc.pname` | Parent process name | `sh` |
| `proc.aname[n]` | Ancestor process name (n levels up) | `proc.aname[2]` = grandparent |
| `proc.exepath` | Full path to executable | `/usr/bin/bash` |
| `user.name` | Username of process owner | `root`, `www-data` |
| `user.loginuid` | Login UID (tracks sudo escalation) | `1000` |

**Container fields:**
| Field | Description | Example |
|---|---|---|
| `container.id` | Container ID (short) | `abc123def456` |
| `container.name` | Container name | `my-app-container` |
| `container.image.repository` | Image repository | `nginx` |
| `container.image.tag` | Image tag | `1.25.3` |
| `container.image.digest` | Image digest | `sha256:abc...` |
| `k8s.pod.name` | Pod name (K8s) | `my-app-7d9f8b-xyz` |
| `k8s.pod.label[key]` | Pod label value | `k8s.pod.label[app]` = `my-app` |
| `k8s.ns.name` | Kubernetes namespace | `production` |
| `k8smeta.deployment.name` | Deployment name (needs the `k8smeta` plugin; `k8s.deployment.name` is deprecated) | `my-app` |

**File/network descriptor fields:**
| Field | Description | Example |
|---|---|---|
| `fd.name` | File/socket name | `/etc/shadow`, `10.0.0.1:80` |
| `fd.directory` | Directory of file | `/etc` |
| `fd.typechar` | FD type: `f`=file, `4`=IPv4, `6`=IPv6, `u`=unix | `f` |
| `fd.cport` | Client port | `45123` |
| `fd.sport` | Server port | `80` |
| `fd.cip` | Client IP | `10.0.1.5` |
| `fd.sip` | Server IP | `1.2.3.4` |

**Event fields:**
| Field | Description |
|---|---|
| `evt.type` | Syscall name: `execve`, `open`, `connect`, `read`, `write`, etc. |
| `evt.arg[n]` | Syscall argument by name or index |
| `evt.buflen` | Buffer length for read/write events |
| `evt.time` | Event timestamp |

### Macros

Macros are reusable named conditions:

```yaml
# Define a macro
- macro: container
  condition: container.id != host

- macro: spawned_process
  condition: evt.type in (execve, execveat)

- list: shell_binaries
  items: [bash, sh, zsh, ksh, tcsh, csh, fish]

# Use in rules
- rule: Shell in Container
  condition: container and spawned_process and proc.name in (shell_binaries)
```

**Override an existing macro:**
```yaml
# Override to add your custom exceptions
- macro: never_true
  condition: (evt.num = 0)  # always false — effectively disables rules using this macro

# Override the "allowed shells" macro
- macro: user_shell_containers
  condition: k8s.pod.label[allow-shell] = "true"
```

### Lists

Lists are named arrays for use in `in` conditions:

```yaml
# Define lists
- list: shell_binaries
  items: [bash, sh, zsh, ksh, tcsh, csh, fish, dash]

- list: known_admin_containers
  items: ["ops-tooling", "debug-container"]

- list: trusted_image_repos
  items: ["gcr.io/company", "registry.company.com"]

# Use in rules
condition: >
  proc.name in (shell_binaries)
  and not container.name in (known_admin_containers)
  and not container.image.repository in (trusted_image_repos)
```

### Exceptions

Exceptions are structured ways to suppress specific false positive patterns:

```yaml
- rule: Write below root
  exceptions:
    - name: known_root_files
      fields: [proc.name, fd.name]
      comps: [=, startswith]
      values:
        - [nginx, /var/log]           # nginx writing to /var/log is OK
        - [sshd, /var/run/sshd]       # sshd writing to /var/run/sshd is OK
```

**Exception vs. condition `not`:**
- Exceptions are structured metadata (better for tooling, compliance reporting)
- `not` in condition is inline (harder to track)
- Both work; exceptions are preferred for production exception management

### Writing a Custom Rule

**Step 1: Identify the detection goal**
Example: "Detect when a container reads SSH private keys"

**Step 2: Identify the relevant syscall(s) and fields**
- Syscall: `open` (opening files for reading)
- Field: `fd.name` contains `.ssh/id_` or `fd.directory = /root/.ssh`
- Must be in a container: `container.id != host`

**Step 3: Draft the condition**
```yaml
- rule: Read SSH Private Keys in Container
  desc: A process in a container opened an SSH private key file for reading.
  condition: >
    container
    and open_read
    and (
      fd.name glob "/root/.ssh/id_*"
      or fd.name glob "/home/*/.ssh/id_*"
      or fd.name glob "/etc/ssh/ssh_host_*_key"
    )
    and not proc.name in (known_ssh_readers)
  output: >
    SSH private key read in container
    (user=%user.name container=%container.name image=%container.image.repository
     proc=%proc.name file=%fd.name cmdline=%proc.cmdline)
  priority: WARNING
  tags: [container, ssh, credentials, mitre_credential_access]
```

**Step 4: Test with dry-run**
```bash
# Validate rule syntax without running Falco
falco -V my-rules.yaml

# Test against a captured scap file
falco -o engine.kind=replay -o engine.replay.capture_file=capture.scap -r my-rules.yaml

# Run Falco and watch for specific rule
falco -r /etc/falco/falco_rules.yaml -r my-rules.yaml 2>&1 | grep "SSH private key"
```

**Step 5: Check for noise**
```bash
# Run against live traffic for 60 seconds
falco -M 60 -r /etc/falco/falco_rules.yaml -r my-rules.yaml 2>&1 | head -100
# If too many events, add more specific conditions or exceptions
```

## Default Rules Reference

Falco installs only the stable ruleset (`/etc/falco/falco_rules.yaml`, 25 rules). Incubating and sandbox rulesets are separate artifacts that you opt into with falcoctl or the chart. See `references/default-rules.md` for names and which ruleset holds them.

## Falco Plugin System

Falco's plugin system extends detection beyond syscalls to other event sources:

### Plugin Architecture

```
Event Source Plugin
  ├── Provides a new event stream (e.g., AWS CloudTrail events)
  ├── Loaded by Falco as a shared library (.so)
  ├── Exposes: event fields (new fields usable in rules)
  └── Produces: events that Falco rules can evaluate against

Extractor Plugin
  ├── Adds new fields to existing event sources
  └── Does not produce events; just adds extractable fields
```

See `references/plugin-examples.md` for full AWS CloudTrail plugin setup, rule fields, and example rules, plus a Kubernetes Audit plugin example rule.

### Available Plugins

| Plugin | Event Source | Detects |
|---|---|---|
| `cloudtrail` | AWS CloudTrail | AWS API activity, IAM changes, config changes |
| `k8saudit` (also `-eks`, `-gke`, `-aks`, `-ovh`) | Kubernetes Audit Log | K8s API activity, RBAC changes, pod creation |
| `okta` | Okta System Log | Okta authentication, user management, SSO |
| `github` | GitHub webhooks | Repository and organization activity |
| `gcpaudit` (source `gcp_auditlog`) | GCP Cloud Audit | GCP API activity |
| `kafka` | Kafka topic | Events consumed from Kafka |
| `container` | syscall (extraction) | `container.*` and basic `k8s.*` fields |
| `k8smeta` | syscall (extraction) | Kubernetes workload metadata from k8s-metacollector |

The registry in `falcosecurity/plugins` also lists third-party plugins.

## Falcosidekick

Falcosidekick is a companion service that receives Falco alerts and routes them to any of 60+ output destinations.

### Architecture

```
Falco (generates alerts)
  └── JSON events to stdout or HTTP endpoint
        ↓
Falcosidekick (sidecar or separate service)
  └── Receives alerts via HTTP (Falco sends to http_output.url)
  └── Filters alerts by priority, rule, tags, etc.
  └── Routes to multiple outputs simultaneously
        ├── Slack, Teams, Discord
        ├── PagerDuty, OpsGenie, VictorOps
        ├── Elasticsearch, OpenSearch, Loki
        ├── Splunk HEC, Datadog, Dynatrace
        ├── AWS SQS, SNS, CloudWatch, Lambda
        ├── GCP Pub/Sub
        ├── Azure Event Hub, Log Analytics
        ├── Kafka
        ├── Webhook (any HTTP endpoint)
        └── falco-talon (automated response)
```

### Falcosidekick Configuration

```yaml
# values.yaml for the falco chart (Falcosidekick 2.x keys)
falcosidekick:
  enabled: true
  config:
    # Slack integration
    slack:
      webhookurl: "https://hooks.slack.com/services/T.../B.../..."
      channel: "#security-alerts"
      footer: "Falco Runtime Security"
      icon: "https://example.com/falco-icon.png"
      minimumpriority: "warning"    # Only WARNING and above to Slack

    # PagerDuty for critical alerts
    pagerduty:
      routingkey: "your-pagerduty-routing-key"
      minimumpriority: "critical"   # Only CRITICAL+ to PagerDuty

    # Elasticsearch for all alerts
    elasticsearch:
      hostport: "https://elasticsearch:9200"
      index: "falco-events"
      minimumpriority: "debug"      # All events to Elasticsearch

    # falco-talon for automated response
    talon:
      address: "http://falco-talon:2803"
      minimumpriority: "warning"
```

Falcosidekick v3 (beta, chart `falcosidekick-v2`) uses snake_case output files and `talon.host` instead of `talon.address`; follow its migration guide before moving.

### Falcosidekick-UI

Falcosidekick includes a built-in web UI for visualizing Falco alerts:
```yaml
webui:
  enabled: true
  replicaCount: 1
  service:
    port: 2802
  # Access at http://falcosidekick-ui:2802
```

## falco-talon (Automated Response)

falco-talon is the response engine for Falco — automates actions when Falco rules fire.

### Architecture

```
Falco Rule Fires
  ↓
Falcosidekick (routes to talon via webhook)
  ↓
falco-talon
  └── Matches event to talon rules
  └── Runs the rule's actions (actionners):
        ├── Kubernetes: terminate, delete, label, annotate, network policy, exec, script,
        │   cordon, drain, log, tcpdump, sysdig capture, download
        ├── Calico / Cilium network policy
        ├── AWS Lambda or GCP Cloud Function invocation
        └── Notifiers (Slack, SMTP, webhook, Kubernetes events)
```

### Talon Rule Syntax

```yaml
# talon rules file
- action: Terminate Pod
  actionner: kubernetes:terminate
  parameters:
    grace_period_seconds: 5
    ignore_daemonsets: true
    ignore_statefulsets: false

- action: Label Pod as Suspicious
  actionner: kubernetes:label
  parameters:
    labels:
      suspicious: "true"

- rule: Terminal shell outside system namespaces
  match:
    rules:
      - Terminal shell in container
    output_fields:
      - k8s.ns.name!=kube-system, k8s.ns.name!=falco
  actions:
    - action: Label Pod as Suspicious
```

To act on cloud resources (isolating a VM, disabling a credential), invoke your own Lambda or Cloud Function and put that logic there.

### Automated Response Best Practices

1. **Start with notification-only** — don't auto-terminate pods until rules are well-tuned
2. **Test in non-production** — verify rules are accurate before enabling enforcement in production
3. **Use label-based quarantine** — add a label plus NetworkPolicy to isolate rather than delete (preserve forensic evidence)
4. **Keep destructive actions out of automatic rules** unless a human-approved workflow in your SOAR drives them
5. **Log all automated actions** — audit trail for automated responses
6. **Never auto-respond to noisy rules** — only automate responses for high-confidence, low-false-positive rules

## Performance and Tuning

Covers driver ring buffer sizing, event drop diagnosis, and rule-condition performance (expensive `glob`/`pmatch` conditions, macro-based filtering, priority filtering). See `references/performance-tuning.md` for full tuning configuration and examples.

## Deployment (Helm)

```bash
# Add Falco Helm repo
helm repo add falcosecurity https://falcosecurity.github.io/charts && helm repo update

# Install Falco with modern eBPF driver
helm install falco falcosecurity/falco \
  --namespace falco --create-namespace \
  --set driver.kind=modern_ebpf \
  --set falcosidekick.enabled=true \
  --set falcosidekick.webui.enabled=true \
  --set collectors.kubernetes.enabled=true  # K8s metadata via k8smeta
# The chart default is driver.kind=auto. Add --set responseActions.enabled=true to deploy falco-talon.

kubectl get pods -n falco
kubectl logs -n falco ds/falco | grep "Falco initialized"
```

## Official Vendor Sources
Cite and fetch only these domains for Falco; anything else needs owner vetting.
- Vendor: The Falco Project (falcosecurity, CNCF)
- Domains: `falco.org`, `github.com/falcosecurity`, `falcosecurity.github.io`
- Key pages: https://falco.org/blog/falco-0-45-2/, https://falco.org/docs/setup/, https://github.com/falcosecurity/falco/blob/master/falco.yaml

## Post-Quantum Cryptography (PQC)

As of December 2026, Falco has no documented PQC configuration. Its TLS surfaces are the embedded webserver (`webserver.ssl_enabled`) and `http_output` (with optional mutual TLS); the gRPC output was removed in 0.44.0. Falco 0.45.2 bundles OpenSSL 3.5.9, the line that adds ML-KEM, but Falco's docs do not state which key-exchange groups its endpoints negotiate, so confirm with a handshake test.

- Always send alerts over `http_output` with mutual TLS to a local Falcosidekick or collector rather than across networks. Falcosidekick is Go, so build it with Go 1.24+ and a go.mod `go` line of 1.24 or higher to get X25519MLKEM768 by default.
- Never expose the webserver beyond the node or pod network. Former gRPC consumers use `http_output` or Falcosidekick.
- Release artifacts and rules are signed with Cosign/Sigstore (ECDSA, classical). Verify the signatures anyway, and treat rule distribution as a classical-trust channel. See the `pki` skill for signature migration.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Falco kernel architecture: modern eBPF probe design, ring buffer mechanics, Falco rule evaluation pipeline, plugin framework internals, Falcosidekick routing logic, falco-talon response engine, kernel driver compatibility matrix.
- `references/default-rules.md` -- Rule names by ruleset (stable, incubating, sandbox).
- `references/encryption.md` -- `falco.yaml` TLS defaults (webserver, `http_output` mTLS), gRPC removal, storage, PQ status, actions, sources.
- `references/plugin-examples.md` -- AWS CloudTrail plugin setup, rule fields, and example rules; Kubernetes Audit plugin example rule.
- `references/performance-tuning.md` -- Ring buffer tuning, event drop diagnosis, and rule condition performance optimization.

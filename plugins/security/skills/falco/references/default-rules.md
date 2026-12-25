# Falco Default Rules Reference

Rules ship in three rulesets from `falcosecurity/rules` (as of December 2026: `falco-rules` 5.2.0). Only the stable set is installed by default (`/etc/falco/falco_rules.yaml`). Enable the others deliberately with falcoctl or the chart, and tune them first.

## Stable (25 rules, loaded by default)

- Files and credentials: `Directory traversal monitored file read`, `Read sensitive file trusted after startup`, `Read sensitive file untrusted`, `Search Private Keys or Passwords`, `Find AWS Credentials`, `Clear Log Activities`, `Remove Bulk Data from Disk`, `Create Symlink Over Sensitive Files`, `Create Hardlink Over Sensitive Files`
- Shells and execution: `Run shell untrusted`, `System user interactive`, `Terminal shell in container`, `Execution from /dev/shm`, `Drop and execute new binary in container`, `Fileless execution via memfd_create`
- Network: `Contact K8S API Server From Container`, `Netcat Remote Code Execution in Container`, `Packet socket created in container`, `Redirect STDOUT/STDIN to Network Connection in Container`, `Disallowed SSH Connection Non Standard Port`
- Escape and kernel: `Linux Kernel Module Injection Detected`, `Debugfs Launched in Privileged Container`, `Detect release_agent File Container Escapes`, `PTRACE attached to process`, `PTRACE anti-debug attempt`

## Incubating (examples)

`Contact cloud metadata service from container`, `Contact EC2 Instance Metadata Service From Container`, `Launch Package Management Process in Container`, `Launch Suspicious Network Tool in Container`, `Launch Privileged Container`, `Change thread namespace`, `Set Setuid or Setgid bit`, `Non sudo setuid`, `Read ssh information`, `Adding ssh keys to authorized_keys`, `Unexpected UDP Traffic`

## Sandbox (examples)

`Write below root`, `Write below etc`, `Write below binary dir`, `Modify binary dirs`, `Mkdir binary dirs`, `Launch Sensitive Mount Container`, `Detect outbound connections to common miner pool ports`, `Update Package Repository`. Version 6.2.0 added two GPU rules, `Container Accessing GPU Device` and `GPU Management Tool Run in Container`, both disabled by default.

Sources: https://github.com/falcosecurity/rules/tree/main/rules, https://falco.org/blog/falco-0-45-0/

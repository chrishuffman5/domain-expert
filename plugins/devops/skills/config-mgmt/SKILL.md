---
name: config-mgmt
description: "Routes configuration management requests to the correct technology skill and compares Chef, Puppet, SaltStack, and Ansible for server configuration and compliance. WHEN: \"configuration management\", \"config management comparison\", \"Chef vs Puppet\", \"Chef vs Ansible\", \"server configuration\", \"compliance automation\", \"desired state configuration\", \"convergence\". Do NOT use for tool-specific syntax or debugging — use the `chef`, `puppet`, `saltstack`, or `ansible` skill directly."
license: MIT
---

# Configuration Management Router

This skill routes configuration management requests to the right technology skill and covers cross-tool comparison. Determine which technology best matches the request, then read that skill's SKILL.md for implementation depth.

## Decision Matrix

| Signal | Skill |
|--------|----------|
| Chef, cookbook, recipe, knife, Chef Infra, InSpec, Habitat | `chef` |
| Puppet, manifest, module, Facter, Hiera, PuppetDB, Bolt | `puppet` |
| SaltStack, Salt, minion, grain, pillar, state file, salt-master | `saltstack` |
| Ansible, playbook, role, inventory, AWX | `ansible` |
| Config management comparison, "which tool" | Handle directly (below) |

## Comparison Matrix

| Dimension | Chef | Puppet | SaltStack | Ansible |
|---|---|---|---|---|
| **Language** | Ruby DSL | Puppet DSL | YAML + Jinja2 | YAML + Jinja2 |
| **Architecture** | Client-server (agent) | Client-server (agent) | Client-server (agent) or agentless | Agentless (SSH) |
| **Model** | Imperative (convergent) | Declarative | Declarative + imperative | Procedural (idempotent) |
| **Agent** | chef-client | puppet-agent | salt-minion | None |
| **Pull/Push** | Pull (agent polls server) | Pull (agent polls server) | Push or pull | Push (SSH) |
| **Communication** | HTTPS (client → server) | HTTPS (agent → server) | ZeroMQ or SSH | SSH / WinRM |
| **Scalability** | Good (10K+ nodes) | Good (10K+ nodes) | Excellent (10K+ nodes) | Moderate (SSH limits) |
| **Learning curve** | High (Ruby required) | Medium (Puppet DSL) | Medium (YAML + Jinja2) | Low (YAML) |
| **Vendor** | Progress | Perforce; OpenVox community fork | Broadcom | Red Hat |
| **Current line** | Infra Client 19 LTS | Puppet 9 / OpenVox 9 | 3008 LTS | ansible-core 2.22 |
| **License** | Apache 2.0 source; binaries need a Progress licence | Puppet Core commercial (free to 25 nodes, non-production); OpenVox Apache 2.0 | Apache 2.0 | GPL v3 (AAP by subscription) |

Check licensing before recommending Chef or Puppet: see the `chef` and `puppet` skills. For Puppet, always ask whether the user runs Puppet Core/Enterprise or OpenVox.

### When to Choose

| Scenario | Recommended | Why |
|---|---|---|
| Greenfield, simple needs | Ansible | Lowest barrier, agentless, huge module ecosystem |
| Large fleet (10K+ servers) | SaltStack or Puppet | Agent-based scales better, faster execution |
| Enterprise compliance | Chef (InSpec) or Puppet | Mature compliance frameworks |
| Windows-heavy environment | Puppet or Ansible | Strong Windows support, DSC integration |
| Network devices | Ansible | Best network module ecosystem |
| Cloud-native / containers | Ansible or SaltStack | Better cloud integration, less agent overhead |
| Existing Ruby team | Chef | Ruby DSL feels natural |

## Configuration Management Concepts

Load `references/concepts.md` for foundational CM patterns.

### Convergence

All CM tools aim for **convergence** — bringing a system from its current state to the desired state:

1. **Detect** current state (package installed? file content? service running?)
2. **Compare** current vs desired
3. **Remediate** if different (install, update, restart)
4. **Report** what changed

### Agent vs Agentless

| Aspect | Agent-Based (Chef, Puppet, Salt) | Agentless (Ansible) |
|---|---|---|
| **Continuous enforcement** | Agent runs periodically (every 30 min) | Only when playbook runs |
| **Speed at scale** | Faster (local execution) | Slower (SSH per host) |
| **Bootstrap** | Must install agent first | SSH access sufficient |
| **Firewall** | Agent initiates outbound (simpler) | Control node needs inbound SSH |
| **Overhead** | Agent process on every node | No overhead on managed nodes |

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

Configuration-management transports differ sharply in quantum exposure, because every catalog, state, or module push can carry secrets (harvest-now-decrypt-later).

- SSH-based (Ansible, salt-ssh): inherits OpenSSH; 10.0 defaults to hybrid `mlkem768x25519-sha256`, so upgrading control nodes and targets is the whole fix. See the `ansible` skill.
- HTTPS agent/server with a private CA (Puppet, Chef): both the server stack (JVM: hybrid TLS in JDK 27+ and 25.0.5+ (JEP 527); embedded nginx/OpenSSL 3.5+) and the agent's bundled OpenSSL must support hybrid groups, and the tool CAs/request-signing keys are RSA. See the `puppet` and `chef` skills.
- Salt's ZeroMQ transport uses Salt's own RSA keys with no PQ option; isolate it and keep secrets out of pillar. See the `saltstack` skill.
- Always prefer runtime secret fetches over hybrid TLS to secrets encrypted to classical public keys in Git (hiera-eyaml, GPG pillar, chef-vault).

## Reference Files

- `references/concepts.md` — Configuration management theory (convergence, idempotency, desired state, compliance as code, drift remediation)

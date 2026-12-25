---
name: fortinet-sdwan
description: "Expert coverage of Fortinet SD-WAN across all FortiOS versions: FortiGate SD-WAN edge architecture, health checks, SD-WAN rules and steering strategies, ADVPN/ADVPN 2.0, ISDB application steering, FortiManager orchestration, FortiSASE integration, and ZTNA. Use for \"Fortinet SD-WAN\", \"FortiGate SD-WAN\", \"ADVPN\", \"FortiOS SD-WAN\", \"FortiManager SD-WAN\", \"SD-WAN health check\", \"SD-WAN rules\", \"FortiSASE\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `sd-wan` skill."
license: MIT
---

# Fortinet SD-WAN

This skill covers Fortinet SD-WAN built natively into FortiOS, focused on the 7.4, 7.6 and 8.0 release branches.

**Latest releases (as of December 2026):** FortiOS 8.0.3 (newest), 7.6.9 and 7.4.14. Check maturity level, release notes and lifecycle dates (`support.fortinet.com`) before choosing a build. SSL VPN tunnel mode is removed from 7.6.3, so remote access designs use IPsec or ZTNA.

Areas of expertise include:

- FortiGate as converged SD-WAN edge and NGFW (no separate SD-WAN appliance)
- SD-WAN zones, members, health checks (performance SLAs)
- SD-WAN rules and steering modes (auto, manual, best quality, lowest cost, load balancing)
- ADVPN (classic) and ADVPN 2.0 dynamic mesh architecture
- ISDB (Internet Service Database) and FortiGuard application steering
- IPsec overlay creation (hub-spoke, per-transport overlays)
- FortiManager centralized orchestration and template management
- FortiAnalyzer SD-WAN analytics and SLA reporting
- FortiSASE integration for cloud-delivered security
- ZTNA proxy with SD-WAN traffic steering
- FortiClient unified agent integration

When a question is version-specific, consult the matching `references/versions/` file. When the version is unknown, provide general guidance and note where behavior differs.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Use diagnostics commands below; identify health check, rule, or overlay issues
   - **Rule design** -- Load `references/best-practices.md` for steering strategy selection and rule ordering
   - **Architecture** -- Load `references/architecture.md` for overlay design, ADVPN, health check mechanics
   - **Administration** -- Follow FortiManager orchestration guidance below
   - **Integration** -- FortiSASE, ZTNA, FortiClient guidance

2. **Identify version** -- Determine FortiOS version. If unclear, ask. Version matters for ADVPN 2.0 (7.4.2+), rule load balancing syntax (7.4.1+), and SD-WAN volume quotas (8.0).

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Fortinet SD-WAN-specific reasoning, not generic SD-WAN advice.

5. **Recommend** -- Provide actionable guidance with FortiOS CLI examples.

6. **Verify** -- Suggest validation commands (`diagnose sys sdwan`, `get router info sdwan`).

## Core Architecture

### Converged Design
Fortinet SD-WAN is built natively into FortiOS. There is no separate SD-WAN controller appliance:
- **FortiGate** IS the SD-WAN edge, security device, and router -- single appliance
- **FortiManager** provides centralized orchestration for multi-site deployments
- **FortiAnalyzer** provides log aggregation, SD-WAN analytics, and SLA reporting
- **FortiSASE** provides cloud-delivered security integrated with SD-WAN

### Deployment Patterns
- **Hub-and-Spoke**: Branch FortiGates (spokes) connect via IPsec overlays to hub FortiGate(s)
- **Full-Mesh**: Direct branch-to-branch tunnels (ADVPN enables dynamic mesh from hub-spoke base)
- **Dual-Hub**: Two hub sites for redundancy; traffic selects best hub per SD-WAN rules
- **Multi-Region**: Regional hubs per geographic zone; spokes connect to regional hub

## SD-WAN Configuration Model

### SD-WAN Zones
Zones group SD-WAN members logically. Firewall policies reference zones, not individual interfaces:
```
config system sdwan
  config zone
    edit "UNDERLAY"
    next
    edit "OVERLAY"
    next
  end
end
```

**Key principle**: Adding or removing WAN interfaces from a zone does not require firewall policy changes. Design zones around transport type (underlay, overlay) or security domain.

### SD-WAN Members
Members are the WAN interfaces and tunnel interfaces participating in SD-WAN:
```
config system sdwan
  config members
    edit 1
      set interface "wan1"
      set zone "UNDERLAY"
      set gateway 203.0.113.1
      set cost 10
      set priority 1
    next
    edit 2
      set interface "HUB1_OVERLAY"
      set zone "OVERLAY"
      set cost 5
    next
  end
end
```

Member attributes:
- **cost**: Relative cost for lowest-cost (`mode sla`) steering
- **priority**: Lower number = higher priority for failover ordering
- **weight** / **volume-ratio**: Proportional distribution when load balancing
- **transport-group**: Underlay grouping used by ADVPN 2.0 (7.4.2+)
- **status**: enable/disable member without removing it

### Health Checks (Performance SLAs)
Health checks probe remote targets and measure path quality:
```
config system sdwan
  config health-check
    edit "INTERNET-SLA"
      set server "8.8.8.8" "1.1.1.1"
      set protocol ping
      set interval 500
      set failtime 5
      set recoverytime 5
      set members 1 2
      config sla
        edit 1
          set latency-threshold 150
          set jitter-threshold 30
          set packetloss-threshold 2
        next
      end
    next
  end
end
```

**Probe protocols** (`set protocol`): `ping`, `tcp-echo`, `udp-echo`, `tcp-connect`, `http`, `https`, `dns`, `ftp`, `twamp`
**Metrics collected**: latency, jitter, packet loss, MOS (for VoIP quality)

**Passive health checks** (`set detect-mode passive` or `prefer-passive`): Derive SLA metrics from real traffic instead of, or before, active probes. Reduces probe overhead.

## SD-WAN Rules (Traffic Steering)

Rules are processed top-down; first matching rule governs path selection.

### Steering Strategies

| Strategy (GUI) | CLI | Behavior | Best For |
|---|---|---|---|
| **Automatic** | `set mode auto` | Choose by link quality automatically | Simple designs |
| **Manual** | `set mode manual` | Fixed interface preference order | Static paths, simple failover |
| **Best Quality** | `set mode priority` + `link-cost-factor` | Prefer the member with the best metric | Voice, video, real-time |
| **Lowest Cost (SLA)** | `set mode sla` + `config sla` | Among members meeting the SLA, prefer lowest cost / configured order | General and SaaS traffic |
| **Load balancing** | `set load-balance enable` (7.4.1+, on `manual` or `sla`) | Distribute sessions across eligible members | Bulk transfers, aggregate throughput |

`best-quality`, `lowest-cost` and `maximize-bandwidth` are not CLI values. The `load-balance` rule mode exists only up to 7.4.0. Use `hold-down-time` or SLA stickiness to limit path changes for long-lived sessions.

### Rule Configuration
```
config system sdwan
  config service
    edit 1
      set name "VOICE-STEERING"
      set mode priority
      set link-cost-factor latency
      set health-check "VOICE-SLA"
      set dst "VOICE-SERVERS"
      set priority-members 3 1
    next
    edit 2
      set name "SAAS-TRAFFIC"
      set mode sla
      config sla
        edit "INTERNET-SLA"
          set id 1
        next
      end
      set priority-members 1 2
      set internet-service enable
      set internet-service-name "Microsoft-Office365" "Salesforce"
    next
  end
end
```

## Application Steering

### ISDB (Internet Service Database)
FortiGuard-maintained database of SaaS applications identified by IP prefix/port/protocol:
- Includes O365, Salesforce, AWS, Azure, GCP, Zoom, Webex, YouTube, and thousands more
- SD-WAN rules reference ISDB entries by name -- no manual IP prefix maintenance
- Automatic updates from FortiGuard cloud
```
set internet-service enable
set internet-service-name "Microsoft-Office365" "Microsoft-Teams"
```

### FortiGuard Application Signatures
DPI engine classifies applications using L7 signatures, TLS SNI, behavioral analysis:
```
set internet-service enable
set internet-service-app-ctrl 1234 5678   # application control IDs, inside an SD-WAN rule
```

## ADVPN (Auto Discovery VPN)

### ADVPN Classic
Hub-spoke IPsec overlay with automatic shortcut tunnels:
- Hub receives spoke-to-spoke traffic and sends "shortcut advice" to both spokes
- Spokes negotiate a direct IPsec tunnel bypassing the hub
- Shortcut maintained while traffic is active; torn down after idle timeout
- **Limitation**: Shortcut selection is not driven by SD-WAN quality data

### ADVPN 2.0 (FortiOS 7.4.2+)
Shortcut selection integrated with SD-WAN:

1. **Discovery**: Spoke learns the remote spoke's available underlays and their health
2. **Path Selection**: Spoke selects the shortcut locally from SD-WAN health data
3. **Health Updates**: Health is exchanged over active shortcuts and re-evaluated

Enable it on the spoke SD-WAN overlay zone:
```
config system sdwan
  config zone
    edit "OVERLAY"
      set advpn-select enable
      set advpn-health-check "OVERLAY-SLA"
    next
  end
  config members
    edit 3
      set transport-group 1
    next
  end
end
```

FortiOS 7.6 extends ADVPN 2.0 shortcut handling; see `references/versions/7.6.md`.

## FortiManager Orchestration

FortiManager provides centralized SD-WAN management at scale:
- **SD-WAN templates**: Push consistent SD-WAN zone, member, health check, and rule configuration to all managed FortiGates
- **ADOM-based management**: Administrative domains isolate management of different customer/site groups
- **Central SD-WAN policy**: Define and push SD-WAN rules centrally
- **Software management**: Centralized firmware upgrade scheduling
- **Compliance checking**: Verify configuration consistency across all managed devices

## FortiSASE Integration

FortiSASE provides cloud-delivered security integrated with on-premises SD-WAN:
- FortiGate branches establish IPsec tunnels to nearest FortiSASE PoP
- SD-WAN rules steer internet-bound traffic to FortiSASE for cloud inspection
- FortiSASE services: SWG, CASB, FWaaS, ZTNA, DNS Security
- FortiManager provides single-pane management for FortiGate + FortiSASE policy

## ZTNA Integration

FortiGate ZTNA access proxy verifies device and user trust before granting application access:
- Client posture checks via FortiClient EMS
- User identity via LDAP/SAML/RADIUS
- Works with SD-WAN for optimal traffic path selection
- Replaces traditional VPN for application-specific access

## Troubleshooting

### SD-WAN Diagnostic Commands
```
# Show SD-WAN member status and health check results
diagnose sys sdwan health-check

# Show all SD-WAN member states
diagnose sys sdwan member

# Show SD-WAN routing/path selection
diagnose sys sdwan service

# Show active sessions with SD-WAN interface
diagnose sys sdwan session-id

# Detailed health check metrics
diagnose sys sdwan health-check status "INTERNET-SLA"

# Performance SLA member status for specific rule
get router info sdwan service 1
```

### Overlay Diagnostics
```
# ADVPN shortcut status
diagnose vpn ike gateway list
diagnose vpn tunnel list

# Real-time packet sniffer
diagnose sniffer packet wan1 "host 8.8.8.8" 4 0 l
```

### Common Issue Resolution

| Symptom | First Check |
|---|---|
| Interface not selected for traffic | `diag sys sdwan service` -- check rule match and health check pass |
| Health check failing | `diag sys sdwan health-check status` -- check probe responses; verify firewall policy allows probes |
| ADVPN shortcut not forming | `diag vpn ike gateway list` -- check IKE negotiation; verify ADVPN settings on hub |
| Asymmetric routing | Check SD-WAN zone/member order; review implicit rules |
| High latency on overlay | `diag sys sdwan health-check` -- check underlay quality; ADVPN shortcut vs hub path? |

## Common Pitfalls

1. **Health check interval too aggressive** -- 100ms intervals on dozens of members generate significant probe traffic. Use 500ms for most health checks; reserve 100ms for critical voice SLAs only.

2. **SD-WAN rule order matters** -- Rules are top-down first-match. A broad rule above a specific rule shadows it. Place most specific rules at the top.

3. **ISDB vs manual prefixes** -- Always prefer ISDB for SaaS application steering. Manual IP prefix lists become stale as SaaS providers change IP ranges.

4. **Confusing priority-members with member priority** -- `priority-members` in an SD-WAN rule specifies the preferred member order for that rule. `priority` on the member object is a global attribute used for failover ordering.

5. **No SLA log periods** -- `sla-fail-log-period` and `sla-pass-log-period` on a health check default to 0, so periodic SLA logs are not generated. Set both when FortiAnalyzer SLA trending is needed.

6. **Expecting ADVPN 2.0 below 7.4.2** -- Zone `advpn-select` does not exist on earlier builds; shortcuts there are not selected from SD-WAN health data.

7. **Forgetting to reference health check in SD-WAN rule** -- An SD-WAN rule without a health check reference cannot perform quality-based steering. Always associate a health check with non-manual rules.

8. **FortiManager template ordering** -- SD-WAN zone configuration must be pushed before SD-WAN member configuration. Verify template dependencies in FortiManager.

## Official Vendor Sources
Cite and fetch only these domains for Fortinet SD-WAN (FortiOS); anything else needs owner vetting.
- Vendor: Fortinet
- Domains: `docs.fortinet.com`
- Key pages: https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/229631, https://docs.fortinet.com/document/fortigate/7.6.0/new-features/90507, https://docs.fortinet.com/document/fortigate/8.0.0/new-features/316673
- Forum posts (community.fortinet.com) and the Ansible collection docs on docs.ansible.com are not Fortinet documentation: don't cite them.

## Post-Quantum Cryptography (PQC)

As of 2026-12, SD-WAN overlays can use hybrid ML-KEM from FortiOS 7.6.1 via IKEv2 `addke1`..`addke7` (RFC 9370), with ML-DSA/SLH-DSA certificate authentication in 8.0. FortiOS 7.2 and 7.4 have no ML-KEM option. ADVPN shortcut, FortiManager template and FortiSASE PoP support are not documented.

- Always move overlays from IKEv1 to IKEv2 first, because `addke*` exists only for IKEv2. Re-test ADVPN and BGP-on-loopback after the change.
- Always configure identical `addke1 ml-kem-768` (plus `dhgrp 20 21`) on the hub and every spoke. A spoke with mismatched rounds fails to connect to the dial-up hub.
- Roll out as a parallel PQ overlay per transport, added as a preferred SD-WAN member, with the classical overlay as fallback. Retire the classical overlays once all spokes are PQ, so no fallback is silent.
- Never use `kyber*`, `frodo-*`, `bike-*` or `hqc*` values toward non-Fortinet peers, because they are pre-standard.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for overlay CLI, rollout pattern, verification and interim hardening. The `fortios` skill covers the rest of FortiOS PQC.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 7.4 | `references/versions/7.4.md` | ADVPN 2.0 introduction (7.4.2), rule load-balance syntax change (7.4.1) |
| 7.6 | `references/versions/7.6.md` | ADVPN 2.0 enhancements, ML-KEM overlays, SSL VPN tunnel mode removal |
| 8.0 | `references/versions/8.0.md` | Volume quotas and overage, duplication thresholds, ML-DSA/SLH-DSA |

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- FortiGate edge architecture, health check mechanics, ADVPN/ADVPN 2.0 internals, overlay creation, link quality monitoring. Read for "how does X work" questions.
- `references/best-practices.md` -- SD-WAN rule design, ADVPN 2.0 deployment, FortiSASE integration, ZTNA patterns, operational monitoring. Read for design and operations questions.
- `references/encryption.md` -- Storage/transport encryption baseline, PQ status, actions, sources.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status, configuration, verification, interim hardening. Read for any PQC, ML-KEM, ML-DSA, harvest-now-decrypt-later or CNSA 2.0 question.

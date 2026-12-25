# Fortinet SD-WAN Architecture Reference

## FortiGate as SD-WAN Edge

Fortinet SD-WAN is built natively into FortiOS. The FortiGate is the SD-WAN edge, NGFW, and router in a single appliance. There is no separate SD-WAN controller.

### Component Roles

| Component | Role |
|---|---|
| **FortiGate** | SD-WAN edge: policy enforcement, routing, VPN, security, QoS |
| **FortiManager** | Centralized orchestration: template-based config, SD-WAN policy push, software upgrades |
| **FortiAnalyzer** | Log aggregation, SD-WAN analytics, application visibility, SLA reporting |
| **FortiSASE** | Cloud-delivered security (SWG, CASB, ZTNA, FWaaS) integrated with SD-WAN |
| **FortiClient** | Unified endpoint agent: ZTNA, VPN, EDR, telemetry |

### Architecture Implications

- **No controller dependency**: FortiGate operates autonomously for SD-WAN decisions. If FortiManager goes down, all SD-WAN steering continues locally.
- **Converged security**: NGFW inspection (AV, IPS, web filtering, sandboxing) runs on the same appliance as SD-WAN -- no additional security device needed.
- **FortiASIC acceleration**: NP7 and NP7Lite (SoC5/SP5) hardware acceleration handles IPsec encryption, routing, and firewall at wire speed (limitations: proxy-mode and some ALG traffic cannot be offloaded).

## SD-WAN Configuration Structure

```
config system sdwan
  config zone           # Logical groupings of members
  config members        # WAN interfaces and tunnel interfaces
  config health-check   # Performance SLA probes
  config service        # SD-WAN rules (traffic steering)
  config neighbor       # BGP neighbors for overlay routing
end
```

### Zones

SD-WAN zones group members logically. Firewall policies reference zones instead of individual interfaces, enabling interface changes without policy rewrites.

Recommended zone design:
- **UNDERLAY**: Physical WAN interfaces (wan1, wan2, lte)
- **OVERLAY**: IPsec tunnel interfaces (hub overlays per transport)
- Optionally: separate zones per transport type (OVERLAY-MPLS, OVERLAY-INET)

Zone attribute `service-sla-tie-break` controls tie-break behavior:
- `cfg-order` (default): Use member order in configuration
- `fib-best-match`: Use routing table best match
- `input-device`: Use the interface the traffic arrived on
- `priority`: Use member priority (7.6.4+)

### Members

Members are physical or logical interfaces participating in SD-WAN:

Key attributes:
- **interface**: The WAN or tunnel interface name
- **zone**: Which SD-WAN zone the member belongs to
- **gateway**: Next-hop gateway for underlay interfaces
- **cost**: Relative cost (used by `mode sla` lowest-cost steering); lower = preferred
- **priority**: Failover priority; lower number = higher priority
- **weight**: Distribution weight for load balancing
- **volume-ratio**: Share used for measured-volume-based load balancing
- **transport-group**: Underlay grouping for ADVPN 2.0 (7.4.2+)
- **status**: Enable/disable without removing from configuration

### Health Checks (Performance SLAs)

Health checks actively probe remote endpoints to measure path quality.

**Probe protocols**:
- ICMP (ping) -- simplest, lowest overhead
- TCP-echo -- tests TCP port reachability
- UDP-echo -- tests UDP path
- TCP-connect -- measures the TCP handshake to a port
- HTTP/HTTPS -- full application-layer probe (validates web server response)
- FTP -- downloads a file from an FTP server
- DNS -- probes DNS resolution
- TWAMP -- Two-Way Active Measurement Protocol (RFC 5357)

**Metrics collected**:
- **Latency**: Round-trip time (milliseconds)
- **Jitter**: Variation in latency between probes (milliseconds)
- **Packet loss**: Percentage of probes not returned
- **MOS**: Mean Opinion Score calculated from latency/jitter/loss (for VoIP quality)

**Timer parameters**:
- `interval`: Time between probes (default 500ms; range 20-3600000ms)
- `failtime`: Consecutive probe failures before marking member as SLA-failed
- `recoverytime`: Consecutive probe successes before marking member as SLA-recovered

**Passive health checks** (`set detect-mode passive` or `prefer-passive`):
- Derive SLA metrics from actual application traffic passing through the FortiGate
- No active probing required -- reduces bandwidth overhead
- Useful for applications with known traffic patterns where probe overhead is undesirable
- Can complement active probes for more accurate application-level SLA measurement

### SD-WAN Rules (Services)

Rules define traffic matching criteria and steering strategy:

**Matching criteria**:
- Source/destination address objects
- Internet service (ISDB entries)
- Application IDs (FortiGuard AppDB)
- Users/groups
- Protocol, port numbers

**Steering modes** (`set mode`):

- **`auto`**: Member chosen automatically from link quality.
- **`manual`**: Fixed order in `priority-members`; no quality ranking.
- **`priority`** (Best Quality): Ranks members by `link-cost-factor` (latency, jitter, packet-loss, inbandwidth, outbandwidth, bibandwidth or custom-profile-1). Use for real-time applications.
- **`sla`** (Lowest Cost): Considers members that meet the referenced SLA targets (`config sla`), then applies cost and order. Use for cost-sensitive traffic with a quality floor.
- **`load-balance enable`** (7.4.1+, with `manual` or `sla`): Distributes sessions across eligible members using `hash-mode`. It replaces the `load-balance` mode, which exists only up to 7.4.0.

`hold-down-time` delays fail-back and limits flapping.

## ADVPN Architecture

### Classic ADVPN

Classic ADVPN uses NHRP-like signaling piggybacked on IKE:

```
1. Spoke A sends traffic destined for Spoke B
2. Traffic flows through hub (normal hub-spoke path)
3. Hub detects spoke-to-spoke traffic flow
4. Hub sends "shortcut advice" (NHRP redirect) to both spokes
5. Spoke A and Spoke B negotiate direct IPsec tunnel (shortcut)
6. Subsequent traffic flows directly via shortcut
7. Shortcut torn down after idle timeout (no traffic)
```

**Limitations**:
- Shortcut selection not SD-WAN-aware (no quality-based shortcut choice)
- Hub must process initial traffic before shortcut forms
- Shortcut lifecycle not tied to SD-WAN health checks

### ADVPN 2.0 (FortiOS 7.4.2+)

ADVPN 2.0 integrates shortcut selection with SD-WAN:

**Architecture**:
- Hub serves as discovery broker but does NOT make path decisions for spokes
- Spokes make autonomous path selection using local SD-WAN rules and health checks
- Shortcuts participate in SD-WAN steering decisions

**Three control-plane mechanisms**:

1. **Discovery**: Originating spoke queries hub for remote spoke topology:
   - Available WAN interfaces (how many underlays the remote spoke has)
   - Overlay colors (which transport each interface uses)
   - Current health status per overlay
   
2. **Path Selection**: After discovery, originating spoke locally selects optimal shortcut:
   - Applies local SD-WAN rules (same rules used for hub-spoke traffic)
   - Evaluates discovered paths against SD-WAN health check thresholds
   - No hub involvement in the path decision

3. **Health Updates**: Active health monitoring over established shortcuts:
   - Periodic probe exchanges between spokes
   - Path selection continuously re-evaluates shortcut quality
   - Can switch to alternate shortcut or fall back to hub path if quality degrades

**Configuration pieces**:
```
# Hub phase1
config vpn ipsec phase1-interface
  edit "HUB_OVERLAY"
    set type dynamic
    set auto-discovery-sender enable
  next
end

# Spoke phase1
config vpn ipsec phase1-interface
  edit "HUB_OVERLAY"
    set auto-discovery-receiver enable
  next
end

# Spoke SD-WAN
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

## Overlay Creation (IPsec)

### Hub-Spoke IPsec Overlay

Standard overlay uses IKEv2 dialup IPsec:

```
# Hub phase1
config vpn ipsec phase1-interface
  edit "OVERLAY_HUB"
    set type dynamic
    set interface "wan1"
    set ike-version 2
    set proposal aes256gcm-prfsha384
    set dpd on-idle
    set auto-discovery-sender enable
    set add-route disable
    set network-overlay enable
    set net-device enable
  next
end

# Hub phase2
config vpn ipsec phase2-interface
  edit "OVERLAY_HUB_P2"
    set phase1name "OVERLAY_HUB"
    set proposal aes256gcm
    set auto-negotiate enable
  next
end
```

### Overlay per Transport Design

Best practice: one overlay per physical WAN transport type:
```
MPLS_OVERLAY    -> wan1 (MPLS circuit)
INET1_OVERLAY   -> wan2 (Broadband)
INET2_OVERLAY   -> wan3 (LTE backup)
```

Each overlay becomes an SD-WAN member in the OVERLAY zone. SD-WAN rules select the appropriate overlay based on application SLA requirements.

## Link Quality Monitoring

### FortiManager SD-WAN Monitor

FortiManager provides organization-wide SD-WAN visibility:
- Per-member latency, jitter, packet loss, MOS trending (24h/7d/30d)
- SLA compliance heatmap across all managed sites
- Application performance correlated with WAN health events
- Per-site performance comparison

### FortiAnalyzer SD-WAN Reports

Set SLA log periods on each health check so FortiAnalyzer receives SLA data:
```
config system sdwan
  config health-check
    edit "INTERNET-SLA"
      set sla-fail-log-period 10
      set sla-pass-log-period 30
    next
  end
end
```

FortiAnalyzer reports:
- Application SLA compliance over time
- Top sites with SLA violations
- WAN utilization by application
- Bandwidth trending per transport

### FortiGate GUI SD-WAN Monitor

Network > SD-WAN > SD-WAN Monitor:
- Real-time per-member bandwidth utilization
- Health check probe results (latency/jitter/loss) per member
- Session distribution across members

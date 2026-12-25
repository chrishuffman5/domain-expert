# Cisco Catalyst SD-WAN Architecture Reference

## Controller Infrastructure

### SD-WAN Manager (vManage)

**Role**: Management and orchestration plane.

- Single-pane-of-glass NMS; GUI, REST API (NETCONF southbound), dashboard analytics
- Manages device onboarding, feature/device templates, policy distribution, software upgrades, certificate provisioning
- Single instance or cluster (minimum 3 nodes) for HA and scale
- Cluster uses internal Elasticsearch + Cassandra data layer
- Manages controllers and edge routers with NETCONF carried over the DTLS/TLS control connections
- Release 20.18 added global search across devices, templates, policies, logs; guided Day-0 task flow

**Cluster Sizing**: node counts, device limits, vCPU, RAM and disk change per release. Take them from Cisco's Recommended Computing Resources page for the running release (linked from the Control Components compatibility matrix); never quote figures from memory.

### SD-WAN Controller (vSmart)

**Role**: Control-plane intelligence and OMP route reflector.

- Maintains TLS sessions to all WAN Edge devices
- Distributes routes (vRoutes), TLOCs, encryption keys, and policy
- Applies centralized control policy before advertising routes
- Failure does NOT break existing data-plane tunnels (BFD stays up)
- No new route/policy changes until recovery
- Scale and sizing: per the Recommended Computing Resources page for the release

### SD-WAN Validator (vBond)

**Role**: Initial device authentication and NAT traversal.

- First point of contact for any new WAN Edge device
- Authenticates against serial number whitelist maintained in SD-WAN Manager
- Facilitates NAT traversal (STUN-like behavior)
- Advertises vSmart and vManage addresses to authenticating edge devices
- Must have a public IP (or 1:1 NAT); deployed in DMZ
- Port 12346 UDP (DTLS)

## OMP (Overlay Management Protocol) Internals

### Protocol Mechanics
- TCP-based, runs inside DTLS/TLS sessions between WAN Edge and vSmart
- Designed similarly to BGP: uses keepalives, update messages, graceful restart
- Each WAN Edge establishes OMP session to all configured vSmart controllers
- vSmart acts as route reflector, not in the data path

### Route Types

| Route Type | Description | Key Attributes |
|---|---|---|
| vRoutes | Overlay prefixes (IPv4/IPv6) | Prefix, VPN-ID, originator, preference, site-id, tag |
| TLOC routes | Transport Locator endpoints | System-IP, color, encap, BFD status, preference |
| Service routes | Service chaining advertisements | Service type (FW, IDS), VPN-ID, IP |

### TLOC Mechanics

A TLOC is a 3-tuple: `(System-IP, Color, Encapsulation)`

**System-IP**: A loopback-like identifier unique to each WAN Edge. Never changes across reboots or moves. Used for OMP peering and tunnel identification.

**Color**: A logical label for a transport circuit. Standard colors:
- `mpls` -- Private MPLS circuit
- `biz-internet` -- Business-grade broadband
- `public-internet` -- Consumer broadband
- `private1` through `private6` -- Custom private labels
- `lte` -- Cellular WAN
- `3g` -- Legacy cellular
- Also available: `default`, `metro-ethernet`, `red`, `green`, `blue`, `gold`, `silver`, `bronze`, `custom1` to `custom3`

Color determines tunnel formation behavior:
- **Public colors** (public-internet, biz-internet): Attempt NAT traversal; use STUN via vBond
- **Private colors** (mpls, private1-6): Assume direct reachability; no NAT traversal
- **Restrict flag**: When set, TLOC only forms tunnels with TLOCs of the same color

**Encapsulation**: `ipsec` (standard) or `gre` (legacy, less common).

### OMP Route Advertisement Flow
```
WAN Edge originates vRoutes/TLOCs
    |
    v
OMP update sent to vSmart via DTLS/TLS
    |
    v
vSmart applies centralized control policy (filter, modify, reject)
    |
    v
vSmart advertises accepted routes to all other OMP peers
    |
    v
Remote WAN Edges receive routes, build IPsec tunnels to learned TLOCs
```

### OMP Graceful Restart
- Default timer: 12 hours (43,200 seconds)
- During vSmart unavailability, WAN Edge preserves cached OMP routes
- Data plane continues forwarding based on cached state
- If timer expires before vSmart recovery, WAN Edge purges all OMP routes
- Configurable in the OMP feature (graceful restart timer, seconds)

## Data Plane Architecture

### IPsec Tunnel Formation

1. WAN Edge learns remote TLOCs via OMP from vSmart
2. No IKE between WAN Edges: each WAN Edge generates its own AES-256 data-plane key per TLOC and advertises it in OMP (inside the DTLS/TLS control connection) to the SD-WAN Controller (vSmart), which reflects it to the peers (optional IPsec pairwise keys per peer pair); IKE is used only for tunnels to non-SD-WAN peers (SIG, third-party)
3. Keys rotate automatically on the rekey timer (no manual PSK or certificate management on tunnels)
4. IPsec ESP tunnel mode established; AES-256-GCM default cipher
5. BFD probes begin immediately inside the tunnel

**Tunnel scale considerations**:
- Full mesh: n*(n-1)/2 tunnels (100 sites = ~5,000 tunnels)
- Each tunnel consumes BFD probe bandwidth and CPU
- Use centralized control policy to restrict topology (hub-spoke, regional mesh) at scale

### BFD Path Quality Measurement

BFD probes inside each IPsec tunnel collect three metrics:
1. **Latency**: RTT of BFD hello packets (milliseconds)
2. **Jitter**: Variation in latency between consecutive probes (milliseconds)
3. **Packet Loss**: Percentage of BFD hellos not returned (percent)

**BFD Timers**:
```
hello-interval: 1000 ms (default)
multiplier: 7 (tunnel declared down after 7 missed hellos = 7s)
app-route polling-interval: 600 seconds (aggregate BFD stats for AAR)
app-route multiplier: 6 (use last 6 polling intervals)
```

**Tuning guidance**:
- Reduce hello-interval to 100ms for sub-second failover on critical tunnels
- Increase multiplier to reduce false positives on lossy transports
- Reduce app-route polling-interval to 60s for faster AAR response (increases CPU)

### VPN Segmentation

Cisco SD-WAN uses VPN IDs for network segmentation (analogous to VRFs):
- **VPN 0**: Transport VPN (WAN interfaces, control connections)
- **VPN 512**: Management VPN (out-of-band management)
- **VPN 1+**: Service VPNs (user traffic, applications)

Each VPN maintains a separate routing table. Traffic between VPNs requires explicit route leaking or centralized data policy.

## Catalyst Center Integration

Catalyst Center (formerly DNA Center) integrates with SD-WAN Manager:
- Unified intent-based policy across LAN (Catalyst switching) and WAN (SD-WAN)
- SD-Access fabric sites extend to WAN edges; consistent SGT from campus to branch
- Network Hierarchy (site/area/building/floor) synced between products
- Assurance data from both platforms in unified dashboard
- QoS policy pushed consistently end-to-end

## Version Compatibility Matrix

| Control Components | IOS XE | First fixed release for CVE-2026-76504 | Notes |
|---|---|---|---|
| 20.9.x | 17.9.x | 20.9.10.1 | |
| 20.12.x | 17.12.x | 20.12.8.2 | |
| 20.15.x | 17.15.x | 20.15.6.1 | Extended Maintenance |
| 20.18.x | 17.18.x | 20.18.4.1 | Last 20.x train |
| 26.1.x | 26.1.x | 26.1.2.1 | First of the 26.x numbering |
| 26.2.x | 26.2.x | 26.2.1 | Newest as of December 2026 |

Trains not listed (20.10, 20.11, 20.13, 20.14, 20.16, 20.17) are interim releases: plan a move to a listed train. Cisco's Standard Maintenance releases get 12 months of support from first shipment, Extended Maintenance releases 36 months.

**Version alignment rule**: pair Control Components and IOS XE releases as above and upgrade controllers before edges. Confirm mixed combinations in Cisco's compatibility matrix.

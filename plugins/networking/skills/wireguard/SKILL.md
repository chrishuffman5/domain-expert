---
name: wireguard
description: "Expert coverage of WireGuard VPN: Noise protocol framework, Cryptokey Routing, wg-quick configuration, AllowedIPs routing, PSK post-quantum protection, kernel vs userspace implementations, deployment patterns (hub-spoke, site-to-site, mesh), Tailscale/Headscale/Netmaker orchestration, and container networking. Use for \"WireGuard\", \"wg-quick\", \"AllowedIPs\", \"Cryptokey Routing\", \"wg genkey\", \"Tailscale\", \"Headscale\", \"Netmaker\", \"wireguard-go\", \"PersistentKeepalive\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `vpn` skill."
license: MIT
---

# WireGuard

This skill covers WireGuard VPN.

As of December 2026 the latest releases of the official components are: wireguard-tools (`wg`, `wg-quick`) 1.0.20260223, WireGuard for Windows 1.1.1, wireguard-go 0.0.20250522, Android app 1.0.20260315. The protocol itself has no version negotiation, and the Linux kernel module ships with the kernel (5.6+). Distribution packages can lag these tags; check with `wg --version`.

Areas of expertise include:

- Noise Protocol Framework (Noise_IKpsk2_25519_ChaChaPoly_BLAKE2s)
- Cryptokey Routing (public key -> AllowedIPs mapping)
- Fixed cryptography (Curve25519, ChaCha20-Poly1305, BLAKE2s, HKDF)
- wg-quick configuration and systemd integration
- AllowedIPs routing logic (outbound: routing table; inbound: source filter)
- PresharedKey as a post-quantum hedge (static or Rosenpass-rotated)
- Kernel module (Linux 5.6+) vs userspace implementations (wireguard-go, BoringTun)
- Deployment patterns: point-to-point, hub-spoke, site-to-site, mesh
- Management platforms: Tailscale, Headscale, Netmaker, Firezone, NetBird
- Container networking (Calico, Flannel WireGuard backends)
- MTU calculation and optimization

## How to Approach Tasks

1. **Classify**: Configuration, troubleshooting, architecture, or management platform selection
2. **Identify deployment pattern**: Point-to-point, hub-spoke, site-to-site, or mesh
3. **Load context** from `references/architecture.md` for protocol and crypto details
4. **Analyze** with WireGuard-specific understanding (stateless design, no negotiation)
5. **Recommend** with concrete config examples and operational guidance

## Core Concepts

### Cryptokey Routing
WireGuard's routing table maps public keys to allowed IP ranges. No cipher negotiation -- algorithms are fixed and hardcoded, eliminating downgrade attacks.

```
Interface: wg0 (private key: <interface_privkey>)
  Peer: <pubkey_A> -> AllowedIPs: 10.0.0.2/32
  Peer: <pubkey_B> -> AllowedIPs: 10.0.0.3/32, 192.168.10.0/24
```

### AllowedIPs Dual Purpose
1. **Outbound**: Routing table -- determines which peer to encrypt for
2. **Inbound**: Source IP filter -- only accept packets from peer if source IP matches AllowedIPs

```
AllowedIPs = 0.0.0.0/0        # Full tunnel (all traffic via VPN)
AllowedIPs = 10.0.0.0/8       # Split tunnel (only RFC 1918)
AllowedIPs = 10.0.0.2/32      # Minimal (peer's VPN IP only)
```

### Fixed Cryptography
No negotiation. All primitives are hardcoded:
- **Key exchange**: Curve25519 (X25519 ECDH)
- **Encryption**: ChaCha20-Poly1305 (AEAD)
- **Hashing**: BLAKE2s
- **KDF**: HKDF
- **Session key rotation**: new handshake after 120 seconds of use; keys are rejected after 180 seconds (forward secrecy)

## Configuration

### Key Generation
```bash
wg genkey > private.key
wg pubkey < private.key > public.key
wg genpsk > preshared.key              # PSK: post-quantum hedge, see PQC section
```

### Server Configuration (`/etc/wireguard/wg0.conf`)
```ini
[Interface]
Address = 10.0.0.1/24
ListenPort = 51820
PrivateKey = <server_private>
MTU = 1420                 # optional; wg-quick derives it if omitted

PostUp = iptables -A FORWARD -i %i -j ACCEPT; iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i %i -j ACCEPT; iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE

[Peer]
PublicKey = <client_public>
PresharedKey = <psk>
AllowedIPs = 10.0.0.2/32
```

### Client Configuration
```ini
[Interface]
Address = 10.0.0.2/32
PrivateKey = <client_private>
DNS = 10.0.0.1, 8.8.8.8
MTU = 1420

[Peer]
PublicKey = <server_public>
PresharedKey = <psk>
Endpoint = vpn.example.com:51820
AllowedIPs = 0.0.0.0/0, ::/0          # Full tunnel
PersistentKeepalive = 25               # Required behind NAT
```

### MTU Calculation
Data-packet overhead: outer IP + 8 UDP + 16 WireGuard header + 16 Poly1305 tag = 60 bytes over IPv4, 80 over IPv6.
```
Ethernet 1500: 1420 (safe for IPv4 or IPv6 endpoints), 1440 for IPv4-only
PPPoE 1492: 1412 (1432 for IPv4-only)
Minimum for IPv6 inside the tunnel: 1280
```
`wg-quick` sets MTU to the MTU toward the endpoint minus 80 unless `MTU =` is given.

## Operations

```bash
wg-quick up wg0                    # Bring up from /etc/wireguard/wg0.conf
wg-quick down wg0                  # Tear down
wg show                            # All interfaces: peers, endpoints, traffic
wg show wg0 transfer               # RX/TX bytes per peer
wg show wg0 latest-handshakes      # Last handshake per peer
wg set wg0 peer <pubkey> endpoint <ip>:<port>  # Update peer endpoint
wg set wg0 peer <pubkey> remove    # Remove peer
wg syncconf wg0 <(wg-quick strip wg0)  # Reload config without restart
systemctl enable wg-quick@wg0      # Enable at boot
```

## Deployment Patterns

### Hub-and-Spoke (Remote Access)
Hub has one [Peer] block per client. Hub requires `net.ipv4.ip_forward = 1`. Spoke-to-spoke traffic routes through hub.

### Site-to-Site
Both gateways have AllowedIPs including the remote LAN subnet. Both need Endpoint set. Add static routes or run OSPF/BGP over WireGuard interface.

### Mesh (via Orchestration)
Direct peer-to-peer using Tailscale, Headscale, Netmaker, or NetBird. These handle key distribution, NAT traversal, and peer discovery automatically.

## Management Platforms

| Platform | Key Feature | License |
|---|---|---|
| **Tailscale** | Managed mesh VPN; MagicDNS; ACL policies; DERP relay | Proprietary service (free tier) |
| **Headscale** | Self-hosted Tailscale-compatible coordination server | BSD-3-Clause |
| **Netmaker** | Kernel WireGuard mesh automation; admin UI and API | Apache-2.0, with a separately licensed `pro/` directory |
| **Firezone** | WireGuard-based remote access with SSO and policies | Apache-2.0; `elixir/` control plane under Elastic License 2.0 |
| **NetBird** | WireGuard overlay mesh; NAT traversal with relay fallback; SSO | BSD-3-Clause; management, signal, relay and combined are AGPLv3 |

## Common Pitfalls

1. **AllowedIPs collision**: one exact prefix belongs to only one peer; adding it to a second peer moves it. Nested prefixes are allowed and the longest prefix wins, which can silently steer traffic. Keep ranges distinct unless that is intended.
2. **Forgetting PersistentKeepalive**: Behind NAT, without keepalive, the NAT mapping expires and the peer becomes unreachable. Set to 25 seconds.
3. **Full tunnel DNS leak**: With AllowedIPs = 0.0.0.0/0, DNS must also route through VPN. Set DNS in [Interface] section.
4. **MTU issues**: Symptoms: connections stall after handshake, large transfers fail. Set MTU to 1420 or lower (PPPoE, double encapsulation).
5. **No built-in logging**: WireGuard is intentionally silent. Monitor at the OS level (iptables LOG, tcpdump).
6. **Key distribution at scale**: Without orchestration, manual key exchange becomes unmanageable beyond ~20 peers. Use Tailscale, Netmaker, or config management.
7. **UDP blocking**: Some networks block UDP. WireGuard has no TCP fallback. Use udp2raw or wstunnel for TCP tunneling, or Tailscale DERP relay.

## Limitations

| Limitation | Workaround |
|---|---|
| UDP only | udp2raw, wstunnel, Tailscale DERP |
| No user authentication | Firezone, wg-access-server, Tailscale (SSO layer) |
| No key distribution | Tailscale/Headscale, Netmaker, Ansible/Terraform |
| No dynamic IP support | PersistentKeepalive + `wg set` scripts; Tailscale |
| No access control | Firewall rules; per-user subnets; orchestration platforms |
| Blockable (UDP signature) | wstunnel (WebSocket), domain fronting |

## Official Vendor Sources
Cite and fetch only these domains for WireGuard; anything else needs owner vetting.
- Vendor: WireGuard project
- Domains: `www.wireguard.com`, `wireguard.com`, `git.zx2c4.com`, `github.com/WireGuard`
- Key pages: https://www.wireguard.com/protocol/, https://www.wireguard.com/papers/wireguard.pdf

## Post-Quantum Cryptography (PQC)

As of 2026-12, WireGuard has no ML-KEM or algorithm negotiation; its only post-quantum protection is the optional 256-bit PresharedKey mixed into the Noise_IKpsk2 handshake, either static (`wg genpsk`) or rotated by an external PQ key-exchange daemon such as the community project Rosenpass (not part of WireGuard).

```ini
[Peer]
PresharedKey = <wg genpsk output>   # unique per peer pair
```

- Always set a unique PSK on every peer; without it a recorded handshake is decryptable by a future quantum computer (harvest-now-decrypt-later).
- Never distribute PSKs over a classical-only channel (plain TLS/SSH) or reuse them across pairs; rotate static PSKs on a schedule.
- Never present a PSK as authentication or as FIPS/CNSA 2.0 compliance; use IPsec with RFC 9370 ML-KEM where standardized PQC is required.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for Rosenpass operation, orchestration-platform status, verification (`wg show wg0 preshared-keys`) and hardening.

## Reference Files

- `references/architecture.md` -- Noise protocol, cryptographic primitives, handshake flow, DoS protection, key timers, performance benchmarks, container deployment.
- `references/encryption.md` -- Key storage and tunnel/transport encryption, PQ status (PSK only), actions, sources.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status by version, configuration, verification, interim hardening. Read for any PQC, ML-KEM, PPK or CNSA 2.0 question.

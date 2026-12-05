# Google Cloud VPC Networking Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: what VPC encrypts automatically, Cloud VPN/HA VPN ciphers, load balancer TLS, Interconnect, PQ status of each path.

## Storage encryption

- VPC networking holds configuration, not customer data: firewall rules, routes, VPN tunnel PSKs, SSL certificates and policies, flow logs and firewall logs (written to Cloud Logging).
- Google documents default encryption at rest for data it stores ("Default encryption at rest" page); logs exported to Cloud Storage or BigQuery can use CMEK on the destination. [UNVERIFIED: default-encryption page located via search 2026-12-05, not fetched]
- How Cloud VPN stores the shared secret is not stated on the IKE ciphers page; treat PSKs as secrets (generate long random values, keep them in Secret Manager for automation).

## Transport encryption

- **VM-to-VM inside Google's network**: traffic between VMs on internal IPs (same VPC or peered VPCs) is encrypted, integrity-protected and authenticated automatically; with SmartNICs, ALTS uses PSP. Traffic to VMs on external IPs leaves Google's network and is **not** automatically encrypted: use TLS or VPN yourself.
- **Load balancers (GFE)**: Layer 7 LBs terminate TLS (client side uses TLS if the client supports it); LB-to-backend encryption is not on by default: configure HTTPS/HTTP2/SSL backends. Control TLS versions and ciphers with SSL policies.
- **Cloud VPN / HA VPN**: IKEv2 (and IKEv1 on the documented list) with MODP groups 2/5/14/15/16/18, ECP 19/20/21 and Curve25519 (31); PFS required in phase 2. IPv6 traffic requires IKEv2 on HA VPN. Google's side accepts the list; the peer's proposal decides, so pin AES-256-GCM / SHA-384 / group 20 or 31 on the peer.
- **Cloud Interconnect**: not encrypted by default; add MACsec where supported, or HA VPN over Interconnect.
- **Certificates on LBs**: Chrome plans to stop trusting CA ECDSA P-256 keys from 2027-03-15 (Google, https://blog.google/security/keeping-https-connections-safe-in-chrome/); check the CA key type of every LB certificate chain.

## Post-quantum status

- Application and proxy Network Load Balancers: hybrid `X25519MLKEM768` on TLS 1.3 by default since October 2026; an SSL policy with `post-quantum-key-exchange: DEFERRED` disables it until October 2027.
- `*.googleapis.com` (via Private Google Access / PSC) offers hybrid ML-KEM; ALTS handshakes inside Google combine ECC and ML-KEM.
- **Cloud VPN / HA VPN: classical only.** The IKE ciphers page (updated 2026-12-02) lists no ML-KEM, RFC 9370 or RFC 8784 PPK, and no roadmap entry was found. Use a PQC-capable NVA as an NCC router appliance for PQ IPsec.
- Details: `references/pqc-security.md`.

## Actions

1. Audit SSL policies: no `post-quantum-key-exchange: DEFERRED` unless a client is known to break; plan to remove deferrals before October 2027.
2. Enable backend encryption (HTTPS/HTTP2 backends) on load balancers whose backends sit outside trusted networks.
3. Pin HA VPN peers to IKEv2, AES-256-GCM, SHA-384, group 20/31 with long random PSKs; route long-lived sensitive data through PQ TLS or a PQ-capable NVA.
4. Add MACsec or HA VPN over Interconnect for traffic on Interconnect links.
5. Put TLS on any flow to or between VMs on external IPs.

## Verification gaps

- Default at-rest encryption specifics (algorithm, key hierarchy) were not fetched this pass.
- Default SSL policy TLS versions are not stated on the encryption-in-transit page (last updated April 2025).
- Whether the PSP VM-to-VM path uses PQ key establishment is not stated.

## Sources

- https://docs.cloud.google.com/network-connectivity/docs/vpn/concepts/supported-ike-ciphers (IKE groups, no PQ; fetched 2026-12-05)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (VM-to-VM, GFE, ALTS ML-KEM; fetched 2026-12-05)
- https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls (LB PQ default, DEFERRED; fetched 2026-12-05 by an earlier pass)
- https://docs.cloud.google.com/docs/security/encryption/default-encryption (located via search 2026-12-05, not fetched)
- https://docs.cloud.google.com/load-balancing/docs/ssl-certificates/encryption-to-the-backends (located via search 2026-12-05, not fetched)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Chrome P-256 CA distrust; fetched 2026-12-05 by an earlier pass)

# AWS VPC Networking Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running account (`describe-vpn-connections`, flow logs).

## Storage encryption

- A VPC holds configuration, not payload. The secrets it stores are **Site-to-Site VPN pre-shared keys**: storage mode **Standard** ("stored directly in the Site-to-Site VPN service") or **Secrets Manager** ("stored using AWS Secrets Manager"). Prefer Secrets Manager so PSKs get Secrets Manager access control, rotation and KMS-backed encryption.
- **Flow logs** inherit the encryption of their destination (S3 bucket default encryption, CloudWatch Logs log-group KMS key, Firehose). The VPC flow-log pages were not re-checked this pass.
- AWS VPC data-protection guidance points to "AWS encryption solutions, along with all default security controls within AWS services"; it does not describe at-rest encryption for VPC configuration itself.

## Transport encryption

- **AWS APIs (incl. via interface endpoints)**: AWS "require[s] TLS 1.2 and recommend[s] TLS 1.3"; FIPS 140-3 endpoints exist for CLI/API use. PrivateLink adds no encryption; it carries the service's own TLS.
- **Inside and between VPCs**: **VPC Encryption Controls** combine Nitro hardware encryption in transit with application-layer TLS. **Monitor** mode reports per-flow `encryption-status` in flow logs (0 plain, 1 Nitro, 2 application, 3 both); **Enforce** mode blocks creating or attaching unencrypted resources (new VPCs can start in enforce; existing VPCs must go monitor first). Excludable resources (IGW, NAT GW, egress-only IGW, VGW, peering to non-enforced VPCs, Lambda, VPC Lattice, EFS, Global Accelerator, API Gateway v2) put end-to-end encryption on you. GWLB and Network Firewall cannot be in an enforce-mode VPC. Peering and Transit Gateway coverage is same-Region only; TGW needs encryption support enabled explicitly. The Nitro cipher is not named on the page.
- **Site-to-Site VPN**: two IPsec tunnels per connection; AES128/AES256 (CBC or GCM-16), SHA1/SHA2 integrity, DH groups for PFS. Defaults are permissive: IKE versions `ikev1`,`ikev2`; Phase 1 DH 2,14-24; Phase 2 DH 2,5,14-24; SHA1 allowed. AWS evaluates from the lowest configured value regardless of customer-gateway order, so restrict the lists.
- **Direct Connect**: unencrypted unless you enable MACsec (dedicated connections) or run VPN over it; MACsec details not re-checked this pass.
- **Client VPN**: TLS (OpenVPN-based); not re-checked this pass.

## Post-quantum status

- **Site-to-Site VPN supports hybrid PQ key exchange since 2026-11-19** (opt-in, IKEv2 only, all commercial and GovCloud Regions, no charge): add RFC 9370 additional key-exchange rounds (1-7) for phase 1 and phase 2 with method 35 (ML-KEM-512), 36 (ML-KEM-768) or 37 (ML-KEM-1024). Round requirement defaults to `required`; the customer gateway must support RFC 9370 or the tunnel does not come up. Existing tunnels are unchanged.
- PrivateLink/endpoints: PQ depends on the service endpoint (KMS, ACM, Secrets Manager, S3 since 2025-11-19, S3 interface endpoints since 2026-11-17) and a PQ-capable SDK.
- Endpoint services you publish: NLB `-PQ-2025-09` listener policy (see the `aws-lb` skill).
- Details and verification: `pqc-security.md`.

## Actions

1. Restrict every VPN tunnel to IKEv2, AES256-GCM-16, SHA2-384, DH 20+, then add an ML-KEM-768 (36) or ML-KEM-1024 (37) additional key-exchange round where the customer gateway supports RFC 9370 (start `optional`, move to `required` once negotiated).
2. Move VPN PSKs to Secrets Manager storage mode, or to certificate authentication.
3. Turn on VPC Encryption Controls in monitor mode, add `${encryption-status}` to a new flow log, fix flows showing `0`, then move to enforce mode.
4. Enable TGW encryption support and keep peered VPCs in enforce mode without exclusions where same-Region encryption must be guaranteed.
5. Keep SDKs/CLI at the PQ TLS minimum versions so traffic through interface endpoints negotiates hybrid ML-KEM.

## Verification gaps

- API parameter spellings for the additional key-exchange rounds in `ModifyVpnTunnelOptions` were not shown on the pages read (console labels only).
- Nitro in-transit cipher, inter-Region backbone encryption, Client VPN TLS versions and Direct Connect MACsec cipher suites not re-checked this pass.

## Sources

- https://docs.aws.amazon.com/vpn/latest/s2svpn/data-protection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/vpn/latest/s2svpn/tunnel-configure.html (fetched 2026-12-05)
- https://aws.amazon.com/about-aws/whats-new/2026/11/site-to-site-vpn-post-quantum/ (fetched 2026-12-05)
- https://docs.aws.amazon.com/vpc/latest/userguide/vpc-encryption-controls.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/vpc/latest/userguide/data-protection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/vpn/latest/s2svpn/VPNTunnels.html (fetched 2026-12-05; proposal-evaluation order)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (SDK PQ TLS minimums; reused from earlier pass)
- https://www.rfc-editor.org/rfc/rfc9370 (IETF RFC 9370; not fetched)

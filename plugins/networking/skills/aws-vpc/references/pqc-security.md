# AWS VPC Networking Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

VPC networking carries public-key crypto in three places: the IPsec VPN endpoints AWS operates (Site-to-Site VPN), the TLS sessions that travel through VPC constructs (PrivateLink interface endpoints, gateway endpoints, peering, Transit Gateway), and the TLS listeners in front of workloads (ELB, CloudFront). AWS decides PQC per service. Building a VPC does not turn it on.

## Quantum exposure inventory

| Use of public-key crypto | VPC feature | Quantum risk | Urgency |
|---|---|---|---|
| IKEv1/IKEv2 (EC)DH key exchange | Site-to-Site VPN on VGW/TGW, Accelerated VPN | Harvest-now-decrypt-later (HNDL) of recorded tunnels over the internet | **Urgent** |
| IKE authentication (PSK or certificate from AWS Private CA) | Customer gateway auth | Certificate auth: forgery later; PSK auth: no public-key exposure | Lower |
| TLS to AWS service APIs | Interface endpoints (PrivateLink), gateway endpoints (S3/DynamoDB) | HNDL if the client and endpoint negotiate classical ECDHE | Medium: private path, but TLS is still end to end |
| TLS to your own services | Endpoint services (NLB-backed PrivateLink) | HNDL; PQC is decided by the NLB listener or the target | Urgent for long-lived data |
| Client VPN (OpenVPN-based TLS) | Client VPN endpoints | HNDL of remote-access sessions | Urgent |
| Inter-AZ, inter-region, peering, TGW traffic | AWS-managed physical-layer encryption | Symmetric; AWS has not published how those keys are agreed [UNVERIFIED] | Low (verify for compliance) |
| Direct Connect MACsec | 10G/100G dedicated connections | MKA with a pre-shared CAK/CKN is symmetric; no public-key exchange [UNVERIFIED in an AWS source this pass] | Low |
| Network Firewall TLS inspection | Network Firewall | Re-terminates TLS: inherits the firewall's group support [UNVERIFIED] | Medium |

Key exchange (VPN, TLS) is the urgent part: traffic recorded today can be decrypted once a quantum computer exists. Signatures (VPN certificates, endpoint certificates) can only be forged later. Long-lived private CA roots still matter.

## Vendor PQC status

- **Site-to-Site VPN**: the AWS tunnel documentation checked (VPNTunnels, fetched 2026-12-04) says nothing about post-quantum, ML-KEM, RFC 9370 additional key exchanges, or RFC 8784 post-quantum preshared keys (PPK). No PQC support or roadmap found in vendor documentation as of 2026-12-04. Tunnel options remain classical DH groups (MODP/ECP), AES and SHA-2.
- **Client VPN**: no PQC statement found. [UNVERIFIED: not checked this pass]
- **PrivateLink / VPC endpoints**: an interface endpoint is an ENI that forwards to the service's own endpoint, so the service's TLS stack decides PQC. AWS states that KMS, ACM and Secrets Manager endpoints accept hybrid ML-KEM key exchange, as do S3 regional endpoints (since 2025-11-19) and S3 PrivateLink interface endpoints (since 2026-11-17; see the `aws-s3` storage skill). The client must also offer it: AWS SDK/CLI minimum versions are listed in the SDK PQ TLS reference.
- **Endpoint services you publish**: they sit behind an NLB. NLB TLS listeners with `ELBSecurityPolicy-TLS13-*-PQ-2025-09` policies offer `X25519MLKEM768`, `SecP256r1MLKEM768` and `SecP384r1MLKEM1024`. With TCP passthrough the target decides. See the `aws-lb` skill.
- **CloudFront** viewer TLS supports `X25519MLKEM768`.
- **AWS KMS** offers ML-DSA signing keys (relevant to private CA and code-signing designs, not to VPC transport).
- **PQC certificates**: ACM and ELB certificates are RSA/ECDSA. Public WebPKI does not allow PQC TLS certificates yet (CA/B Forum).

## Configuration

### Site-to-Site VPN today (classical, hardened)

```bash
# Restrict both tunnels to IKEv2, AES-256-GCM, SHA-384, high DH groups
aws ec2 modify-vpn-tunnel-options --vpn-connection-id vpn-0123 \
  --vpn-tunnel-outside-ip-address 203.0.113.10 \
  --tunnel-options '{
    "IKEVersions":[{"Value":"ikev2"}],
    "Phase1EncryptionAlgorithms":[{"Value":"AES256-GCM-16"}],
    "Phase2EncryptionAlgorithms":[{"Value":"AES256-GCM-16"}],
    "Phase1IntegrityAlgorithms":[{"Value":"SHA2-384"}],
    "Phase2IntegrityAlgorithms":[{"Value":"SHA2-384"}],
    "Phase1DHGroupNumbers":[{"Value":20}],
    "Phase2DHGroupNumbers":[{"Value":20}]}'
```

Option value spellings follow the EC2 `VpnTunnelOptionsSpecification` API [UNVERIFIED in this pass: confirm with `aws ec2 modify-vpn-tunnel-options help`]. AWS endpoints evaluate proposals starting from the lowest configured value, whatever order the customer gateway sends. Restrict the list rather than relying on preference order.

### Getting PQ protection on hybrid links now

- **Terminate the tunnel on your own PQC-capable gateway in the VPC** (EC2 strongSwan 6, a FortiGate/PAN-OS/Cisco virtual appliance, or a TGW Connect/GRE overlay) and run RFC 9370 hybrid ML-KEM or RFC 8784 PPK to on-prem. See the `ipsec` and `vpn` skills.
- **Layer PQ TLS inside the tunnel** for sensitive application flows (OpenSSL 3.5+, Go 1.24+, rustls with aws-lc-rs).
- **Use Direct Connect with MACsec** for bulk private connectivity where the symmetric-only key hierarchy is acceptable.

### PrivateLink and endpoint traffic

- Upgrade SDKs/CLI to the PQ TLS minimum versions so calls through interface endpoints negotiate hybrid ML-KEM where the service supports it.
- For endpoint services you publish, use NLB TLS listeners with a `-PQ-2025-09` policy set explicitly in IaC (CLI/CloudFormation/Terraform default to a classical policy).

## Verification

```bash
# Which tunnel options are actually allowed
aws ec2 describe-vpn-connections --vpn-connection-ids vpn-0123 \
  --query 'VpnConnections[].Options.TunnelOptions[].[OutsideIpAddress,IkeVersions,Phase1DHGroupNumbers]'

# PQ TLS through an interface endpoint (from an instance in the VPC, OpenSSL 3.5+)
openssl s_client -groups X25519MLKEM768 -tls1_3 \
  -connect kms.us-east-1.amazonaws.com:443 </dev/null 2>/dev/null | grep -i 'group'
```

- On the customer gateway, check the negotiated IKE SA (for example `swanctl --list-sas`, `show crypto ikev2 sa detail`). Expect a classical DH group only.
- VPN tunnel logs (CloudWatch Logs, if enabled) record IKE negotiation events. They are useful to confirm the algorithms in use [UNVERIFIED field names].
- Use NLB access logs (`tls_named_group`) for PQ endpoint services.

## Interim hardening

- IKEv2 only. Phase 1/2 AES-256-GCM, SHA-384, DH group 20 or higher. Remove groups 2/5/14 and SHA-1 from both tunnels.
- Rotate PSKs regularly or move to certificate auth from AWS Private CA with short-lived certificates.
- Keep sensitive bulk transfer on Direct Connect + MACsec or inside PQ TLS rather than relying on the classical VPN alone.
- Prefer interface endpoints over internet egress for AWS API calls, and keep SDKs current so they pick up hybrid ML-KEM.
- Inventory every VPN connection, customer gateway and endpoint service by data lifetime. Long-lived secrets move first.

## Gaps and roadmap

- Site-to-Site VPN: no ML-KEM, RFC 9370 or PPK option documented; no roadmap found.
- Client VPN: PQ status not documented. [UNVERIFIED]
- AWS backbone and inter-region encryption key establishment: not publicly documented. [UNVERIFIED]
- Network Firewall TLS inspection PQ groups: not documented. [UNVERIFIED]

## Sources

- https://docs.aws.amazon.com/vpn/latest/s2svpn/VPNTunnels.html (fetched 2026-12-04; no PQC mention)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (SDK/CLI PQ TLS minimum versions; verified by an earlier agent, reused)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/network/describe-ssl-policies.html (NLB PQ policies; verified by the `aws-lb` skill, reused)
- https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/secure-connections-supported-viewer-protocols-ciphers.html (verified by the `aws-lb` skill, reused)
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/ (KMS/ACM/Secrets Manager hybrid ML-KEM; verified by an earlier agent, reused)
- https://www.rfc-editor.org/rfc/rfc9370 (IETF RFC 9370, multiple key exchanges in IKEv2; not fetched)
- https://www.rfc-editor.org/rfc/rfc8784 (IETF RFC 8784, post-quantum preshared keys for IKEv2; not fetched)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0 FAQ; not fetched this pass)

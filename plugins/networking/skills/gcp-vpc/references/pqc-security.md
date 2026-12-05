# GCP VPC Networking Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

GCP networking carries public-key crypto in Cloud VPN (Classic and HA VPN, IKEv1/IKEv2), in the TLS sessions reaching Google APIs (Private Google Access, Private Service Connect for Google APIs), in published PSC services behind load balancers, and in Cloud Load Balancing / Cloud Armor front ends. Google has published a PQC roadmap. Its API front ends and load balancers have hybrid ML-KEM today. Cloud VPN does not.

## Quantum exposure inventory

| Use of public-key crypto | VPC feature | Quantum risk | Urgency |
|---|---|---|---|
| IKE (EC)DH key exchange | HA VPN / Classic VPN tunnels (incl. HA VPN to AWS/Azure) | Harvest-now-decrypt-later (HNDL) of recorded tunnels | **Urgent** |
| IKE authentication | Pre-shared key (Cloud VPN supports PSK auth) | No public-key exposure; PSK strength matters | Low |
| TLS to Google APIs | Private Google Access, PSC endpoints for Google APIs | Hybrid ML-KEM offered by `*.googleapis.com`; HNDL only if the client is classical | Medium |
| TLS to published services | PSC service attachments behind internal/external LBs | Decided by the producer's LB or backend | Urgent for long-lived data |
| External/internal Application and proxy LBs | Cloud Load Balancing (Cloud Armor in front) | Hybrid ML-KEM on by default since October 2026, unless the SSL policy sets `post-quantum-key-exchange: DEFERRED` (allowed until October 2027) | Urgent for internet traffic |
| Cloud Interconnect | Dedicated/Partner Interconnect, optional MACsec, HA VPN over Interconnect | No encryption unless MACsec or HA VPN over Interconnect is added | Medium |
| Inter-region / backbone traffic | Google-managed encryption in transit | VM-to-VM traffic on internal IPs (same or peered VPC) is encrypted automatically; ALTS handshakes combine elliptic-curve and ML-KEM key exchange (Google encryption-in-transit page, last updated April 2025). External-IP traffic is not covered | Low (verify for compliance) |

## Vendor PQC status

- **Cloud VPN / HA VPN**: the supported IKE ciphers page (last updated 2026-12-02, re-fetched 2026-12-05) lists MODP groups 2/5/14/15/16/18 (plus 22-24), ECP groups 19/20/21, Curve25519 (group 31), AES-GCM-16 and AES-CBC. It does not mention post-quantum, ML-KEM, RFC 9370 additional key exchanges, or RFC 8784 PPK. No PQC support or roadmap for Cloud VPN found in vendor documentation as of 2026-12-05.
- **Google APIs** (`*.googleapis.com`, which PSC for Google APIs and Private Google Access reach): Google states these endpoints offer hybrid ML-KEM key exchange.
- **Cloud Load Balancing**: Application and proxy Network Load Balancers offer `X25519MLKEM768` (TLS 1.3) by default since October 2026. The SSL policy field `post-quantum-key-exchange: DEFERRED` turns it off only until October 2027.
- **Cloud KMS**: ML-KEM, ML-DSA and SLH-DSA keys are GA (for envelope encryption and signing designs, not VPC transport).
- **Roadmap**: Google's "PQC in plaintext" roadmap lists further services (e.g. GKE service mesh in 2026/2027). Cloud VPN is not named in the excerpts reused here. [UNVERIFIED: full roadmap not re-read this pass]

## Configuration

### HA VPN today (classical, hardened)

Cloud VPN has no per-tunnel cipher setting: the Google side accepts the documented list and the peer's proposal decides. Pin the strongest set on the peer gateway:

```
# Peer (on-prem) IKEv2 proposal, e.g. strongSwan swanctl.conf
proposals = aes256gcm16-prfsha384-ecp384      # or curve25519 (group 31)
esp_proposals = aes256gcm16-ecp384             # PFS on
```

```bash
gcloud compute vpn-tunnels create tunnel-0 --ike-version=2 \
  --shared-secret="$(openssl rand -base64 48)" ...   # long random PSK
```

### Getting PQ protection on hybrid links now

- **Terminate IPsec on a PQC-capable NVA** in the VPC (strongSwan 6, FortiGate 7.6.1+, PAN-OS 11.1+/11.2+, Cisco virtual routers) using RFC 9370 hybrid ML-KEM or RFC 8784 PPK, and peer it with Cloud Router as an NCC router appliance spoke. See the `ipsec` and `vpn` skills.
- **Interconnect**: enable MACsec where supported, or run HA VPN over Interconnect for IPsec on private paths (still classical IKE).
- **Public apps**: verify external Application Load Balancers' SSL policies do not set `post-quantum-key-exchange: DEFERRED` (PQ is on by default). Keep Cloud Armor policies in front as usual.
- **Clients of Google APIs** (via PSC/PGA): use clients that offer hybrid ML-KEM (Go 1.24+ with `go` >= 1.24 in go.mod, OpenSSL 3.5+, current gcloud), or the PQ offer from `googleapis.com` is unused.

## Verification

```bash
# Tunnel state and the peer's negotiated parameters
gcloud compute vpn-tunnels describe tunnel-0 --region=us-central1 \
  --format='value(status,detailedStatus,ikeVersion)'

# PQ TLS to Google APIs through a PSC endpoint (OpenSSL 3.5+, from a VM in the VPC)
openssl s_client -groups X25519MLKEM768 -tls1_3 \
  -connect storage.googleapis.com:443 </dev/null 2>/dev/null | grep -i group
```

- On the peer gateway, read the IKE SA (`swanctl --list-sas`, `show crypto ikev2 sa detail`). Expect a classical group only.
- Cloud VPN logs (Cloud Logging, `resource.type="vpn_gateway"`) show IKE negotiation messages. [UNVERIFIED field detail]

## Interim hardening

- IKEv2 only. Peer proposals AES-256-GCM with PRF SHA-384 and group 20 or 31. Remove MODP groups 2/5/22-24 and 3DES from the peer.
- Use long, random PSKs and rotate them. Never reuse one PSK across tunnels.
- Keep long-lived sensitive data inside PQ TLS end to end, so the classical tunnel is not the only protection.
- Prefer Interconnect + MACsec for bulk data. Inventory tunnels, PSC services and LB front ends by data lifetime.

## Gaps and roadmap

- Cloud VPN / HA VPN: no ML-KEM, RFC 9370 or PPK; no roadmap entry found.
- Internal passthrough Network Load Balancers: no TLS termination, so PQC is the backend's job.
- Backbone: Google states ALTS handshakes use hybrid ML-KEM; whether the PSP/SmartNIC VM-to-VM path uses PQ key establishment is not stated.

## Sources

- https://docs.cloud.google.com/network-connectivity/docs/vpn/concepts/supported-ike-ciphers (re-fetched 2026-12-05; last updated 2026-12-02; no PQC mention)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (VM-to-VM encryption, ALTS with ML-KEM; fetched 2026-12-05)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (googleapis.com hybrid ML-KEM, Cloud KMS, roadmap; verified by earlier agents, reused)
- https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls (fetched 2026-12-05; LB PQ default-on since October 2026, `DEFERRED` until October 2027)
- https://www.rfc-editor.org/rfc/rfc9370 (IETF RFC 9370; not fetched)
- https://www.rfc-editor.org/rfc/rfc8784 (IETF RFC 8784; not fetched)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0 FAQ; not fetched this pass)

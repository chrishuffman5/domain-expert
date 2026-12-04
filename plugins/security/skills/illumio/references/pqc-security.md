# Illumio and Post-Quantum Cryptography

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-fetch budget was exhausted during this pass. Illumio sources were located through search but not fetched: the SecureConnect setup pages in the Core 24.2 / 25.4 / 26.1 PCE Administration Guide, and the Illumio blog post "PCE certificate checks". No Illumio PQC statement was found.

## 1. Quantum exposure inventory

| Illumio surface | Public-key crypto | Risk type | Urgency |
|---|---|---|---|
| VEN ↔ PCE (pairing, policy push, flow upload; HTTPS 8443 plus the event channel, 8444 by default [UNVERIFIED]) | TLS + PCE server certificate | Harvest-now-decrypt-later (HNDL) on policy, labels, and the full flow map of the estate | **High**. The flow map is a reconnaissance prize |
| PCE web UI / REST API (8443) | TLS + PCE certificate, API keys | HNDL on admin sessions and API keys | Medium/high |
| PCE cluster (core ↔ data nodes, supercluster region ↔ leader) | TLS between nodes [UNVERIFIED details] | HNDL on the policy database | Medium/high |
| **SecureConnect** (host-to-host IPsec between VEN-managed workloads) | IKE key exchange (PSK or certificates) + ESP | HNDL on the protected application traffic, unless IKE uses a PQ key exchange | **High**. This is your data-in-transit control |
| CloudSecure (cloud API connectors) | Cloud provider TLS endpoints | Inherited from AWS/Azure/GCP endpoints | Low/medium |
| SIEM/syslog export | TLS of the exporter | HNDL on flow and audit data | Medium |
| VEN package signing / PCE software updates | Vendor code signing (RSA/ECDSA) | Forgery later | Medium |

## 2. Vendor PQC status (as found 2026-12-04)

- **Hybrid ML-KEM on VEN ↔ PCE or the PCE UI/API:** no Illumio documentation found. [UNVERIFIED]
- **ML-DSA PCE certificates:** none found. The PCE requires a CA-issued TLS certificate that VENs validate (the "PCE certificate checks" blog). Whether the PCE and VENs accept an ML-DSA chain is [UNVERIFIED].
- **SecureConnect:** documented in the PCE Administration Guide (Core 24.2–26.1). It programs the host OS IPsec (Windows native IPsec, and a Linux IPsec stack [UNVERIFIED which]) with PSK or certificate-based IKE. No PQ key-exchange option (IKEv2 additional key exchange with ML-KEM per RFC 9370) was found. [UNVERIFIED]
- **FIPS / roadmap:** no Illumio PQC roadmap or FIPS statement covering ML-KEM/ML-DSA found. [UNVERIFIED]

## 3. Configuration and where PQC is decided

- **PCE TLS** is decided by the PCE software's bundled TLS stack. No customer-facing key-exchange group setting is documented. [UNVERIFIED] You can control the certificate chain, TLS versions, and network placement.
- **VEN TLS client** is decided by the VEN build per OS. Mixed fleets will negotiate the weakest common group.
- **SecureConnect IPsec** is decided by the workload OS IPsec stack. Windows IKEv2 PQ support and Linux strongSwan/libreswan ML-KEM support exist independently of Illumio, but Illumio does not expose them as SecureConnect settings. [UNVERIFIED]
- **Alternative for PQ data-in-transit today:** use Illumio for segmentation policy, and get PQ confidentiality from the application layer: TLS 1.3 with X25519MLKEM768 in OpenSSL 3.5+ / Go 1.24+ / rustls stacks, or a PQ-capable service mesh or IPsec gateway. Treat SecureConnect as classical until Illumio documents otherwise.

## 4. Verification

```bash
# PCE UI/API and VEN channel (OpenSSL 3.5+ client)
openssl s_client -connect pce.corp.local:8443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -Ei 'Negotiated|group|Protocol'
openssl s_client -connect pce.corp.local:8444 -tls1_3 -groups X25519MLKEM768 </dev/null
# Failure with only the hybrid group offered = no hybrid support on that port.

# SecureConnect: inspect the negotiated IKE proposal on the workload
ip xfrm state            # Linux kernel SAs (ESP algorithms)
Get-NetIPsecMainModeSA   # Windows: main-mode key exchange per SA
```

Look for an ML-KEM additional key exchange in the IKE SA. Its absence means the tunnel is classical.

## 5. Interim hardening

- Put PCE 8443/8444 on a management network or behind a PQ-capable load balancer/proxy for remote VENs. Restrict which source networks can reach the PCE.
- Enforce TLS 1.3 where the PCE supports it, and use AES-256-GCM.
- Use **certificate-based** SecureConnect (not PSK), with ESP AES-256-GCM. Rekey frequently to limit the data under any one key exchange.
- Shorten the PCE certificate lifetime and automate renewal (see the `pki` skill). Avoid long-lived private roots solely for the PCE.
- Rotate API keys regularly and keep them off recordable channels (TLS 1.3 only).
- Treat exported flow data as sensitive (it maps the entire estate). Encrypt it at rest with AES-256.

## 6. Gaps and roadmap

- PQ key exchange for VEN ↔ PCE, PCE cluster links, and SecureConnect: not documented. [UNVERIFIED]
- ML-DSA certificate acceptance by VEN and PCE: not documented. [UNVERIFIED]

## Sources

- https://product-docs-repo.illumio.com/Tech-Docs/Core/26.1/Admin/out/en/pce-administration/connectivity-settings/secureconnect-setup.html (located via search 2026-12-04, not fetched)
- https://product-docs-repo.illumio.com/Tech-Docs/Core/25.4/Admin/out/en/pce-administration/connectivity-settings/secureconnect-setup.html (located via search 2026-12-04, not fetched)
- https://www.illumio.com/blog/pce-certificate-checks (located via search 2026-12-04, not fetched)
- https://www.rfc-editor.org/rfc/rfc9370 — IKEv2 multiple key exchanges (IETF; not fetched)
- https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/05/ (located via search 2026-12-04, not fetched)
- Standards primer: see the `pki` and `overview` skills.

# Cisco ACI Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets ran out during this pass. The only Cisco source fetched was the Quantum-Safe Communications Roadmap PDF; no APIC release notes mentioning PQC were fetched.

## Quantum exposure inventory

| ACI function | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| APIC GUI and REST API (HTTPS), Cobra SDK, Terraform/Ansible ACI providers | TLS key exchange; APIC certificate | Harvest-now-decrypt-later (HNDL) on policy, credentials, tokens | **Urgent** |
| SSH to APIC and switches (including `rescue-user`) | SSH key exchange; host keys | HNDL | **Urgent** |
| Certificate-based API auth (X.509 user certificates signing requests) | RSA signatures | Forgery later | Medium |
| APIC-to-leaf/spine infra (OpFlex, internal TLS/SSL, device SUDI/certificates) | TLS and Cisco device certificates | HNDL if infra traffic is captured; forgery later | Medium (in-band infra VLAN is internal) |
| Multi-Site (NDO/Nexus Dashboard) and inter-site links | HTTPS to sites; inter-site data plane via ISN (CloudSec or MACsec where used) | HNDL on controller traffic; data plane symmetric | Medium/high |
| Catalyst 8000V cloud routers (IPsec to cloud sites) | IKEv2 | HNDL | **Urgent** (see the `cisco-ios-xe` and `ipsec` skills) |
| Firmware images, switch Secure Boot / Trust Anchor | Vendor signatures | Forgery later | Vendor-owned |

## Vendor PQC status (as of 2026-12-04)

| Capability | Status | Source |
|---|---|---|
| ACI SSH (rescue user access) PQC | Roadmap "By 2026 Dec" | Cisco Quantum-Safe Communications Roadmap (updated 2026-11-04) |
| ACI TLS for HTTPS/API PQC | Roadmap "By 2026 Dec" | Same roadmap |
| Nexus Dashboard SSH PQC | Roadmap "By 2026 Dec" | Same roadmap |
| NX-OS (standalone) SSH and MACsec PQC | Roadmap "By 2026 Dec"; ACI-mode switch support not stated | Same roadmap |
| APIC release number, TLS group names, SSH KEX names | Not stated | [UNVERIFIED] |
| PQ certificates (ML-DSA) for APIC / user certificate auth | Not stated | [UNVERIFIED] |

## Configuration

- After upgrading to the APIC release that implements the roadmap, test what the APIC HTTPS and SSH endpoints negotiate (see Verification). Do not restrict the Fabric > Fabric Policies > Pod > Management Access policy to classical-only ciphers or groups if PQ options appear; keep TLS 1.3 enabled. [UNVERIFIED: exact PQ options in the Management Access policy]
- Point automation (Cobra, `cisco.aci` Ansible, Terraform `aci` provider, NDO) at APIC from hosts with OpenSSL 3.5+ or Go 1.24+, so they negotiate hybrid as soon as APIC offers it.
- Until APIC offers hybrid TLS, keep APIC out-of-band management reachable only from a management network behind a PQ-capable jump host or VPN.
- Inter-site: encrypt the ISN path (CloudSec/MACsec with 256-bit keys) and use PQ-capable IPsec on cloud routers (IOS XE 26.1+ `pqc mlkem768`).

## Verification

From a management client:

```
openssl s_client -connect <apic>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
ssh -vv admin@<apic> 2>&1 | grep 'kex: algorithm'
nmap -p22 --script ssh2-enum-algos <apic>
nmap -p443 --script ssl-enum-ciphers <apic>
```

The `openssl` check needs an OpenSSL 3.5+ client. On APIC, review the Management Access policy (`moquery -c commHttps` and `moquery -c commSsh`) for configured protocols and ciphers.

## Interim hardening

- TLS 1.2 minimum, TLS 1.3 enabled, AEAD-only ciphers in the Management Access policy; HTTP disabled.
- Replace the default self-signed APIC certificate with an enterprise-CA certificate (RSA 3072+ or ECDSA P-384) and a short lifetime.
- Prefer token-based API sessions with short timeouts; rotate X.509 user certificates used for signature-based auth.
- Restrict OOB management and `rescue-user` SSH to jump hosts.
- Inventory APIC, switch and Nexus Dashboard versions so the PQ releases can be scheduled.

## Gaps and roadmap

- Roadmap covers SSH and TLS for APIC by Dec 2026; the shipping release and configuration were not confirmed. [UNVERIFIED]
- No statement on PQ protection of APIC-to-switch infra channels or on ML-DSA certificates. [UNVERIFIED]

## Sources

- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04; last updated 2026-11-04)
- https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9 (fetched 2026-12-04 by the `ipsec` skill pass)
- https://csrc.nist.gov/pubs/fips/203/final (NIST)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0)

# ClearPass Policy Manager and Post-Quantum Cryptography

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-fetch budget was exhausted during this pass. HPE Aruba sources were located through search but not fetched: the Airheads threads on TLS 1.3 / EAP-TLS 1.3 in CPPM and the CPPM 6.12/6.14 release announcements. No HPE Aruba PQC statement for ClearPass was found.

## 1. Quantum exposure inventory

| ClearPass surface | Public-key crypto | Risk type | Urgency |
|---|---|---|---|
| EAP-TLS / PEAP / TEAP / EAP-FAST tunnels (CPPM ↔ supplicant via RADIUS) | TLS key exchange + RADIUS/EAP server certificate | Harvest-now-decrypt-later (HNDL). Recorded PEAP/EAP-FAST tunnels expose MSCHAPv2 hashes later | **High** for PEAP, medium for EAP-TLS |
| RADIUS/UDP (NAD ↔ CPPM) | MD5 shared secret | Not quantum-specific. Classically weak (Blast-RADIUS) | High. Fix classically |
| RadSec (Aruba controllers/gateways ↔ CPPM) | TLS + RadSec certificates | HNDL on RADIUS attributes | Medium/high |
| TACACS+ | MD5 obfuscation | Not quantum-specific. Shared-secret only | High. Isolate |
| Admin UI, Guest/Onboard portals, REST API (443) | TLS + HTTPS server certificate | HNDL on admin sessions, guest credentials, API tokens | Medium |
| Cluster (publisher ↔ subscriber replication) | TLS/IPsec between nodes [UNVERIFIED which] | HNDL on policy and endpoint database | Medium/high |
| OnGuard agent ↔ CPPM | TLS | HNDL on posture data | Low/medium |
| Onboard CA (device certificate issuance) | RSA/ECDSA signing | Forgery later. Long-lived Onboard roots matter | Medium |
| Integrations (AD/LDAPS, Intune/Jamf APIs, syslog/CEF export, Insight) | TLS | HNDL. Inherited from peer endpoints | Medium |

## 2. Vendor PQC status (as found 2026-12-04)

- **Hybrid ML-KEM in any CPPM TLS service:** no HPE Aruba documentation found. [UNVERIFIED]
- **ML-DSA certificates (HTTPS, RADIUS/EAP, RadSec, Onboard CA):** no documentation found. [UNVERIFIED]
- **TLS 1.3:** community threads discuss TLS 1.3 / EAP-TLS 1.3 support in CPPM 6.12+. Exact per-service support by release is [UNVERIFIED]. Check the release notes for your 6.x build.
- **FIPS:** CPPM offers a FIPS mode. PQC algorithms in its validated module: [UNVERIFIED].
- **Roadmap:** none found for ClearPass. [UNVERIFIED] Re-check HPE Aruba Networking security advisories and release notes.

## 3. Configuration and where PQC is decided

- **EAP:** the group is negotiated between CPPM's TLS stack and the supplicant. Windows native supplicant uses SChannel, where hybrid groups (`X25519_MLKEM768`) arrived in 2026 updates **off by default**. Until both sides offer a common hybrid group, every EAP tunnel is classical ECDHE.
- **HTTPS/RADIUS TLS settings:** CPPM exposes TLS version and cipher settings under Administration > Server Manager > Server Configuration > Service Parameters (per-service, e.g. RADIUS and HTTPS). No key-exchange group setting is documented. [UNVERIFIED]
- **RadSec** between Aruba gateways/controllers and CPPM moves RADIUS off MD5. PQ protection then depends on both ends' TLS stacks. As an alternative on WAN links, carry RADIUS inside IPsec with ML-KEM (IKEv2 RFC 9370) on a PQ-capable firewall.
- **Admin/API:** restrict to a management network, or front with a PQ-capable reverse proxy/ZTNA connector. Never proxy RADIUS/EAP this way.

## 4. EAP sizing impact

ML-DSA certificate chains are several KB (ML-DSA-65: 1952-byte key, 3309-byte signature). EAP-TLS fragments ride RADIUS Access-Challenge round trips, so PQ chains multiply round trips. Raise the EAP-TLS fragment size where supported, and review NAD RADIUS timeouts and retries before you pilot ML-DSA server certificates.

## 5. Verification

```bash
# HTTPS admin/guest/API (OpenSSL 3.5+ client)
openssl s_client -connect cppm.corp.local:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -Ei 'Negotiated|group|Protocol'
# RadSec (TCP 2083) with the client certificate the NAD would use
openssl s_client -connect cppm.corp.local:2083 -tls1_3 -groups X25519MLKEM768 \
  -cert nad.pem -key nad.key </dev/null
# A handshake failure when only the hybrid group is offered = no hybrid support on that port.
```

- EAP: run a packet capture on the CPPM node (Troubleshooting tools / tcpdump) and inspect the EAP-TLS ServerHello `key_share` group in Wireshark (0x11EC = X25519MLKEM768).

## 6. Interim hardening

- Migrate PEAP-MSCHAPv2 and EAP-FAST users to **EAP-TLS** (Onboard or enterprise PKI). This removes reusable secrets from recordable tunnels.
- Enable TLS 1.3 where supported. Disable TLS 1.0/1.1 and CBC/non-AEAD suites. Prefer AES-256-GCM.
- Enforce Message-Authenticator for all RADIUS clients. Use RadSec or IPsec across untrusted links. Keep TACACS+ on management networks.
- Shorten Onboard CA and server certificate lifetimes and automate renewal. Plan a parallel PQ CA hierarchy (see the `pki` skill) instead of extending the Onboard RSA root.
- Inventory every integration (AD, MDM, firewall/SIEM syslog) and record whose TLS stack each depends on.

## 7. Gaps and roadmap

- No ClearPass hybrid KEX, ML-DSA, or PQ roadmap found. [UNVERIFIED]
- The cluster inter-node transport crypto is not documented in the sources reached. [UNVERIFIED]

## Sources

- https://airheads.hpe.com/discussion/eap-tls-13-support-cppm (located via search 2026-12-04, not fetched)
- https://airheads.hpe.com/discussion/clearpass-612-and-tls-13 (located via search 2026-12-04, not fetched)
- https://airheads.hpe.com/discussion/clearpass-policy-manager-614-release-announcements (located via search 2026-12-04, not fetched)
- https://arubanetworking.hpe.com/techdocs/ArubaDocPortal/content/cons-cp-home.htm — ClearPass documentation portal (located via search 2026-12-04, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups — SChannel hybrid groups, off by default (fetched 2026-12-04 by a sibling agent)
- https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/05/ (located via search 2026-12-04, not fetched)
- Standards primer: see the `pki` and `overview` skills.

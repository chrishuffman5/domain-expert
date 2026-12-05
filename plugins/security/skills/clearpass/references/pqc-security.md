# ClearPass Policy Manager and Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note (2026-12-05): the CPPM 6.12.0 new-features release notes and the 6.11 hardening guide were fetched. Neither mentions ML-KEM, ML-DSA or post-quantum.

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

- **Hybrid ML-KEM in any CPPM TLS service:** No PQC statement found in the 6.12.0 release notes or 6.11 hardening guide as of 2026-12-05.
- **ML-DSA certificates (HTTPS, RADIUS/EAP, RadSec, Onboard CA):** No PQC statement found in the same documents as of 2026-12-05; only RSA, ECC and RSA-PSS are named.
- **TLS 1.3:** CPPM 6.12.0 added TLS 1.3 for EAP-TLS and PEAP (RFC 9190) as a BETA feature, not enabled by default for EAP, controlled by "Disable TLSv1.3 support" in Cluster-Wide Parameters > General (options Network, Admin, All, None); EAP-TLS 1.3 needs the "RSA-PSS signature suite in EAP-TLS" RADIUS parameter (verified 2026-12-05). Later 6.x builds may change the default; check your release notes.
- **FIPS:** CPPM offers a FIPS mode (112-bit minimum strength; enabling it resets the database), per the 6.11 hardening guide. PQC algorithms in its validated module: [UNVERIFIED].
- **Roadmap:** No PQC roadmap found in ClearPass release notes as of 2026-12-05. Re-check HPE Aruba Networking security advisories and release notes.

## 3. Configuration and where PQC is decided

- **EAP:** the group is negotiated between CPPM's TLS stack and the supplicant. Windows native supplicant uses SChannel, where hybrid groups (`X25519_MLKEM768`) arrived in 2026 updates **off by default**. Until both sides offer a common hybrid group, every EAP tunnel is classical ECDHE.
- **HTTPS/RADIUS TLS settings:** TLS 1.0/1.1 are disabled per type (Admin/Network/All) with the CLI `crypto disable-tls` on the publisher, and TLS 1.3 per type via "Disable TLSv1.3 support" under Administration > Server Manager > Server Configuration > Cluster-Wide Parameters > General (6.12.0). No key-exchange group setting is documented in the 6.12.0 notes (checked 2026-12-05).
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

- No ClearPass hybrid KEX, ML-DSA, or PQ roadmap found in the 6.12.0 release notes or 6.11 hardening guide as of 2026-12-05.
- The cluster inter-node transport crypto is not documented in the sources reached. [UNVERIFIED]

## Sources

- https://arubanetworking.hpe.com/techdocs/ClearPass/CP_ReleaseNotes_6.x.x/Content/ReleaseNotes/NewFeatures/NewFeatures-6.12.0.htm (fetched 2026-12-05)
- https://arubanetworking.hpe.com/techdocs/ClearPass/6.11/PolicyManager/Content/Hardening/Locking%20Down%20Services.htm (fetched 2026-12-05)
- https://arubanetworking.hpe.com/techdocs/ArubaDocPortal/content/cons-cp-home.htm — ClearPass documentation portal (located via search 2026-12-04, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later — SChannel hybrid groups, off by default (fetched 2026-12-04 by a sibling agent; replaces the old tls-supported-groups URL, 404 on 2026-12-05)
- https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/05/ (located via search 2026-12-04, not fetched)
- Standards primer: see the `pki` and `overview` skills.

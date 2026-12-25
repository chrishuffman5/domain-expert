# Juniper Mist Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets ran out during this pass, so no Juniper/HPE Mist page was reached. As of 2026-12-04, no PQC support or roadmap for the Mist cloud, Mist APs or Mist Edge was found in vendor documentation (unconfirmed absence, so re-check the Mist product updates and Juniper security advisories).

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| AP/switch/WAN edge ↔ Mist cloud (HTTPS 443, telemetry and config) | TLS | Harvest-now-decrypt-later (HNDL) on config, which includes PSKs, RADIUS secrets and certificates pushed to devices | High |
| 802.1X / EAP-TLS, PEAP (client ↔ RADIUS or Mist Access Assurance) | TLS key exchange inside EAP; certificates | HNDL: a recorded EAP exchange plus 4-way handshake yields MSK → PMK → PTK after a CRQC break, which **decrypts recorded Wi-Fi traffic**. PEAP also exposes MSCHAPv2 | **High** |
| WPA3-Personal (SAE), WPA2-PSK / multi-PSK | SAE: elliptic-curve PAKE; PSK: symmetric | SAE is not quantum-safe: offline guessing against recordings becomes possible, one discrete-log solution per guess [UNVERIFIED academic analysis]. PSK is Grover-only, but classically dictionary-attackable | Medium |
| Data frames (CCMP, GCMP-256) | Symmetric | Grover only | Low |
| AP ↔ Mist Edge tunnels (Mist Tunnel, IPsec optional) | IPsec IKE key exchange when enabled; otherwise do not assume encryption | HNDL on IPsec; possible cleartext without it | High |
| RadSec (AP ↔ Mist Edge proxy, or AP ↔ cloud auth) | TLS + certificates | HNDL on identities, VLANs and roles | Medium/high |
| Mist Edge ZTNA connector (if deployed; confirm availability) | TLS | HNDL on private-app traffic | High |
| Mist portal / REST API / webhooks | TLS, API tokens | HNDL on admin sessions and tokens | Medium |
| Device and RadSec certificates, Mist-managed CA chains | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium |

## Vendor PQC status

- **Mist cloud, APs, Mist Edge, Access Assurance:** no ML-KEM/ML-DSA support or roadmap found. [UNVERIFIED]
- **Client side:** EAP key exchange depends on supplicants. Windows SChannel hybrid groups (`X25519_MLKEM768`) arrived in 2026 updates and are **off by default**.
- **IEEE 802.11:** no standardised post-quantum SAE or AKM found. [UNVERIFIED]

Mist is cloud-managed, so PQ changes to cloud and AP channels arrive only through Juniper firmware and cloud updates. Your levers are SSID security choices, tunnel choices, and what crosses untrusted networks.

## Configuration (interim, what you control)

- **Corporate SSIDs:** use WPA3-Enterprise with EAP-TLS and PMF required. Use 192-bit mode/GCMP-256 where clients support it. Retire PEAP-MSCHAPv2.
- **PSK SSIDs:** use WPA3-SAE (H2E in 6 GHz) or multi-PSK with long random per-user keys.
- **Mist Edge tunnels:** enable IPsec for any SSID whose AP-to-Edge path crosses untrusted networks. For flows that need PQ now, put a PQ-capable IPsec underlay between sites and the Edge (FortiOS 7.6.1+, PAN-OS 11.2+, IOS XE 26.1+, strongSwan 6.x; see the `ipsec` skill).
- **RADIUS:** use the Mist Edge RadSec proxy or cloud RadSec instead of UDP RADIUS across the WAN, and enforce Message-Authenticator on the RADIUS server.
- **API automation:** use hybrid-capable TLS clients (OpenSSL 3.5+, Go 1.24+ with a go.mod `go` line of 1.24 or later, rustls with aws-lc-rs) so hybrid ML-KEM is negotiated automatically if the Mist API edge offers it.

## EAP sizing impact of ML-DSA certificates

ML-DSA-65 adds about 5 KB per certificate (1,952 B key + 3,309 B signature, FIPS 204). PQ chains multiply EAP-TLS fragments and RADIUS round trips, which makes AP-to-RADIUS latency over RadSec or the cloud matter more. Keep 802.11r/OKC on and test authentication SLE timings in a lab before you deploy PQ certificates.

## Verification

```sh
# Mist API / portal key exchange (OpenSSL 3.5+ client); use your region's API host
openssl s_client -connect api.mist.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Protocol'
# Failure when only the hybrid group is offered = no hybrid support at that edge.
```

- EAP: capture at the RADIUS server and decode the EAP-TLS ServerHello `key_share` in Wireshark (0x11EC = X25519MLKEM768).
- Tunnels: confirm with a WAN-side capture that AP-to-Mist Edge traffic on untrusted paths is ESP.
- Client security: the Mist client insights/events show the WLAN security type per client. Check that sensitive SSIDs show EAP-TLS/WPA3.

## Interim hardening

- Use EAP-TLS with PMF required and 802.11r for roaming.
- Use IPsec for Mist Edge tunnels across untrusted paths. Keep unencrypted tunnels to trusted campus links only.
- Protect the Mist org with SSO and MFA, least-privilege roles, and scoped, rotated API tokens. The cloud holds every PSK and secret.
- Keep certificate lifetimes for RadSec and EAP short and automated (see the `pki` skill).
- Inventory sites, SSIDs, tunnel modes and data sensitivity.

## Gaps and roadmap

- No Juniper/HPE Mist PQC statement or roadmap found. [UNVERIFIED]
- The key exchange used by AP-to-Mist Edge IPsec and its configurability are [UNVERIFIED].

## Sources

- https://support.juniper.net/support/pdf/guidelines/mist-ai-cloud-service-description.pdf (Mist cloud transport and at-rest encryption; no PQC mention; fetched 2026-12-05)
- https://www.mist.com/documentation/tls-protocol-mist-use/ (AP-to-cloud TLS 1.2; no PQC mention; fetched 2026-12-05)
- Windows SChannel hybrid groups (off by default): see the `windows-server` and `windows-client` skills in the os plugin.
- https://csrc.nist.gov/pubs/fips/204/final (NIST FIPS 204 ML-DSA sizes)
- Standards primer: see the `pki` and `overview` skills in the security plugin.

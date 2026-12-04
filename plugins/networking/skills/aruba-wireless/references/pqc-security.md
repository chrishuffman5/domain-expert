# HPE Aruba Networking Wireless Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets ran out during this pass, so no HPE Aruba Networking page was reached. A sibling pass for the `clearpass` skill also found no HPE Aruba PQC statement. As of 2026-12-04, no PQC support or roadmap for AOS 8/AOS 10 wireless, Aruba Central or Aruba gateways was found in vendor documentation (unconfirmed absence, so re-check the AOS 10 release notes and HPE security bulletins).

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| 802.1X / EAP-TLS, PEAP, TEAP (client ↔ ClearPass/RADIUS) | TLS key exchange inside EAP; certificates (ClearPass, OnBoard) | Harvest-now-decrypt-later (HNDL). A recorded EAP exchange plus 4-way handshake gives, once the (EC)DHE is broken, MSK → PMK → PTK, which **decrypts recorded Wi-Fi traffic**. PEAP also exposes MSCHAPv2 | **High** |
| WPA3-Personal (SAE), MPSK | SAE: elliptic-curve PAKE; MPSK/WPA2-PSK: symmetric | SAE is not quantum-safe: a CRQC enables offline guessing against recordings, one discrete-log solution per guess [UNVERIFIED academic analysis]. PSK modes are Grover-only, but classically dictionary-attackable | Medium |
| Data frames (CCMP-128, GCMP-256) | Symmetric | Grover only. GCMP-256 (WPA3-Enterprise 192-bit) keeps a 128-bit margin | Low |
| AP ↔ gateway tunnels (AOS 10), AP ↔ controller CPSec (AOS 8), tunneled node / user-based tunnelling | IPsec (IKE) for control; GRE for data per this skill's architecture notes [UNVERIFIED exact AOS 10 split] | HNDL on control channel and keys. GRE data is unencrypted unless carried in IPsec | High |
| Gateway SD-WAN / VPNC overlays (Central tunnel orchestration) | IPsec, keys orchestrated by Central [UNVERIFIED] | HNDL | **Urgent** for WAN |
| AP/gateway/switch ↔ Aruba Central (HTTPS/WebSocket) | TLS | HNDL on config, PSKs and RADIUS secrets pushed from the cloud | High |
| RadSec (AP/gateway ↔ ClearPass or cloud auth) | TLS + certificates | HNDL on RADIUS attributes | Medium/high |
| Central UI/API (OAuth tokens), on-prem controller WebUI/SSH | TLS / SSH | HNDL on admin sessions and API tokens | Medium |
| Device certificates (factory TPM certs), OnBoard CA | RSA/ECDSA signatures | Forgery once a CRQC exists; long-lived roots | Medium |

## Vendor PQC status

- **AOS 10 / AOS 8 / Central / gateways:** no ML-KEM, ML-DSA or PQC roadmap found. [UNVERIFIED]
- **ClearPass:** no PQC found (see the `clearpass` skill's PQC reference).
- **Client side:** EAP key exchange depends on the supplicant. Windows SChannel hybrid groups (`X25519_MLKEM768`) arrived in 2026 updates and are **off by default**.
- **IEEE 802.11:** no standardised post-quantum SAE or AKM found. [UNVERIFIED]

## Configuration (interim, what you control)

- **Enterprise SSIDs:** use WPA3-Enterprise with EAP-TLS (OnBoard or enterprise PKI). Use CNSA/192-bit mode (GCMP-256) where all clients support it. Retire PEAP-MSCHAPv2.
- **Personal SSIDs:** use WPA3-SAE with H2E (mandatory in 6 GHz) and long random passphrases, or MPSK with per-device keys. Never reuse a short shared PSK across sites.
- **Tunnels:** where AP-to-gateway or gateway-to-VPNC traffic crosses untrusted networks, make sure the tunnels are IPsec-protected, not bare GRE. For flows needing PQ now, add a PQ-capable IPsec underlay (FortiOS 7.6.1+, PAN-OS 11.2+, IOS XE 26.1+, strongSwan 6.x; see the `ipsec` skill).
- **RADIUS:** use RadSec to ClearPass (or carry RADIUS in IPsec) and enforce Message-Authenticator.
- **Central API clients:** use hybrid-capable TLS clients (OpenSSL 3.5+, Go 1.24+ with a go.mod `go` line of 1.24 or later, recent browsers). If Central's edge adds hybrid ML-KEM, they negotiate it automatically.

## EAP sizing impact of ML-DSA certificates

ML-DSA-65 keys are 1,952 B and signatures 3,309 B (FIPS 204). A PQ certificate chain multiplies EAP-TLS fragments, and each fragment costs a RADIUS round trip through the AP/gateway. Before piloting, review the 802.1X timers in the AAA profile and the ClearPass RADIUS timeouts, and keep 802.11r/OKC on so roams skip full EAP. [UNVERIFIED exact AOS profile field names]

## Verification

```sh
# Central / controller WebUI / API key exchange (OpenSSL 3.5+ client)
openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Protocol'
```

- EAP: capture at ClearPass and decode the EAP-TLS ServerHello `key_share` in Wireshark (0x11EC = X25519MLKEM768; 0x001D = x25519, classical).
- Client association: check the client's AKM and cipher in Central (client details) or with `show user` / `show ap association` on AOS 8 controllers. [UNVERIFIED output fields]
- Tunnels: confirm with a capture on the WAN side that AP/gateway traffic is ESP, not bare GRE (IP protocol 47).

## Interim hardening

- Use EAP-TLS everywhere feasible, with PMF required and GCMP-256 where supported.
- Use IPsec, not bare GRE, across untrusted transport. Shorten IPsec lifetimes. Prefer IKEv2 with AES-256-GCM and DH 20/21 where configurable.
- Protect Central accounts with SSO and MFA, scope and rotate API tokens. Central holds every PSK and RADIUS secret.
- Keep OnBoard/enterprise CA lifetimes short and automated, and plan a parallel PQ hierarchy (see the `pki` skill).
- Inventory sites, tunnel paths and auth methods by data sensitivity.

## Gaps and roadmap

- No HPE Aruba Networking PQC roadmap for wireless, gateways or Central was found. [UNVERIFIED]
- The AOS 10 AP-gateway control/data crypto split and the Central tunnel-orchestrator key exchange are [UNVERIFIED].

## Sources

- No HPE Aruba Networking page was fetched in this pass (budget exhausted). The sibling `clearpass` PQC reference lists HPE Airheads threads located via search 2026-12-04.
- https://arubanetworking.hpe.com/techdocs/ArubaDocPortal/content/cons-cp-home.htm (HPE Aruba Networking documentation portal; not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups (SChannel hybrid groups off by default; fetched 2026-12-04 by a sibling agent)
- https://csrc.nist.gov/pubs/fips/204/final (NIST FIPS 204 ML-DSA sizes)
- Standards primer: see the `pki` and `overview` skills in the security plugin.

# Cisco Catalyst SD-WAN Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- WAN Edges (IOS XE in controller mode) store configuration secrets the same way autonomous IOS XE does: a type 6 master key and type 9 secrets. See the `cisco-ios-xe` skill's `references/encryption.md`.
- SD-WAN Manager (vManage) holds templates, configuration groups, device certificates and the authorised-serial list. A Manager-side at-rest encryption statement was not read in this pass [UNVERIFIED].
- Device identity uses chassis SUDI certificates and Cisco- or enterprise-signed controller certificates.

## Transport encryption

- **Control plane:** every WAN Edge forms DTLS (default) or TLS control connections to the Validator, Controllers and Manager. Device certificates authenticate both sides. **Data-plane IPsec keys are distributed in OMP over these connections**, so their key exchange protects the whole overlay.
- **Data plane (default keying):** ESP AES-256-GCM between TLOCs. Keys are per TLOC, or pairwise when enabled, and a rekey timer rotates them. No IKE is involved.
- **Data plane, IKEv2 keying (26.2.1+):** set IPsec Keying Method = IKEv2 under Configuration Groups > System Profile > Fabric Security. Edges then key IPsec directly with IKEv2. Rekey runs 3,600 to 86,400 s, default 43,200 s. A router reload is required. The initial release supports only dynamic PSK authentication for these tunnels.
- **SIG/SSE and third-party tunnels:** IKEv2. Use AES-GCM-256, SHA-384 and group 19/20/21.
- **Manager GUI/API:** HTTPS. **NETCONF/SSH:** management access. Keep both on management networks.

## Post-quantum status

- **Correction (2026-12-05):** Catalyst SD-WAN **26.2.1** documents PQ encryption. Data-plane IKEv2 can add **ML-KEM-768 (default) or ML-KEM-1024** (`pqc mlkem768 optional` alongside `group 19`), or an **RFC 8784 PPK**. The PPK is either manual or dynamic, fetched from a SKIP/QKD key source with `crypto skip-client`.
- Control connections can carry hybrid ML-KEM once the **Control Connection Protocol is changed from DTLS to TLS** (Control Component Settings > Security). TLS 1.3 then negotiates a hybrid group; Cisco's sample shows `p521_mlkem1024`.
- ML-KEM is **Cisco 8000 Series Secure Routers only** and opt-in (Post quantum encryption = None by default). PPK also runs on Catalyst 8000 Edge and ISR 1000.
- Releases 20.12 to 20.18 / 17.12 to 17.18 have none of this. See `references/pqc-security.md`.

## Actions

1. On older releases, keep the data-plane rekey timer at or below the default and enable pairwise keys. Guard controller reachability tightly, because the control plane carries the data-plane keys.
2. On 26.2.1+ with Cisco 8000 Secure Routers: switch control connections to TLS so TLS 1.3 can negotiate hybrid ML-KEM, then enable IKEv2 keying with ML-KEM-768 `optional` before moving to `required`.
3. Use manual or dynamic PPK where the platform lacks ML-KEM (Catalyst 8000 Edge, ISR 1000).
4. Use enterprise-signed controller certificates with short lifetimes and keep the authorised-serial list tight.
5. Restrict Manager HTTPS/API/SSH to management networks.

## Verification gaps

- Whether 26.2.1 controllers (Validator, Controller, Manager) themselves negotiate hybrid groups with non-8000 edges is not stated.
- SD-WAN Manager at-rest encryption was not read in this pass.
- The FIPS interaction for SD-WAN PQC is not mentioned on the 26.x page.

## Sources

- https://www.cisco.com/c/en/us/td/docs/routers/sdwan/26x-later/security/security-configuration-guide/sd-wan-ikev2-and-post-quantum-encryption.html (fetched 2026-12-05; updated 2026-04-24)
- https://www.cisco.com/c/en/us/td/docs/routers/sdwan/configuration/security/ios-xe-17/security-book-xe/security-overview.html (17.x Security Overview; located via search 2026-12-05, not fetched)
- https://sec.cloudapps.cisco.com/security/center/resources/Cisco-Catalyst-SD-WAN-HardeningGuide (located via search 2026-12-05, not fetched)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04)

# HPE Aruba Networking Wireless Encryption and Post-Quantum Status

> Baseline from vendor documentation as of 2026-12-05. No HPE Aruba Networking wireless page could be fetched within this pass's budget; device- and Central-specific claims are marked [UNVERIFIED] where no HPE source confirms them. Documentation baseline, not a runtime audit: verify against the running AOS 8/AOS 10 release and Central.

## Storage encryption

- **Controllers / gateways (AOS 8, AOS 10 gateways)**: PSKs, RADIUS shared secrets and admin passwords are stored in the configuration in obfuscated/encrypted form, not clear text [UNVERIFIED: algorithm and key location not confirmed in an HPE page this pass]. Config backups and flash archives carry those secrets: treat them as secret material.
- **APs (AOS 10)**: configuration is pushed from Aruba Central; local at-rest protection of PSKs and certificates on the AP is not documented in pages reached [UNVERIFIED].
- **Aruba Central (SaaS on HPE GreenLake)**: holds every SSID PSK, MPSK, RADIUS secret and API token for the estate. HPE's at-rest encryption statement and any customer-managed-key option for Central were not located this pass [UNVERIFIED].
- **Device certificates**: factory TPM-backed device certificates on APs/gateways per this skill's architecture notes [UNVERIFIED key-protection detail].

## Transport encryption

- **Over the air**: WPA3-Enterprise (CCMP-128 or GCMP-256 in 192-bit mode), WPA3-Personal SAE (H2E mandatory in 6 GHz), MPSK/WPA2-PSK. Use PMF required. Open SSIDs are cleartext unless Enhanced Open (OWE) is used.
- **802.1X / EAP**: EAP-TLS key exchange is between the client supplicant and ClearPass/RADIUS; the AP/gateway only relays it (see the `clearpass` skill).
- **AP to gateway / controller**: IPsec for control (CPSec on AOS 8) and GRE for tunnelled user data per this skill's architecture notes [UNVERIFIED exact AOS 10 control/data split]. Bare GRE is unencrypted: carry it inside IPsec across untrusted transport.
- **Gateway SD-WAN / VPNC overlays**: IPsec orchestrated by Central [UNVERIFIED key-exchange details].
- **Devices to Aruba Central** and Central UI/API: TLS (HTTPS/WebSocket); TLS versions and groups not confirmed this pass [UNVERIFIED]. API access uses OAuth tokens.
- **RADIUS**: use RadSec, or IPsec-protected RADIUS, rather than shared-secret RADIUS across untrusted links.

## Post-quantum status

- No HPE Aruba Networking PQC support or roadmap located for AOS 8/10, gateways or Central as of 2026-12-05 (unconfirmed absence).
- Wireless PQ exposure is mostly in EAP-TLS (supplicant + ClearPass), AP/gateway IPsec, and Central TLS. Windows SChannel hybrid groups are off by default (see the `windows-client` skill).
- WPA3-SAE and PSK modes are not quantum-safe designs. Exposure inventory, EAP sizing for ML-DSA chains, verification: `pqc-security.md`.

## Actions

1. Use WPA3-Enterprise with EAP-TLS and PMF required; GCMP-256 (192-bit mode) where all clients support it; retire PEAP-MSCHAPv2.
2. Make sure AP-to-gateway and gateway-to-VPNC traffic is IPsec-protected (not bare GRE) on any untrusted path.
3. Protect Central with SSO + MFA and scoped, rotated API tokens: it holds every wireless secret.
4. Use long random per-device keys (MPSK) or WPA3-SAE with long passphrases on personal SSIDs.
5. Treat controller/gateway config backups as secrets (encrypted storage, restricted access).

## Verification gaps

- Not confirmed in HPE documentation this pass: config-secret encryption algorithm and key location, Central at-rest encryption and BYOK, Central/controller TLS versions, AP-gateway tunnel crypto split, FIPS/CC mode availability per release.

## Sources

- https://arubanetworking.hpe.com/techdocs/ArubaDocPortal/content/cons-cp-home.htm (HPE Aruba Networking documentation portal; not fetched)
- https://csrc.nist.gov/pubs/fips/204/final (ML-DSA sizes used in `pqc-security.md`)

# Prisma Access Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the tenant's dataplane version. Prisma Access runs the PAN-OS dataplane as a service; the `panos` skill (networking plugin) covers PAN-OS crypto profiles in depth.

## Storage encryption

- Prisma Access is SaaS: customer config lives in Strata Cloud Manager/Panorama, logs in Strata Logging Service (formerly Cortex Data Lake). The at-rest algorithm and key hierarchy for both were not stated in pages read as of 2026-12-05 [UNVERIFIED]; Palo Alto publishes a Strata Logging Service Privacy Datasheet (located via search 2026-12-05, not fetched).
- No customer-managed key (BYOK/HYOK) option for Prisma Access config or logs was found in docs read [UNVERIFIED].
- Decryption keys: the Forward Trust / Forward Untrust CA private keys you upload or generate are held in the Prisma Access config; issue them from your own PKI and keep them short-lived.
- Prisma SD-WAN ION devices have a FIPS / FIPS-CC mode with a FIPS-approved cipher list (located via search 2026-12-05, not fetched). The ION PQC page states FIPS mode is not available in ION 6.8.1.

## Transport encryption

- **Mobile Users (GlobalProtect):** portal/gateway over TLS, tunnel over IPsec with SSL fallback. Cipher and TLS-version defaults are set by the Prisma Access service, not stated in pages read.
- **Remote Networks / Service Connections:** IPsec with customer-chosen IKE and IPsec crypto profiles. Use IKEv2, AES-256-GCM, DH group 20/21 or higher; drop IKEv1 where peers allow.
- **SSL Forward Proxy decryption:** two TLS legs (client to Prisma, Prisma to server). The decryption profile sets min/max protocol version and key exchange; PQC decryption of TLS 1.3 is supported (see below).
- **Management plane:** Strata Cloud Manager / Panorama over HTTPS; PAN-OS 12.1+ adds quantum-safe TLS on the management plane on NGFW/Panorama; not stated for the SCM SaaS.
- **ZTNA Connector:** tunnel crypto not documented in pages read [UNVERIFIED].

## Post-quantum status

- Confirmed: PQC (hybrid ECC + ML-KEM) TLS 1.3 decryption and inspection (Prisma Access release notes, March 2026; PAN-OS 12.1 feature support, November 2025).
- PAN-OS has RFC 8784 PPK (11.1+) and RFC 9370 hybrid ML-KEM IKEv2 (11.2+), but Prisma Access docs do not map them to Remote Network or Service Connection tunnels [UNVERIFIED].
- No PQC statement for GlobalProtect tunnels or ML-DSA certificates.
- Full detail: `pqc-security.md`.

## Actions

1. Move every Remote Network and Service Connection to IKEv2 with AES-256-GCM and DH 20/21; add RFC 9370 ML-KEM or an RFC 8784 PPK as soon as the tenant UI offers it.
2. Enable PQC KEM families in the decryption profile so hybrid sessions are decrypted, not downgraded; record any PQ key-share blocking as an accepted risk.
3. Ask Palo Alto (support case) for the at-rest encryption, key ownership and FIPS status of SCM and Strata Logging Service for your region, and record it.
4. Issue Forward Trust CAs from your own PKI with short lifetimes; rotate on staff or tenant changes.
5. Keep private apps on their own TLS 1.3 with a PQ-capable stack so private traffic does not rely only on the tunnel.

## Verification gaps

- At-rest algorithm, key hierarchy and BYOK for SCM config and Strata Logging Service: not stated in pages read as of 2026-12-05.
- GlobalProtect TLS/IPsec default ciphers and TLS versions in Prisma Access: not stated in pages read.
- FIPS 140-3 status of the Prisma Access dataplane: not stated in pages read.

## Sources

- https://docs.paloaltonetworks.com/prisma-access/release-notes/6-1/prisma-access-about/new-features (fetched 2026-12-05)
- https://docs.paloaltonetworks.com/content/techdocs/en_US/network-security/quantum-security/administration/quantum-security-concepts/support-for-quantum-features.html (fetched 2026-12-05)
- https://docs.paloaltonetworks.com/prisma-sd-wan/administration/prisma-sd-wan-sites-and-devices/prisma-sd-wan-ports-and-interfaces/post-quantum-cryptography-overview (fetched 2026-12-05)
- https://docs.paloaltonetworks.com/content/techdocs/en_US/prisma-sd-wan/administration/prisma-sd-wan-sites-and-devices/set-up-devices/fips-and-fips-cc-security.html (located via search 2026-12-05, not fetched)
- https://www.paloaltonetworks.com/resources/datasheets/cortex-data-lake-privacy (Strata Logging Service Privacy Datasheet; located via search 2026-12-05, not fetched)
- https://docs.paloaltonetworks.com/compatibility-matrix/prisma-access/what-features-does-prisma-access-support (located via search 2026-12-05, not fetched)

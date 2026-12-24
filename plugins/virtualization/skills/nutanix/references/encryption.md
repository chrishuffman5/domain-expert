# Nutanix AHV Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running AOS/AHV/Prism Central version. The portal.nutanix.com Security Guide is JavaScript-rendered and could not be read by the fetcher; its pages are listed as located, not fetched.

## Storage encryption

- **Data-at-rest encryption (DARE)** options: **software encryption (AES-256)** in AOS, **self-encrypting drives (SED)**, or **dual** (software layered over SED).
- **Key management**: the native (built-in) key manager needs no third-party KMS; external enterprise key managers (EKM) are supported and you can migrate between native and EKM. External KMS configuration over KMIP is documented in the AOS Security Guide (located, not fetched).
- **FIPS**: Nutanix describes the software module as a FIPS 140-2 Level 1 validated encryption module.
- **Default**: whether DARE is on by default is not stated on the page read; treat it as off until enabled (confirm with `ncli data-at-rest-encryption get-status` [UNVERIFIED subcommand spelling]).
- **Prism Central storage-policy-based encryption** can scope encryption per policy (located, not fetched).
- Nutanix Cloud Clusters (NC2) on AWS has its own encryption tech note (located, not fetched).

## Transport encryption

- **Prism Element / Prism Central / REST API**: HTTPS (TLS) on 9440; TLS versions, cipher defaults and library were not stated on any page read [UNVERIFIED].
- **KMIP to external KMS**: TLS with certificates exchanged during KMS setup (Security Guide, located, not fetched).
- **Async / NearSync / Metro / Leap replication**: encryption of replication traffic was not stated on the pages read [UNVERIFIED]; assume plaintext unless your AOS release documents otherwise, and carry it over a VPN.
- **CVM / AHV SSH**: Nutanix-maintained Enterprise Linux OpenSSH; version not stated [UNVERIFIED].

## Post-quantum status

- No Nutanix ML-KEM/ML-DSA statement or roadmap located as of 2026-12-05 [UNVERIFIED]. Prism, KMIP and replication should be treated as classical.
- DARE (AES-256) is symmetric and not Shor-exposed; the KMIP TLS channel that delivers keys is the exposure.
- Details: `pqc-security.md`.

## Actions

1. Enable software DARE (or dual with SEDs) on clusters holding regulated data; prefer an external KMIP KMS whose TLS endpoint can move to hybrid ML-KEM.
2. Carry all inter-site replication inside an IPsec VPN (see the `ipsec` skill), PQC-capable where available.
3. Isolate Prism, CVM and KMIP networks; restrict 9440 to admin subnets.
4. Probe 9440 and the KMS port with `openssl s_client -groups X25519MLKEM768:X25519` after each AOS/PC upgrade.

## Verification gaps

- DARE default state, Prism TLS versions/library, replication transport encryption, CVM OpenSSL/OpenSSH versions: not stated on pages read as of 2026-12-05.

## Sources

- https://www.nutanix.com/products/security/encryption (fetched 2026-12-05)
- https://portal.nutanix.com/page/documents/details?targetId=Nutanix-Security-Guide%3Awc-security-data-encryption-wc-c.html (fetched 2026-12-05; page body did not render)
- https://portal.nutanix.com/page/documents/details?targetId=Nutanix-Security-Guide%3Awc-security-data-encryption-aos-wc-t.html (located via search 2026-12-05, not fetched)
- https://portal.nutanix.com/page/documents/details?targetId=Nutanix-Security-Guide-v7_6%3Amul-external-kms-configure-pcvm-t.html (located via search 2026-12-05, not fetched)
- https://portal.nutanix.com/page/documents/details?targetId=Prism-Central-Guide%3Amul-cluster-storage-policy-encryption-pc-r.html (located via search 2026-12-05, not fetched)

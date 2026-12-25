# Check Point Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running Gaia version and Jumbo Hotfix take.

## Storage encryption

- Management servers (SMS/MDS) hold the security policy database, logs, administrator accounts and the **Internal CA (ICA)** private key that signs SIC, site-to-site VPN, Remote Access client, user and Multi-Portal certificates. Gateways hold their SIC certificate, VPN keys and the HTTPS Inspection CA.
- **ICA key size**: R82.10 raised the default Root CA RSA key from 2048 to 3072 bits on clean installs; on upgrades it applies only if the existing ICA is removed and recreated.
- **HTTPS Inspection keys**: R82.10 adds Hardware Security Module (HSM) integration for TLS 1.3 inspection so inspection private keys are stored and managed in the HSM.
- **Gaia credentials**: local admin passwords are hashed by Gaia; the hash algorithm was not confirmed this pass [UNVERIFIED]. Password policy is set in Gaia Portal/Clish and the vendor Gaia OS Hardening guide.
- Disk/volume encryption of the policy database and logs on appliances and Open Servers: not stated in the pages read (see Verification gaps).

## Transport encryption

- **Site-to-site VPN**: IPsec; IKEv1 or IKEv2 per community. Vendor best practice in the R82 guide: IKEv2 only, AES-GCM (prefer 256), SHA-384, DH group above 15 (prefer 20), PFS on.
- **Remote Access VPN**: Endpoint Security VPN / Mobile Access (IKE or TLS) with ICA or third-party certificates.
- **HTTPS Inspection**: gateway terminates both legs; outbound CA signs leaf certificates; inbound uses server certificates imported to the gateway.
- **SIC** (management to gateway, log and policy channel): TLS with ICA certificates.
- **Admin plane**: Gaia Portal and Management API over HTTPS, SmartConsole, SSH (Expert/Clish).
- TLS library versions and per-channel TLS minimums are not stated in the pages read.

## Post-quantum status

- Site-to-site VPN: Quantum Safe Key Exchange (RFC 9370 over RFC 9242, IKEv2, Simplified Mode only) from R82; Kyber at R82 GA, standard ML-KEM from R82 JHF Take 41 and listed in R82.10 What's New. Hybrid with classical fallback by default; PQC-only via Management API.
- HTTPS Inspection: hybrid `X25519MLKEM768` added in R82.10 (corrected 2026-12-05; earlier skill text said not documented).
- SIC: R82.20 adds post-quantum key exchange for established SIC relationships (algorithm not named in the release notes).
- Management TLS, Remote Access VPN, PPK and ML-DSA certificates: not documented. Details: `pqc-security.md`.

## Actions

1. Upgrade gateways to R82 JHF Take 41+ (or R82.10), enable Quantum Safe Key Exchange on IKEv2 communities, and enforce ML-KEM over Kyber (`use_mlkem_over_kyber`, sk184080).
2. Move HTTPS Inspection to R82.10 for hybrid ML-KEM on inspected sessions, and keep its CA key in an HSM where policy requires.
3. Recreate (plan) the ICA with RSA 3072 when practical and keep certificate lifetimes short for the later PQ signature migration.
4. Apply the vendor Gaia OS hardening guide: strong password policy, restricted admin access, SSH and Gaia Portal only from management networks.
5. Encrypt management server and log storage at the platform layer if data-at-rest controls are required.

## Verification gaps

- Gaia password hash algorithm: [UNVERIFIED] (Gaia hardening and password pages located via search 2026-12-05, not fetched).
- Which HTTPS Inspection leg(s) offer `X25519MLKEM768`, and whether it is on by default: not stated in R82.10 What's New as of 2026-12-05.
- Disk encryption for SMS/gateway storage and TLS versions per admin channel: not stated in the pages read.

## Sources

- https://sc1.checkpoint.com/documents/R82.10/WebAdminGuides/EN/CP_R82.10_RN/Content/Topics-RN/Whats-New.htm (fetched 2026-12-05)
- https://sc1.checkpoint.com/documents/R82.20/WebAdminGuides/EN/CP_R82.20_RN/CP_R82.20_ReleaseNotes.pdf (fetched 2026-12-25)
- https://sc1.checkpoint.com/documents/R82/WebAdminGuides/EN/CP_R82_SitetoSiteVPN_AdminGuide/Content/Topics-VPNSG/Quantum-Safe-Key-Exchange.htm (fetched 2026-12-04)
- https://sc1.checkpoint.com/documents/Check_Point_Gateway_and_Management_Hardening/Content/CP-Hardening/Gaia-OS-Hardening.htm (located via search 2026-12-05, not fetched)
- https://sc1.checkpoint.com/documents/R82/WebAdminGuides/EN/CP_R82_Gaia_AdminGuide/Content/Topics-GAG/Password-Policy-Gaia-Portal.htm (located via search 2026-12-05, not fetched)

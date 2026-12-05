# Citrix Hypervisor / XenServer Encryption and Post-Quantum Status

> Baseline from vendor documentation located 2026-12-05 (research budget allowed search only for this skill; no XenServer page was fetched). Documentation baseline, not a runtime audit: verify against the running XenServer 8 / Citrix Hypervisor 8.2 build. XCP-ng (Vates) is a separate vendor and was not researched.

## Storage encryption

- No XenServer-native VM disk encryption was located on vendor pages [UNVERIFIED]. Storage Repositories (NFS, iSCSI, FC, GFS2, local) store VDIs as presented by the storage; encrypt at the array/SED layer or inside the guest (BitLocker, LUKS).
- Storage traffic (NFS, iSCSI) is typically plaintext; isolate the storage network.

## Transport encryption

- **XAPI / XenCenter / management API**: HTTPS on 443 using host TLS certificates; you can install a CA-signed TLS certificate per host (XenCenter docs, located).
- **Pool member to coordinator**: XenServer 8 documents **certificate verification** for pool communication (located, not fetched); whether it is on by default for upgraded pools is [UNVERIFIED].
- **XenMotion / Storage XenMotion**: transport encryption not stated on pages located [UNVERIFIED]; treat as plaintext on the migration network.
- **dom0 SSH**: dom0's OpenSSH; version not stated [UNVERIFIED].
- **HDX/ICA display traffic** belongs to Citrix Virtual Apps and Desktops (CVAD), not the hypervisor; its TLS/DTLS status was not researched here.

## Post-quantum status

- No XenServer/Citrix Hypervisor PQC feature or roadmap located [UNVERIFIED]; XAPI, pool traffic and dom0 SSH follow dom0's OpenSSL/OpenSSH and should be treated as classical.
- NetScaler (same parent, Cloud Software Group) documents front-end hybrid PQC; see the `netscaler` skill. Details: `pqc-security.md`.

## Actions

1. Enable pool certificate verification and replace self-signed host certificates with CA-signed ones.
2. Put management, storage and XenMotion traffic on isolated networks; carry cross-site migration and backup over an IPsec VPN (see the `ipsec` skill).
3. Encrypt sensitive VM data inside the guest or at the storage array.
4. Probe 443 with `openssl s_client -groups X25519MLKEM768:X25519` after each update and record the result.

## Verification gaps

- TLS versions/ciphers on XAPI, default state of certificate verification, XenMotion encryption, any VDI encryption feature: no XenServer page fetched as of 2026-12-05.

## Sources

- https://docs.xenserver.com/us/en/xenserver/8/hosts-pools/certificate-verification.html (located via search 2026-12-05, not fetched)
- https://docs.xenserver.com/en-us/xencenter/8-2/hosts-certificates.html (located via search 2026-12-05, not fetched)
- https://docs.xenserver.com/en-us/xenserver/8/xenserver-8.4.pdf (located via search 2026-12-05, not fetched; title shows Citrix Systems copyright, confirming domain ownership)
- https://docs.netscaler.com/en-us/citrix-adc/current-release/ssl/hybrid-pqc.html (cited in `pqc-security.md`, not re-fetched)

# HPE Aruba Networking AOS-CX Encryption and Post-Quantum Status

> Baseline from vendor documentation located 2026-12-05. No HPE page could be fetched within this pass's budget, so every device-specific claim below is either sourced from the earlier skill content or marked [UNVERIFIED]. Documentation baseline, not a runtime audit: verify against the running AOS-CX release.

## Storage encryption

On a switch, "storage" means secrets in the configuration and on flash.
- Secrets entered with the `plaintext` keyword (`user ... password plaintext`, `radius-server host ... key plaintext`) are shown in the running-config as `ciphertext` values, i.e. stored encrypted or hashed rather than in clear [UNVERIFIED: algorithm and key-encryption key not confirmed in an HPE page this pass].
- Whether ciphertext can be exported to another switch, and how the export key is protected, is not confirmed this pass [UNVERIFIED]. Treat config backups as secret material regardless.
- Certificates and private keys (`crypto pki`), and their protection (TPM on supported platforms), not confirmed this pass [UNVERIFIED].
- `ntp authentication-key ... md5` in older examples is symmetric MD5: prefer SHA-based keys where the release supports them.

## Transport encryption

- **SSH** (CLI, SCP/SFTP): `ssh server vrf mgmt`; `ip ssh minimum-hostkey-size` defaults to 2048 in this skill's examples. Algorithm-list commands for KEX/ciphers/MACs exist per the security guide [UNVERIFIED keyword spelling]. Disable Telnet (`no telnet server vrf mgmt`).
- **REST API / Web UI**: HTTPS with the device certificate; TLS versions and cipher defaults not confirmed this pass [UNVERIFIED].
- **Aruba Central / GreenLake**: device-initiated TLS to the cloud; stack decided by AOS-CX and the Central front end.
- **RADIUS**: classic RADIUS shared-secret obfuscation only; use RadSec to ClearPass (see the `clearpass` skill) or keep RADIUS on the management VRF.
- **MACsec**: a `cipher-suite` command exists in the MACsec chapter (located via search); use the 256-bit GCM-AES (XPN) suite and a high-entropy static CAK or 802.1X-derived keys [UNVERIFIED exact keyword].
- **SNMP**: use SNMPv3 with AES privacy; v1/v2c are cleartext.

## Post-quantum status

- No HPE Aruba Networking PQC statement for AOS-CX located as of 2026-12-05 (unconfirmed absence; no HPE page fetched this pass).
- SSH/TLS hybrid support depends on the libraries bundled per release: measure with `ssh -vv` and `openssl s_client -groups X25519MLKEM768`.
- Exposure inventory, verification and interim hardening: `pqc-security.md`.

## Actions

1. Keep SSH and HTTPS on the `mgmt` VRF only, disable Telnet/HTTP, and reach them through a PQ-capable jump host.
2. Raise `ip ssh minimum-hostkey-size` to 3072 or use ECDSA P-384 host keys.
3. Enable MACsec (256-bit suite) on uplinks, VSX ISL and DCI links carrying sensitive traffic.
4. Move RADIUS to RadSec or a protected segment; use SNMPv3 authPriv with AES.
5. Treat config backups (ciphertext secrets) as secrets: encrypted storage, restricted access.

## Verification gaps

- Not confirmed this pass in HPE documentation: password/key encryption algorithm and key location, export-password behaviour, TLS defaults for REST/Web UI, SSH algorithm-list keywords and defaults, MACsec cipher keywords, FIPS mode availability.
- Start with the AOS-CX 10.16 Security Guide for your platform family (Sources).

## Sources

- https://arubanetworking.hpe.com/techdocs/AOS-CX/10.16/PDF/security_5420-6200-6300-6400.pdf (AOS-CX 10.16 Security Guide; located via search 2026-12-05, not fetched)
- https://arubanetworking.hpe.com/techdocs/AOS-CX/10.16/PDF/security_8100-8360.pdf (located via search 2026-12-05, not fetched)
- https://arubanetworking.hpe.com/techdocs/AOS-CX/10.14/HTML/security_8100-8360/Content/Chp_MACsec/MACsec_cmds/cip-sui-mac-ll-10.htm (MACsec `cipher-suite` command; located via search 2026-12-05, not fetched)
- https://arubanetworking.hpe.com/techdocs/AOS-CX/10.15/HTML/security_832x-8400-9300-10000/Content/Chp_MACsec/best-prac-macsec.htm (MACsec best practices; located via search 2026-12-05, not fetched)
- https://arubanetworking.hpe.com/techdocs/ArubaDocPortal/content/cons-cp-home.htm (documentation portal; not fetched)

# DENT (DentOS) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify on the switch (`ssh -V`, `openssl version`). The DENT documentation site has no security, SSH, TLS or certificate pages as of this date.

## Storage encryption

- No DENT documentation on at-rest encryption was found. DentOS is a Linux distribution on switch flash: configs (FRR, `/etc/network/interfaces`, tc persistence), SSH host keys, 802.1X/RADIUS secrets and any TLS keys are ordinary files protected by Linux permissions [UNVERIFIED: no DENT statement].
- DentOS 3.2 is the latest release and uses a Debian 10 base (LTS ended 30 June 2024); Debian 12 is planned for the unreleased DENT 4.0; disk encryption and secure boot are not documented.
- Treat config backups as secrets (they carry RADIUS shared secrets and FRR authentication keys).

## Transport encryption

- **Management**: SSH from the Linux base; TLS services only where you install them (DENT documents no NETCONF/RESTCONF interface). Versions and defaults come from the Debian OpenSSH/OpenSSL packages, not from DENT.
- **Port access control**: IEEE 802.1X (port-based authentication) and MAC authentication are documented; the EAP tunnel is negotiated between the supplicant and the RADIUS server, and the switch-to-RADIUS leg is classic RADIUS unless you tunnel it [UNVERIFIED: no RadSec documentation found].
- **Routing protocols** (FRR): MD5/HMAC keychain authentication only; no encryption.
- No MACsec or IPsec configuration is documented on docs.dent.dev; carry branch traffic over an IPsec device or a PQ-capable VPN (see the `ipsec` skill).

## Post-quantum status

- No DENT PQC statement. PQ key exchange is inherited from the base OS packages: OpenSSH 9.0+ defaults to `sntrup761x25519-sha512`, 10.0+ to `mlkem768x25519-sha256`; ML-KEM TLS needs OpenSSL 3.5+.
- A Debian 10 base predates both OpenSSH 9.0 and OpenSSL 3.5, so a v3.x DentOS box is expected to be classical-only [UNVERIFIED: package versions not checked on debian.org]. Debian 12 (planned for DENT 4.0) also predates OpenSSL 3.5 [UNVERIFIED].
- FRR keychain authentication is symmetric and not exposed to Shor's algorithm.

## Actions

1. Check the box: `ssh -V`, `openssl version`, `sshd -T | grep -i kexalgorithms`; assume classical unless OpenSSH >= 9.0.
2. Put management behind a PQ-capable jump host (OpenSSH 10) on an isolated management network.
3. Never pin `KexAlgorithms` to a classical-only list once the base supports hybrids.
4. Protect RADIUS (IPsec/RadSec proxy) and restrict access to config backups.
5. Track the DENT 4.0 Debian 12 upgrade and patch the base OS between DENT releases.

## Verification gaps

- docs.dent.dev has no pages on SSH, TLS, certificates, secure boot, disk encryption, MACsec/IPsec or FIPS as of 2026-12-05; OpenSSH/OpenSSL versions per DentOS release are not stated.

## Sources

- https://www.debian.org/News/2024/20240615 (Debian 10 LTS end of life)
- https://docs.dent.dev/ (navigation and release notes: Debian 10 in v3.2, Debian 12 planned for 4.0; fetched 2026-12-05)
- https://docs.dent.dev/PlatformConfigurations/IEEE802.1xPortBasedAuthentication.html (located via fetch 2026-12-05, not fetched)
- https://dent.dev/announcements/2023/04/19/dentos-3-0-unveiled-open-source-nos-powering-distributed-enterprise-edge-brings-network-management-scalability-and-security-via-new-rapid-release-cycle/ (located via search 2026-12-05, not fetched)

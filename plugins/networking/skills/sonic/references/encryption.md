# SONiC Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running image (community SONiC and commercial distributions differ).

## Storage encryption

- **No at-rest encryption is documented by the project.** Configuration persists in `/etc/sonic/config_db.json` and the Redis ConfigDB; treat both, and every copy of `config_db.json`, as secrets if they hold AAA shared secrets, MACsec CAKs or SNMP communities.
- MACsec static CAKs are stored in ConfigDB profiles; protect access to the switch shell and Redis.
- Disk encryption and secure boot depend on the hardware platform and distributor; the sonic-buildimage README does not cover secure boot or image signing.
- The build produces SBOM outputs (CycloneDX, SPDX, SLSA in-toto provenance) per the README; these are supply-chain records, not signatures.

## Transport encryption

- **SSH** (CLI, SCP, Ansible): OpenSSH from the Debian base of the host. Bookworm (202505): OpenSSH 9.2p1 / OpenSSL 3.0. Trixie (202511 and later): OpenSSH 10.0p1 / OpenSSL 3.5. Containers can differ from the host (202511 release notes list bookworm).
- **gNMI / gNOI** (sonic-gnmi) and **RESTCONF** (mgmt-framework): TLS from Go crypto/tls; prefer mutual TLS, management VRF only.
- **MACsec**: wpa_supplicant MKA with static CAK; use a 256-bit XPN cipher suite on DCI links.
- **Image download**: `sonic-installer install <url>` and ONIE over HTTP or HTTPS; always use HTTPS from an internal repository and check hashes.
- **Routing protocols**: BGP MD5 / TCP-AO (FRR) authenticate but do not encrypt.
- TLS version defaults for gNMI and RESTCONF: not stated in the README.

## Post-quantum status

- No SONiC project PQC statement found. SSH and OpenSSL-based TLS inherit PQ from the Debian base: a trixie-based image gives OpenSSH 10.0 `mlkem768x25519-sha256` and OpenSSL 3.5 `X25519MLKEM768`; bookworm gives only `sntrup761x25519-sha512` on SSH and classical TLS.
- Go components offer `X25519MLKEM768` only when built with Go 1.24+ and a go.mod `go` line >= 1.24; verify with a handshake.
- Full inventory, MACsec and SSH config, verification: `pqc-security.md`.

## Actions

1. Check each fleet segment: `cat /etc/debian_version`, `openssl version`, `ssh -V`, `show version`.
2. Measure the gNMI handshake with `openssl s_client -groups X25519MLKEM768`; keep gNMI on the management VRF with mTLS.
3. Do not pin `KexAlgorithms` to classical-only lists.
4. Encrypt DCI links with MACsec using a 256-bit cipher and high-entropy CAKs.
5. Lock down access to `config_db.json`, its backups and Redis, which can hold AAA secrets and MACsec CAKs.

## Verification gaps

- At-rest protection of ConfigDB secrets, secure boot and image signing: not stated in the README.
- Go toolchain: the branch build pins Go 1.24.4 (202511) and 1.26 (202605) in `rules/sonic-fips.mk`; confirm the running gNMI binary with a handshake.

## Sources

- https://github.com/sonic-net/sonic-buildimage (README; fetched 2026-12-05; `build_debian.sh`, `slave.mk`, `rules/sonic-fips.mk` per branch, checked 2026-12-25)
- https://github.com/sonic-net/SONiC/tree/master/doc/release-notes (checked 2026-12-25)
- https://www.debian.org/releases/stable/release-notes/whats-new.html (Debian base OS; fetched 2026-12-04 by the `debian` skill pass)

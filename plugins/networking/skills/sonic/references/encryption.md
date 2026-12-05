# SONiC Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running image (community SONiC and commercial distributions differ).

## Storage encryption

- **No at-rest encryption is documented by the project.** Configuration persists in `/etc/sonic/config_db.json` and the Redis ConfigDB; treat both, and every copy of `config_db.json`, as secrets if they hold AAA shared secrets, MACsec CAKs or SNMP communities.
- MACsec static CAKs are stored in ConfigDB profiles; protect access to the switch shell and Redis.
- Disk encryption and secure boot depend on the hardware platform and distributor; the sonic-buildimage README does not cover secure boot or image signing.
- The build produces SBOM outputs (CycloneDX, SPDX, SLSA in-toto provenance) per the README; these are supply-chain records, not signatures.

## Transport encryption

- **SSH** (CLI, SCP, Ansible): OpenSSH from the Debian base. Bookworm: OpenSSH 9.2p1 / OpenSSL 3.0. Trixie: OpenSSH 10.0p1 / OpenSSL 3.5 (from the `debian` skill).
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

- Debian release per SONiC release branch: not stated in the sonic-buildimage README (2026-12-05).
- At-rest protection of ConfigDB secrets, secure boot and image signing: not stated in the README.
- Go toolchain used for sonic-gnmi on each branch: not checked.

## Sources

- https://github.com/sonic-net/sonic-buildimage (README; fetched 2026-12-05)
- https://www.debian.org/releases/stable/release-notes/whats-new.html (Debian base OS; fetched 2026-12-04 by the `debian` skill pass)

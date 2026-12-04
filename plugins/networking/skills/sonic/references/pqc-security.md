# SONiC Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets were exhausted before any SONiC project source could be retrieved. SONiC builds on Debian, so its SSH/TLS posture follows the Debian release the image is built on; the Debian facts below come from the `debian` skill's verified pass. Which Debian release each SONiC branch uses is marked [UNVERIFIED].

## Quantum exposure inventory

| SONiC function | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| SSH management (Debian OpenSSH: CLI/KLISH, SCP image upgrades, Ansible `network.sonic`) | Key exchange; host keys | Key exchange is harvest-now-decrypt-later (HNDL) | **Urgent** |
| gNMI/gNOI telemetry and config (sonic-gnmi, Go) and RESTCONF (mgmt-framework) | TLS / mTLS | HNDL on configs and telemetry | **Urgent** |
| Image download (`sonic-installer install <url>`, ONIE install over HTTP/HTTPS) | TLS on HTTPS URLs; image signing where enabled | HNDL on transfer; forgery later on signatures | Medium |
| MACsec (macsec container, wpa_supplicant MKA, static CAK profiles) | Symmetric data plane; static CAK symmetric | Grover only | Low/medium |
| DASH SmartNIC tunnels / IPsec offload (deployment-specific) | IKE or controller-provisioned keys | HNDL if classical key exchange | Depends |
| BGP/OSPF via FRR (MD5, TCP-AO where supported), BFD | Symmetric | Not exposed to Shor | Low |
| Secure Boot / image signing (vendor or operator-signed builds) | RSA/ECDSA, UEFI/shim/ONIE trust chain | Forgery later; firmware-bound | Owner-dependent |

## PQC status (as of 2026-12-04)

| Component | Status |
|---|---|
| SONiC project PQC statement or roadmap | None located in this pass [UNVERIFIED] |
| OpenSSH in the base image | Debian 12 (bookworm) ships OpenSSH 9.2p1, whose upstream default KEX is the PQ hybrid `sntrup761x25519-sha512@openssh.com`; Debian 13 (trixie) ships OpenSSH 10.0p1, default `mlkem768x25519-sha256` (from the `debian` skill) |
| OpenSSL in the base image | Debian 12: OpenSSL 3.0 (no ML-KEM). Debian 13: OpenSSL 3.5 (ML-KEM, ML-DSA, SLH-DSA, `X25519MLKEM768`) |
| Debian base per SONiC branch | Recent branches (202405 to 202505) are understood to be bookworm-based; trixie migration status unknown [UNVERIFIED]. Check on the box |
| sonic-gnmi TLS | Go crypto/tls: X25519MLKEM768 by default only when built with Go 1.24+ and the main module's go.mod `go` line is >= 1.24 [UNVERIFIED for sonic-gnmi's build] |
| RESTCONF mgmt-framework TLS | Go-based REST server [UNVERIFIED]; same Go rule applies |
| Commercial distributions (Enterprise SONiC from Dell, Broadcom-based vendors, Arista/Cisco SONiC offerings) | Vendor-specific; ask the distributor [UNVERIFIED] |

## Configuration

### SSH

```bash
# On the switch (Linux shell)
ssh -V                                  # OpenSSH version
sshd -T | grep -i kexalgorithms         # what sshd will offer
```

- Never pin `KexAlgorithms` in `/etc/ssh/sshd_config` to a classical-only list (common in older hardening snippets); that removes the default PQ hybrid. If you must pin, keep `mlkem768x25519-sha256` (OpenSSH 9.9+) and `sntrup761x25519-sha512@openssh.com` first, then `curve25519-sha256`.
- SONiC regenerates some files from ConfigDB/templates on reload or upgrade; put sshd overrides where they persist (image customisation or a supported ConfigDB SSH setting on your build) [UNVERIFIED which keys exist in SSH_SERVER table on each branch].

### gNMI / RESTCONF

- Prefer mutual TLS on the gNMI server. The negotiated group depends on the Go toolchain used to build sonic-gnmi; verify with `openssl s_client` rather than assuming.
- If the build negotiates only classical groups, keep gNMI on the management network behind a PQ-capable collector path or terminate it through a PQ-capable TLS proxy on a jump host.

### MACsec

```bash
config macsec profile add PROF --cipher_suite GCM-AES-XPN-256 --primary_cak <64-hex> --primary_ckn <hex>
config macsec port add Ethernet0 PROF
```

Use a 256-bit cipher and a high-entropy static CAK, rotated on a schedule. [UNVERIFIED option spellings; confirm with `config macsec profile add --help` on your branch]

### Building your own image

- Build on a Debian 13 base where your branch supports it to get OpenSSL 3.5 and OpenSSH 10.0 PQ defaults.
- Build Go components (sonic-gnmi, mgmt-framework) with Go 1.24+ and a go.mod `go` line >= 1.24 so crypto/tls offers X25519MLKEM768.

## Verification

```bash
cat /etc/debian_version ; openssl version ; ssh -V
show version                                           # SONiC branch and build
docker exec gnmi ps aux 2>/dev/null | head             # container name varies: gnmi or telemetry
```

From a management client:

```bash
ssh -vv admin@<switch> 2>&1 | grep 'kex: algorithm'
nmap -p22 --script ssh2-enum-algos <switch>
openssl s_client -connect <switch>:<gnmi-port> -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

## Interim hardening

- Keep the OpenSSH default KEX; on bookworm-based images that already includes the `sntrup761x25519` hybrid.
- TLS 1.3 and mutual TLS for gNMI/RESTCONF; management VRF only.
- Encrypt DCI with MACsec (static 256-bit CAK) or a PQ-capable IPsec edge (see the `ipsec` skill).
- Download images over HTTPS from an internal repository and verify image signatures/hashes before `sonic-installer install`.
- Inventory SONiC branch, Debian base, Go toolchain of gNMI, and distributor per fleet segment.

## Gaps and roadmap

- No SONiC community PQC roadmap located in this pass. [UNVERIFIED]
- OpenSSL 3.0 on bookworm-based images has no ML-KEM, so TLS stays classical until the base moves to trixie or a component ships its own PQ-capable TLS stack.
- No ML-DSA SSH authentication in OpenSSH 10.0; host keys stay classical.

## Sources

- https://www.debian.org/releases/stable/release-notes/whats-new.html (fetched 2026-12-04 by the `debian` skill pass; OpenSSL 3.0 to 3.5, OpenSSH 9.2p1 to 10.0p1)
- https://discourse.ubuntu.com/t/post-quantum-support-in-the-upcoming-26-04-lts/76840 (fetched 2026-12-04 by the `debian` skill pass; upstream OpenSSL 3.5 / OpenSSH 10.0 PQ defaults, secondary)
- No SONiC project source could be fetched in this pass. Start at the sonic-net GitHub organisation (sonic-buildimage, sonic-gnmi) and the SONiC Foundation release notes.
- https://csrc.nist.gov/pubs/fips/203/final (NIST)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0)

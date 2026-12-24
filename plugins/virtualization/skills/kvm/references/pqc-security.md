# KVM / QEMU / libvirt: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

> Research note: libvirt/QEMU upstream documentation could not be fetched in this pass (shared research budget exhausted). KVM has no crypto of its own: libvirt and QEMU use GnuTLS for TLS and OpenSSH for `qemu+ssh://`, so PQC is decided by the host distribution. Distribution facts below were verified on 2026-12-04 by the `rhel`, `debian`, `ubuntu` and `sles` skills (os plugin).

## Quantum exposure inventory

| Surface | Library | Quantum risk | Priority |
|---|---|---|---|
| Remote management `qemu+ssh://` (virsh, virt-manager), SSH-tunnelled migration | OpenSSH KEX | Harvest-now-decrypt-later (HNDL) of control traffic and tunnelled migration streams | High |
| Remote management `qemu+tls://` (port 16514) | GnuTLS (x509 mutual TLS) | HNDL | High |
| Live migration data: native QEMU TLS (`virsh migrate --tls`) | GnuTLS in QEMU | HNDL of guest memory/disk (secrets, keys in RAM) | Urgent across untrusted links |
| Live migration data: plain TCP (default for `--live` without `--tls`/`--tunnelled`) | None | Readable today | Urgent: encrypt or isolate first |
| NBD storage migration (`--copy-storage-all`) | GnuTLS when `--tls`, else plaintext | Same as above | Urgent |
| VNC / SPICE consoles | VNC: GnuTLS; SPICE: OpenSSL [UNVERIFIED] | HNDL of console sessions | Medium |
| LUKS-encrypted qcow2/raw volumes, libvirt secrets | Symmetric (AES-256-XTS) | Not quantum-vulnerable | None |
| SEV/TDX attestation, vTPM (swtpm) | Vendor PKI (RSA/ECDSA), TPM keys | Forgery later; firmware roots | Plan |
| x509 certificates for libvirt/QEMU TLS (`/etc/pki/libvirt`, `/etc/pki/qemu`) | RSA/ECDSA signatures | Forgery later | Medium |

## Vendor PQC status

libvirt and QEMU publish no PQC feature of their own [UNVERIFIED]; they negotiate whatever GnuTLS/OpenSSH on the host offers.

| Host distribution | GnuTLS (libvirt/QEMU TLS) | OpenSSH (`qemu+ssh`) |
|---|---|---|
| RHEL 10.1+ (and Rocky/Alma 10.1+) | Hybrid ML-KEM enabled and preferred by the DEFAULT crypto policy; GnuTLS group names `GROUP-X25519-MLKEM768`, `GROUP-SECP256R1-MLKEM768`, `GROUP-SECP384R1-MLKEM1024` (GnuTLS 3.8.10 in 10.2) | `mlkem768x25519-sha256` in DEFAULT policy |
| RHEL 9.7 | Opt-in with `update-crypto-policies --set DEFAULT:PQ` | No SSH ML-KEM |
| RHEL 10.0 | Technology Preview (`DEFAULT:TEST-PQ`), pre-standard; do not mix with 10.1+ | Preview |
| Debian 13 / Ubuntu 25.10+ | GnuTLS PQ status [UNVERIFIED] | OpenSSH 10.0 default `mlkem768x25519-sha256` |
| SLES 16.0 | Native hybrid `x25519mlkem768` in GnuTLS | OpenSSH 10 not yet shipped (end-2025 statement) |
| RHEL 8, Debian 12, SLES 15 | No ML-KEM in GnuTLS | Classical or sntrup (pre-NIST) only |

Both ends of a migration must run a PQ-capable stack; a mixed pair negotiates classical.

## Configuration

```bash
# RHEL 9.7: opt in system-wide (GnuTLS, OpenSSL, NSS) -- RHEL 10.1+ needs nothing
update-crypto-policies --set DEFAULT:PQ
systemctl restart virtqemud virtproxyd   # or libvirtd on monolithic hosts

# Always encrypt migration: native TLS (preferred) ...
virsh migrate --live --tls --verbose myvm qemu+ssh://dest-host/system
# ... and refuse unencrypted migration host-wide: /etc/libvirt/qemu.conf
#   migrate_tls_force = 1        (documented on libvirt.org/migration.html; introducing release [UNVERIFIED])
```

- libvirt and QEMU TLS follow the GnuTLS system priority (`@SYSTEM`, i.e. crypto-policies on RHEL/SLES) unless overridden. Do not set a custom `tls_priority` in `libvirtd.conf`/`virtproxyd.conf` or a `priority=` on QEMU `tls-creds-x509` objects that drops the ML-KEM groups. If you must set one, keep the defaults and add groups explicitly, e.g. `@SYSTEM` or `NORMAL:+GROUP-X25519-MLKEM768` [UNVERIFIED priority-string spelling on non-RHEL GnuTLS].
- Never pin `KexAlgorithms` for root/libvirt SSH to classical-only lists; keep `mlkem768x25519-sha256` first.
- Keep libvirt x509 certificates on short lifetimes from an internal CA you can later move to ML-DSA (RHEL 10.1+ GnuTLS supports ML-DSA certificates).

## Verification

```bash
# Libraries in play
gnutls-cli --version; openssl version; ssh -V; update-crypto-policies --show 2>/dev/null

# Does the local GnuTLS know the hybrid groups?
gnutls-cli --list --priority @SYSTEM 2>/dev/null | grep -i mlkem

# libvirt TLS endpoint: negotiated group
gnutls-cli --x509cafile /etc/pki/CA/cacert.pem --x509certfile /etc/pki/libvirt/clientcert.pem \
  --x509keyfile /etc/pki/libvirt/private/clientkey.pem -p 16514 dest-host </dev/null 2>&1 | grep -iE 'Key Exchange|Group'

# SSH transport KEX
ssh -v root@dest-host true 2>&1 | grep 'kex: algorithm'   # expect mlkem768x25519-sha256

# Was a migration encrypted? check flags and QEMU log on the destination
grep -iE 'tls|migrate' /var/log/libvirt/qemu/myvm.log | tail
```

## Interim hardening

- Always use `--tls` (or `--tunnelled` over SSH) for live migration; plain TCP migration exposes guest memory today.
- Keep migration on a dedicated, non-routed network; cross-site migration only inside a PQC-capable VPN (see the `ipsec` or `wireguard` skills) until both hosts run PQ-capable GnuTLS.
- Encrypt volumes with LUKS (AES-256); use AES-256 for backups.
- Upgrade hypervisor hosts as a pair or cluster; mixed library versions fall back to classical.
- Prefer TLS 1.3 only for libvirt/QEMU TLS where all clients support it.

## Gaps and roadmap

- No libvirt/QEMU PQC statement located; behavior is inherited and must be verified on the wire [UNVERIFIED].
- GnuTLS PQ support on Debian 13 / Ubuntu [UNVERIFIED].
- SPICE TLS library and its group defaults [UNVERIFIED].
- SEV-SNP/TDX attestation chains and vTPM endorsement keys remain classical (vendor roadmaps).

## Sources

- https://access.redhat.com/security/pqc/rhel (fetched 2026-12-04 by the `rhel` skill)
- https://www.redhat.com/en/blog/whats-new-post-quantum-cryptography-rhel-101 (fetched 2026-12-04 by the `rhel` skill)
- https://www.redhat.com/en/blog/prepare-post-quantum-future-rhel-97 (fetched 2026-12-04 by the `rhel` skill)
- https://www.debian.org/releases/stable/release-notes/whats-new.html (fetched 2026-12-04 by the `debian` skill)
- https://www.suse.com/c/suse-state-of-and-strategy-for-post-quantum-cryptography-at-the-end-of-2025 (fetched 2026-12-04 by the `sles` skill)
- https://libvirt.org/migration.html (fetched 2026-12-05: confirms `VIR_MIGRATE_TLS` and the `migrate_tls_force` qemu.conf knob; no PQC or GnuTLS group mention). libvirt.org/kbase/tlscerts.html: not fetched.
- https://csrc.nist.gov/pubs/fips/203/final (NIST ML-KEM; not re-fetched)

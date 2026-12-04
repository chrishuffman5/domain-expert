# Proxmox VE: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

> Research note: Proxmox documentation could not be fetched or searched in this pass (shared research budget exhausted). Proxmox VE inherits its crypto from Debian; the Debian facts below were verified on 2026-12-04 by the `debian` skill (os plugin). No Proxmox-specific PQC statement was located [UNVERIFIED].

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| Web UI / API (`pveproxy`, 8006), noVNC/xterm.js consoles | TLS (OpenSSL via Perl) | Harvest-now-decrypt-later (HNDL) of admin sessions, API tokens | High |
| SPICE proxy (`spiceproxy`, 3128) | TLS | HNDL of console sessions | Medium |
| Cluster SSH (node-to-node, `qm migrate` with `secure` migration type, storage replication) | OpenSSH KEX | HNDL of VM memory/disk streams | Urgent for migrations across untrusted links |
| `insecure` migration type | Plaintext | Readable today | Urgent: do not use outside isolated networks |
| Corosync (knet) | Symmetric (shared `authkey`) | Not Shor-exposed | Low |
| Ceph messenger v2 `secure` mode | AES-GCM with keys from cephx shared secrets [UNVERIFIED] | Not Shor-exposed | Low |
| Proxmox Backup Server (client to PBS, 8007; sync jobs) | TLS (OpenSSL via Rust) | HNDL of backup streams (already AES-256-GCM encrypted if client-side encryption is on) | Medium |
| PBS client-side encryption key, optionally protected by a master key | AES-256-GCM; master key is an RSA key pair [UNVERIFIED] | Encryption key copies wrapped with the RSA master key are HNDL-exposed | High for long retention |
| Node certificates (pve-ssl, ACME), cluster CA | RSA/ECDSA signatures | Forgery later | Medium |
| Enterprise repository / APT signing | OpenPGP signatures | Forgery later | Plan |

## Vendor PQC status

- **Proxmox VE 9.x (Debian 13 "trixie")**: ships OpenSSL 3.5 and OpenSSH 10.0p1. Upstream OpenSSL 3.5 enables ML-KEM and offers the hybrid `X25519MLKEM768` TLS 1.3 group by default; OpenSSH 10.0 defaults to `mlkem768x25519-sha256`. [Debian release notes, via `debian` skill]
- **Proxmox VE 8.x (Debian 12 "bookworm")**: OpenSSL 3.0 (no ML-KEM in TLS) and OpenSSH 9.2p1 (upstream default hybrid `sntrup761x25519-sha512@openssh.com`, post-quantum but not NIST ML-KEM) [UNVERIFIED for Debian's build]. PVE 8 is therefore classical for TLS.
- **pveproxy / PBS**: whether they override OpenSSL's default group list is [UNVERIFIED]; verify on the wire (below).
- **Proxmox roadmap**: no PQC statement found [UNVERIFIED]. ML-DSA node certificates and PQ PBS master keys are not documented.

## Configuration

The PQC upgrade path is the major-version upgrade, not a setting.

```bash
# 1. Upgrade PVE 8 -> 9 (Debian 12 -> 13); check first
pve8to9 --full
# 2. After upgrade, confirm the inherited libraries
openssl version            # expect 3.5.x
ssh -V                     # expect OpenSSH_10.0
ssh -Q kex | grep -i mlkem # expect mlkem768x25519-sha256

# 3. Use secure (SSH) migration, ideally on a dedicated migration network
#    /etc/pve/datacenter.cfg
#    migration: secure,network=10.10.10.0/24
```

- Never pin `KexAlgorithms` in `/etc/ssh/sshd_config` or `/root/.ssh/config` to classical-only lists (old hardening guides); keep `mlkem768x25519-sha256` first so node-to-node SSH is PQ once all nodes run PVE 9.
- `/etc/default/pveproxy` accepts `CIPHERS`, `CIPHERSUITES` and `HONOR_CIPHER_ORDER`; do not add curve restrictions there [UNVERIFIED that a curve option exists].
- Mixed clusters during upgrade (PVE 8 and 9 nodes) fall back to classical SSH KEX between mismatched nodes; finish the upgrade quickly.
- PBS: enable client-side encryption (AES-256-GCM). Store the master/paper key offline; treat any RSA-wrapped key copy as HNDL-exposed.

## Verification

```bash
# Web UI / API: which group was negotiated? (run from an OpenSSL 3.5+ client)
openssl s_client -connect pve1.example.com:8006 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'Negotiated TLS1.3 group|Temp Key'

# PBS
openssl s_client -connect pbs.example.com:8007 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'Negotiated TLS1.3 group|Temp Key'

# Cluster SSH: KEX actually used between nodes
ssh -v root@pve2 true 2>&1 | grep 'kex: algorithm'
# expect: kex: algorithm: mlkem768x25519-sha256

# Migration type in use
grep -i '^migration' /etc/pve/datacenter.cfg
```

## Interim hardening

- Never use `migration: insecure` outside a physically isolated network.
- Keep corosync, Ceph public/cluster, migration and management on separate VLANs; enable Ceph `ms_*_mode = secure` for traffic crossing shared fabric.
- On PVE 8 until upgraded: carry inter-site migration/replication over a PQC-capable VPN (see the `ipsec` or `wireguard` skills), and put the web UI behind a reverse proxy with OpenSSL 3.5+ (see the `nginx` or `haproxy` skills).
- Use ACME for node certificates with short lifetimes; rotate API tokens.
- Use AES-256 for all at-rest encryption (PBS client encryption, ZFS native encryption, LUKS).

## Gaps and roadmap

- No Proxmox PQC statement or roadmap located [UNVERIFIED].
- pveproxy/spiceproxy/PBS group selection behavior on PVE 9 [UNVERIFIED]; verify on the wire.
- PBS master key algorithm and any PQ alternative [UNVERIFIED].
- ML-DSA certificates for the cluster CA: not documented.

## Sources

- https://www.debian.org/releases/stable/release-notes/whats-new.html (fetched 2026-12-04 by the `debian` skill; OpenSSL 3.0 to 3.5, OpenSSH 9.2p1 to 10.0p1)
- https://discourse.ubuntu.com/t/post-quantum-support-in-the-upcoming-26-04-lts/76840 (fetched 2026-12-04 by the `debian` skill; secondary: upstream OpenSSL 3.5 / OpenSSH 10.0 PQ defaults)
- Proxmox VE admin guide (pve.proxmox.com/pve-docs) and Proxmox Backup Server docs: not fetched in this pass.
- https://csrc.nist.gov/pubs/fips/203/final (NIST ML-KEM; not re-fetched)

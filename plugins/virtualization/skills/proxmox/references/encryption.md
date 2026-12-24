# Proxmox VE Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running PVE/PBS version. Crypto libraries are inherited from Debian (PVE 9 = Debian 13, PVE 8 = Debian 12).

## Storage encryption

- **Proxmox VE does not encrypt VM disks by default**; no built-in disk-encryption setting was found in the admin guide sections read. Use storage-layer encryption: ZFS native encryption or LUKS/dm-crypt under LVM-thin/directory storage, or encrypt inside the guest [UNVERIFIED as a documented PVE procedure].
- **Backups**: the Proxmox Backup Server integration supports **client-side encryption** (admin guide). Algorithm (AES-256-GCM) and the RSA master-key option are [UNVERIFIED] on pages read; see `pqc-security.md`.

## Transport encryption

- **Web UI / API** (`pveproxy`, port 8006): HTTPS with node certificates signed by the cluster CA, or ACME/Let's Encrypt certificates (ACME since PVE 5). TLS library is Debian's OpenSSL. `/etc/default/pveproxy` cipher options are described in `pqc-security.md` [UNVERIFIED there].
- **Migration**: `datacenter.cfg` `migration: type=secure|insecure`, **default `secure`**, which tunnels migration traffic over SSH. `insecure` sends it unencrypted; use only on isolated networks.
- **Storage replication**: `replication` type also defaults to `secure` (SSH tunnel).
- `migration_unsecure` is deprecated; use the `migration` property.
- **Corosync (knet)** and **Ceph messenger v2**: encryption details not stated on pages read; see `pqc-security.md` for the current (partly [UNVERIFIED]) inventory.

## Post-quantum status

- No Proxmox PQC statement located [UNVERIFIED]. PVE 9 inherits Debian 13's OpenSSL 3.5 (hybrid `X25519MLKEM768` by default upstream) and OpenSSH 10.0 (`mlkem768x25519-sha256` default), so secure migration and the web UI can negotiate hybrid ML-KEM; PVE 8 is classical for TLS.
- Details: `pqc-security.md`.

## Actions

1. Keep `migration` and `replication` at `secure` (the default); never set `insecure` across routed networks.
2. Upgrade to PVE 9 for hybrid ML-KEM on SSH and TLS.
3. Encrypt sensitive storage (ZFS native encryption or LUKS) and enable PBS client-side encryption with the key stored offline.
4. Replace self-signed node certificates with ACME or internal-CA certificates; verify 8006 with `openssl s_client -groups X25519MLKEM768:X25519`.

## Verification gaps

- PVE-documented disk encryption procedure, pveproxy TLS versions/options, corosync crypto defaults, Ceph msgr2 secure-mode default, PBS cipher and master-key algorithm: not read on vendor pages as of 2026-12-05 (admin guide too large to read fully in one fetch).

## Sources

- https://pve.proxmox.com/wiki/Manual:_datacenter.cfg (fetched 2026-12-05)
- https://pve.proxmox.com/pve-docs/pve-admin-guide.html (fetched 2026-12-05; first 100,000 characters read)
- https://pve.proxmox.com/pve-docs/chapter-pvecm.html (located via search 2026-12-05, not fetched)
- https://www.debian.org/releases/stable/release-notes/whats-new.html (base OS crypto versions; cited in `pqc-security.md`, not re-fetched)

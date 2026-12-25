# SLES High Availability Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the installed corosync/pacemaker/crmsh versions.

Read this for: which HA channels are encrypted (Corosync, csync2, QNetd, Pacemaker Remote, Hawk2, DRBD), where the shared keys live, and PQC exposure.

## Storage encryption

- The HA stack stores no encrypted data of its own. Its secrets are files on each node: `/etc/corosync/authkey` (Corosync), `/etc/csync2/key_hagroup` (csync2 PSK), `/etc/pacemaker/authkey` (Pacemaker Remote). Protect them with file permissions and node disk encryption (see the `sles` skill).
- Shared storage (SBD devices, DRBD, cluster file systems) is not encrypted by the HA stack. Use LUKS beneath DRBD/OCFS2/LVM where at-rest protection is required, and make sure every node can unlock it.

## Transport encryption

- **Corosync** (UDP 5405; `udp`/`udpu` on 15, `knet` on 16): on 15, YaST "secure authentication" uses a shared key (HMAC/SHA1 in the YaST wording) written to `/etc/corosync/authkey`. Joining nodes must copy the existing key, never generate a new one. Cipher/hash values (`crypto_cipher`, `crypto_hash`) are not covered by the YaST page [UNVERIFIED defaults].
- **csync2**: authenticates by IP address plus a pre-shared key per sync group. SUSE's YaST page does not mention TLS for csync2 [UNVERIFIED whether payload is encrypted].
- **QNetd/QDevice**: TLS with client-certificate checking, with modes off / on / required. Use `required`.
- **Hawk2** (HTTPS 7630) and **crmsh bootstrap** (SSH): inherit the SLES OpenSSL/OpenSSH and crypto-policy defaults.
- **Pacemaker Remote** (TCP 3121) uses a PSK, and **DRBD** replication payload is unencrypted unless tunnelled. Both are [UNVERIFIED] in SUSE docs this pass (see `pqc-security.md`).

## Post-quantum status

- No HA-specific PQC settings. Corosync and csync2 are symmetric/PSK, so their exposure is the distribution of the keys, not Shor.
- The SSH sessions used for `crm cluster init/join` and key copies are the real HNDL exposure. On SLES 16 the default crypto policy enables `mlkem768x25519-sha256` for SSH (SLES 16.0 release notes). On SLES 15 the hybrid is NTRU Prime at best.
- Hawk2/QNetd TLS gets hybrid ML-KEM only from the SLES 16 OpenSSL stack. Detail: `references/pqc-security.md`.

## Actions

1. Enable Corosync secure authentication with strong `crypto_cipher`/`crypto_hash` values, and never `none`. Copy `authkey` only over SSH on a management network.
2. Set QDevice TLS to `required`, and put csync2/DRBD on a dedicated replication network or IPsec/WireGuard tunnel.
3. Rotate `authkey` and csync2 keys after node rebuilds or suspected exposure.
4. Run new clusters on SLES 16 so bootstrap SSH and Hawk2 use hybrid PQ key exchange.

## Verification gaps

- The SLE HA 15 SP7 YaST page does not give Corosync cipher/hash defaults, Pacemaker Remote TLS details, or the Hawk2 certificate setup.
- No SUSE statement on encrypting DRBD replication was fetched.

## Sources

- https://documentation.suse.com/sle-ha/15-SP7/html/SLE-HA-all/cha-ha-ycluster.html (fetched 2026-12-05)
- https://documentation.suse.com/releasenotes/sles/html/releasenotes_sles_16.0/ (fetched 2026-12-05; SSH PQ KEX in default crypto policy)
- https://www.suse.com/c/suse-state-of-and-strategy-for-post-quantum-cryptography-at-the-end-of-2025 (fetched 2026-12-04, not re-fetched)

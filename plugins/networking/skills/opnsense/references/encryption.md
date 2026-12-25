# OPNsense Encryption and Post-Quantum Status

> Baseline from vendor documentation (26.7 release notes through 26.7.11, checked 2026-12-25). Documentation baseline, not a runtime audit: verify against the running release.

## Storage encryption

- State lives in `/conf/config.xml` (this skill's `architecture.md`), which carries tunnel secrets and certificate keys [UNVERIFIED in vendor docs], plus logs on the local disk. Disk encryption and config-at-rest encryption are not stated in the 26.7 release notes.
- Backups: 26.7.9 added a dropdown field type for backup providers and 26.7.10 refuses backup-provider changes by read-only users; encryption of backup files is not stated in the notes read.
- Built-in CA (System > Trust): keys generated with the system OpenSSL; no PQ key types documented.

## Transport encryption

- Base: 26.7 (2026-07-15) moved to FreeBSD 15.1, OpenSSL 3.5 (from 3.0), OpenVPN 2.7, PHP 8.5, Python 3.13. Current patch levels: OpenSSL 3.5.10, OpenVPN 2.7.10 (26.7.10 patch 2), OpenSSH 10.6p2 (26.7.9).
- OpenSSL 3.5 forcefully rejects DTLSv1.1: migrate such peers to DTLSv1.2 (26.7.1).
- Web GUI and REST API: lighttpd 1.4.85 on the system OpenSSL; web GUI KTLS disabled "for the time being" (26.7.1). No TLS group setting documented.
- IPsec: strongSwan 6.2.0 (26.7.11; 6.1.0 arrived in 26.7.4); IKEv1 deprecation made more visible in 26.7.8.
- OpenVPN: OpenSSL 3.5 TLS; `tls-crypt`/`tls-crypt-v2` add a symmetric wrapper.
- WireGuard: kernel Noise IK (X25519); optional per-peer pre-shared key.
- SSH: OpenSSH from the base system.

## Post-quantum status

- IPsec: 26.7.4 "added some hybrid post-quantum variants as additional key exchange"; the GUI offers "a small recommended set of post-quantum key exchanges" (introduced with strongSwan 6.1.0, RFC 9370 `ke1_` style).
- OpenVPN, GUI: OpenSSL 3.5 includes `X25519MLKEM768` in its default groups, so TLS 1.3 peers on OpenSSL 3.5+ can negotiate it.
- SSH: OpenSSH 10.x defaults to `mlkem768x25519-sha256`. Experimental `mldsa44-ed25519` host keys arrived in 26.7.3 and were removed in 26.7.8 (OpenSSH 10.6 rejects keys made with 10.5).
- WireGuard: no ML-KEM; use per-peer PSKs. Read `pqc-security.md` for configuration and verification.

## Actions

1. Upgrade to 26.7.4 or later before planning PQ IPsec; earlier releases run OpenSSL 3.0 and older strongSwan.
2. Select a hybrid PQ additional key exchange on IPsec connections whose peers support RFC 9370, keeping a classical group first.
3. Remove any experimental ML-DSA SSH host keys left from 26.7.3-26.7.7 and re-pin clients.
4. Set unique WireGuard PSKs and OpenVPN `tls-crypt-v2`; move DTLSv1.1 peers to DTLSv1.2.
5. Restrict GUI/API/SSH to a management network and protect `config.xml` backups as secrets.

## Verification gaps

- Exact GUI names of the PQ proposals, config/backup encryption and lighttpd TLS group settings are not stated in the release notes read (2026-12-05).

## Sources

- https://docs.opnsense.org/releases/CE_26.7.html (checked 2026-12-25)
- https://docs.opnsense.org/releases/CE_26.1.html (located via search 2026-12-05, not fetched)
- https://docs.strongswan.org/docs/latest/config/proposals.html (fetched 2026-12-04, strongSwan runtime; see `pqc-security.md`)

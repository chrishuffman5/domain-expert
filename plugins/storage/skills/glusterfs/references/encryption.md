# GlusterFS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **None natively.** The Gluster SSL guide covers data in transit only; bricks store plaintext. Encrypt underneath the bricks with dm-crypt/LUKS2 (AES-256-XTS, `--key-size 512`) or SEDs.
- Key management is therefore the host's: LUKS keyslots (passphrase, TPM, or Clevis/Tang network unlock). GlusterFS has no KMS or KMIP integration.
- `/var/lib/glusterd` (volume configs, peer state) and brick xattrs are plaintext on disk. Put them on encrypted volumes too.
- TLS private keys live in `/etc/ssl/glusterfs.key` (certmonger examples use `/etc/ssl/gluster.key`). Restrict permissions to root.

## Transport encryption

- **I/O path (client to brick, NFS-Ganesha/Samba to brick):** TLS only when both `client.ssl on` and `server.ssl on` are set. **Plaintext by default.** Mutual certificate authentication is always performed; mixed TLS/non-TLS connections are rejected.
- **Management path (glusterd):** TLS only on hosts where `/var/lib/glusterd/secure-access` exists (restart glusterd after creating it). `transport.socket.ssl-cert-depth` in that file sets accepted chain depth.
- Certificates: `/etc/ssl/glusterfs.pem` (own cert), `.key`, `.ca` (CA bundle of peers). `ssl.certificate-depth` defaults to 0 (self-signed only); raise it for intermediate CAs. `auth.ssl-allow` authorizes peer certificate CNs per volume.
- Ciphers: default list is based on `HIGH:!SSLv2` with CBC modes excluded; override with `ssl.cipher-list`. TLS versions are not stated in the guide; they follow the system OpenSSL.
- Key exchange: `ssl.ec-curve` (default `prime256v1`) is set through `SSL_CTX_set_tmp_ecdh()`, which pins a single classical curve (source-verified; see `pqc-security.md`).
- **Not covered by Gluster TLS:** NFS and SMB client connections to the gateways (use NFS `krb5p` or SMB 3 encryption on Ganesha/Samba), and geo-replication, which runs over SSH and inherits OpenSSH.
- Clocks must be synchronized on every node, or certificate validation fails.

## Post-quantum status

- No Gluster PQC support or roadmap. I/O and management TLS negotiate classical P-256 ECDHE even on OpenSSL 3.5 with a PQ crypto policy, because of the single-curve pin (a source fact; the docs do not mention curves).
- Geo-replication follows OpenSSH (10.0+ defaults to `mlkem768x25519-sha256`).
- At-rest LUKS AES-256 is symmetric and not Shor-exposed. Full inventory and verification: `pqc-security.md`.

## Actions

1. Enable `client.ssl`/`server.ssl` and management `secure-access` on every volume and node. Plaintext fabric is exposed today.
2. Put LUKS2 AES-256-XTS under every brick and under `/var/lib/glusterd`.
3. Replace self-signed certs with CA-issued, short-lived ones; set `ssl.certificate-depth` accordingly.
4. Wrap brick and management traffic in PQ-capable IPsec where PQ key exchange is required; the curve pin blocks hybrid groups.
5. Run geo-replication nodes on OpenSSH 10.0+.

## Verification gaps

- TLS protocol versions and `ssl.ec-curve`/`ssl.dh-param` are not documented in the Gluster SSL guide (2026-12-05); they come from source only.
- No Gluster documentation of at-rest encryption was found; the LUKS guidance is general Linux practice, not a Gluster statement.

## Sources

- Gluster docs, Setting up SSL/TLS: https://docs.gluster.org/en/latest/Administrator-Guide/SSL/ (fetched 2026-12-05)
- Gluster source, `socket.c` (`DEFAULT_EC_CURVE`, `SSL_CTX_set_tmp_ecdh`): https://github.com/gluster/glusterfs/blob/devel/rpc/rpc-transport/socket/src/socket.c (checked 2026-12-05 by the PQC pass, not refetched)
- OpenSSL 3.5 `s3_lib.c` (tmp_ecdh replaces group list): https://github.com/openssl/openssl/blob/openssl-3.5/ssl/s3_lib.c (checked 2026-12-05 by the PQC pass, not refetched)
- OpenSSH release notes: https://www.openssh.com/releasenotes.html (not fetched; sibling verification)

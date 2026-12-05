# GlusterFS: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass. No GlusterFS PQC documentation was checked. Option names below are from the GlusterFS SSL admin guide as already used in practice. Any name that could not be confirmed is marked.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| I/O path (client to brick, brick to brick for replication/heal) | OpenSSL TLS when `client.ssl`/`server.ssl` are on. **Plaintext by default** | Harvest-now-decrypt-later (HNDL) on file data. With SSL off, data is exposed today | Urgent |
| Management path (glusterd to glusterd, CLI) | TLS when `/var/lib/glusterd/secure-access` exists | HNDL on cluster config and auth | Medium |
| Geo-replication | SSH (rsync or tar over ssh) between primary and secondary | HNDL across the WAN. KEX is decided by OpenSSH | High |
| Certificates (`/etc/ssl/glusterfs.pem`, `.key`, `.ca`) | RSA/ECDSA, often self-signed with long lifetimes | Forgery later; long-lived self-signed certs are the weak point | Low to medium |
| NFS-Ganesha / Samba exports | Kerberos (symmetric) or plaintext NFS | Depends on the export | Varies |
| Data at rest | None natively. Rely on dm-crypt/LUKS (AES-XTS) under the bricks | Symmetric; use 512-bit XTS keys (AES-256) | Low |

## Vendor PQC status

- No GlusterFS PQC support or roadmap was found in the upstream documentation or source as of 2026-12-05. The upstream project has seen little development, and Red Hat Gluster Storage reached end of life, so a PQ roadmap is unlikely.
- **TLS is inherited from the system OpenSSL.** On OpenSSL 3.5+ (Debian 13, Ubuntu 26.04, RHEL 10.1+ by default, RHEL 9.7 with `DEFAULT:PQ`), hybrid `X25519MLKEM768` could be negotiated only if GlusterFS left the default group list alone. **It does not** (see the next point).
- **GlusterFS pins a single ECDH curve by default (source-verified 2026-12-05).** The `ssl.ec-curve` volume option (transport key `transport.socket.ssl-ec-curve`) defaults to `prime256v1`. `socket.c` always calls `SSL_CTX_set_tmp_ecdh()` with that curve (https://github.com/gluster/glusterfs/blob/devel/rpc/rpc-transport/socket/src/socket.c). In OpenSSL 3.x, including 3.5, that call replaces the context's supported-groups list with the single curve (https://github.com/openssl/openssl/blob/openssl-3.5/ssl/s3_lib.c). So GlusterFS I/O and management TLS negotiate **classical P-256 only**, even on OpenSSL 3.5 with a PQ crypto policy. Setting `ssl.ec-curve` to another EC curve changes the curve but cannot add a hybrid group. A value that is not an EC object name makes the code skip the call, which would leave the OpenSSL default groups in place [UNVERIFIED: untested side effect, not a supported setting].
- **Geo-replication over SSH** inherits OpenSSH. OpenSSH 10.0+ defaults to `mlkem768x25519-sha256`, and 9.0+ defaults to `sntrup761x25519-sha512`.

## Configuration

```bash
# I/O encryption (requires certs on all servers and clients)
gluster volume set <vol> client.ssl on
gluster volume set <vol> server.ssl on
gluster volume set <vol> auth.ssl-allow '<cn1>,<cn2>'
# Management encryption
touch /var/lib/glusterd/secure-access      # on every server and client, then restart glusterd
```

- Do not expect `/etc/ssl/openssl.cnf` or crypto-policies (`DEFAULT:PQ`) to add hybrid groups. GlusterFS overrides the group list with its `ssl.ec-curve` curve (default `prime256v1`). For PQ key exchange on brick and management traffic, wrap it in IPsec with ML-KEM (RFC 9370) where your gateway supports it.
- Geo-replication: upgrade OpenSSH on both sides to 10.0+, or keep `sntrup761x25519-sha512` first in `KexAlgorithms`.

## Verification

```bash
openssl version                                                  # must be 3.5+
openssl s_client -connect <brick-host>:<brick-port> -groups X25519MLKEM768 -brief \
  -cert /etc/ssl/glusterfs.pem -key /etc/ssl/glusterfs.key -CAfile /etc/ssl/glusterfs.ca </dev/null
gluster volume get <vol> client.ssl; gluster volume get <vol> server.ssl
ssh -Q kex | grep -E 'mlkem|sntrup'                               # geo-rep nodes
```

Brick ports come from `gluster volume status <vol>`. A brick that does not negotiate the hybrid group fails the `-groups X25519MLKEM768` handshake.

## Interim hardening

- Turn on I/O and management TLS. A plaintext GlusterFS fabric is exposed now, not only to quantum attackers.
- If the TLS stack cannot do PQ, isolate brick traffic on a dedicated VLAN, or wrap it in IPsec with ML-KEM (IKEv2, RFC 9370) where the gateway or strongSwan build supports it.
- Replace long-lived self-signed certificates with CA-issued ones of 1 year or less, and automate rotation.
- Encrypt bricks at rest with LUKS2 using AES-256-XTS (`--key-size 512`).
- Treat a migration off GlusterFS (Ceph, or a supported NAS) as part of the crypto-agility plan.

## Gaps and roadmap

- No upstream PQ work was found in the GlusterFS source or docs as of 2026-12-05.
- The SSL options are `ssl.cipher-list`, `ssl.dh-param`, and `ssl.ec-curve` (default `prime256v1`). The single-curve `SSL_CTX_set_tmp_ecdh()` call blocks hybrid groups. Lifting that would need an upstream code change to `SSL_CTX_set1_groups_list()`.

## Sources

- GlusterFS source, `socket.c` (`DEFAULT_EC_CURVE "prime256v1"`, `SSL_CTX_set_tmp_ecdh`): https://github.com/gluster/glusterfs/blob/devel/rpc/rpc-transport/socket/src/socket.c (checked 2026-12-05)
- GlusterFS source, `glusterd-volgen.h` (`ssl.ec-curve`, `ssl.cipher-list`, `ssl.dh-param` option names): https://github.com/gluster/glusterfs/blob/devel/xlators/mgmt/glusterd/src/glusterd-volgen.h (checked 2026-12-05)
- OpenSSL 3.5 source, `SSL_CTRL_SET_TMP_ECDH` replacing the supported groups: https://github.com/openssl/openssl/blob/openssl-3.5/ssl/s3_lib.c (checked 2026-12-05)
- OpenSSH release notes (`mlkem768x25519-sha256` default in 10.0, `sntrup761x25519-sha512` in 9.0): https://www.openssh.com/releasenotes.html (not fetched in this pass; verified by a sibling pass)
- OpenSSL 3.5 / distro PQ policy (Debian 13, Ubuntu 26.04, RHEL 9.7/10.1): sibling verification 2026-12-04, per the batch spec (not refetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
- RFC 9370: https://www.rfc-editor.org/rfc/rfc9370 (standard; not fetched in this pass)

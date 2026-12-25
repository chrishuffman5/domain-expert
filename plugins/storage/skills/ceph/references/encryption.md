# Ceph Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running release (Squid 19.2 / Tentacle 20.2 / Umbrella 21.2).

## Storage encryption

- **OSD at rest: off by default.** Enable per OSD at creation with `ceph-volume lvm ... --dmcrypt` (dm-crypt/LUKS on top of LVM). The dm-crypt secret is passed to the monitors in JSON; complementary-device keys live in the OSD's LVM metadata. LUKS version, cipher and key size are not stated in the ceph-volume docs.
- **RGW server-side encryption** (requests must be HTTPS):
  - SSE-C: client-supplied key per request. Block it on new buckets with `rgw_s3_block_sse_c_by_default` (default `false`); set it the same on all daemons and multisite zones.
  - SSE-KMS: keys fetched from **Barbican, HashiCorp Vault or KMIP**; a KMS secret cache sits in the kernel keyring.
  - SSE-S3: Ceph creates and deletes the keys itself and stores them in Vault (Vault only).
  - Cipher: `rgw crypt sse algorithm` = **AES-256-CBC (default, no integrity)** or **AES-256-GCM (recommended, authenticated, 4 KB chunks with 16-byte tags; needs 20.2.5+ or 21.2+)**. Applies to new writes only; keep CBC until every RGW supports GCM, then re-encrypt by self-copy.
  - Bucket default encryption via PutBucketEncryption.
  - Never use `rgw crypt default encryption key` outside testing: the key sits in the config file and must be treated as compromised.
- RBD and CephFS data at rest rely on OSD dm-crypt (or client-side encryption above Ceph).

## Transport encryption

- **msgr2** (`ms_cluster_mode`, `ms_service_mode`, `ms_client_mode`, plus `ms_mon_*` variants): `crc` or `secure`. `secure` encrypts with **AES-128-GCM** keyed from cephx shared secrets; there is no AES-256 option for msgr2. Do not rely on the defaults; set `secure` explicitly on untrusted networks and check with `ceph config dump`.
- **CephX key type:** legacy `aes` keys are exposed to CVE-2025-30156 (authentication bypass). Upgrade to 19.2.6+, 20.2.4+, or 21.2+ and rotate to `aes256k` (AES-256-CTS-HMAC-SHA384-192); see `versions/21.2.md`.
- **RGW (beast)**: TLS via the linked OpenSSL. Behind a TLS-terminating proxy set `rgw trust forwarded https`. Multisite sync, Dashboard, mgmt-gateway, Prometheus and KMS links are TLS from the same OpenSSL.
- **cephadm**: SSH to hosts (host OpenSSH decides KEX).
- CephFS NFS (Ganesha, Kerberos) and SMB (Samba) carry their own session encryption.

## Post-quantum status

- No Ceph PQC statement or roadmap. msgr2/cephx are symmetric (no Shor exposure) but AES-128 misses CNSA 2.0's AES-256.
- RGW/multisite/Dashboard/KMS TLS inherit PQ from OpenSSL (3.5+ default `X25519MLKEM768`); container OpenSSL version unverified.
- RGW SSE and OSD dm-crypt are AES-256 / symmetric: not quantum-vulnerable.
- Details and verification: `pqc-security.md`.

## Actions

1. Set all `ms_*_mode` options to `secure` and protect/rotate keyrings (`ceph auth rotate --key-type=aes256k`).
2. Set `rgw crypt sse algorithm` to AES-256-GCM once all gateways support it; re-encrypt old CBC objects.
3. Use SSE-KMS or SSE-S3 with Vault/KMIP over TLS; set `rgw_s3_block_sse_c_by_default = true` everywhere.
4. Create new OSDs with `--dmcrypt` where physical media can leave your control.
5. Check RGW container OpenSSL (3.5+) or front RGW with a PQ-capable ingress.

## Verification gaps

- dm-crypt LUKS version, cipher and key size not stated in ceph-volume docs (2026-12-05).
- Upstream container OpenSSL version and cephadm SSH client KEX support not checked.

## Sources

- https://docs.ceph.com/en/latest/security/CVE-2025-30156/
- https://docs.ceph.com/en/latest/radosgw/encryption/ (fetched 2026-12-05)
- https://docs.ceph.com/en/latest/ceph-volume/lvm/encryption/ (fetched 2026-12-05)
- https://docs.ceph.com/en/latest/dev/msgr2/ (fetched 2026-12-05 by the PQC pass)
- https://github.com/ceph/ceph/blob/main/src/msg/async/crypto_onwire.cc (checked 2026-12-05 by the PQC pass)
- https://github.com/ceph/ceph/blob/main/src/mon/MonCommands.h (checked 2026-12-05 by the PQC pass)

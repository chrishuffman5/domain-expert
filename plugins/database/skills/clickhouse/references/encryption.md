# ClickHouse Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- `encrypted` disk type wrapping another disk. **AES_128_CTR is the default**; AES_192_CTR and AES_256_CTR available. Always set AES_256_CTR.
- Disk keys live in server config. Keep them in a separate, permission-restricted config file (or `key_hex` from env/ZooKeeper) rather than `config.xml`.
- CTR has no integrity protection.
- ClickHouse Cloud: provider default encryption plus optional TDE (AES_256_CTR) where a customer KMS key (AWS, GCP, Azure) wraps the data key. Cloud TDE is Enterprise and creation-time only.

```xml
<storage_configuration><disks>
  <disk_s3_encrypted>
    <type>encrypted</type>
    <disk>disk_s3</disk>
    <path>encrypted/</path>
    <algorithm>AES_256_CTR</algorithm>
    <key_hex from_env="CH_DISK_KEY"/>
  </disk_s3_encrypted>
</disks></storage_configuration>
```

## Transport encryption

- OpenSSL config block. Secure ports: 8443 (HTTPS), 9440 (native TLS), 9010 (interserver HTTPS), 9281 (Keeper).
- Minimum version not stated; examples disable SSLv2 and SSLv3. Set `<disableProtocols>sslv2,sslv3,tlsv1,tlsv1_1</disableProtocols>` and close the plaintext ports (8123, 9000, 9009).

## Post-quantum status

- No vendor statement found. OpenSSL-based: hybrid key exchange depends on an OpenSSL 3.5+ build.

## Actions

1. Use AES_256_CTR for encrypted disks.
2. Disable plaintext ports and TLS below 1.2, including interserver and Keeper.

## Sources

- https://clickhouse.com/docs/operations/storing-data
- https://clickhouse.com/docs/guides/sre/configuring-ssl
- https://clickhouse.com/docs/cloud/security/cmek

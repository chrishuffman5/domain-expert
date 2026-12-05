# MariaDB Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- TDE through key-management plugins: File Key Management, HashiCorp Vault, AWS KMS. Keys are symmetric.
- Cipher: AES_CBC default; AES_CTR optional (File Key Management only). 256-bit keys in documentation examples.
- Covers InnoDB, Aria, binary and relay logs, temporary files. Does **not** cover `.frm` metadata or the error, general and slow logs.
- Galera GCache encryption is Enterprise only.

## Transport encryption

- Default protocols TLS 1.2 and 1.3 (since 10.6.16, 10.11.6, 11.0.4).
- TLS library depends on the build: OpenSSL, wolfSSL, GnuTLS or Schannel. Check with `SHOW GLOBAL VARIABLES LIKE 'version_ssl_library';`.
- **Automatic TLS is on by default from 11.4** (server generates a certificate when none is configured).

## Post-quantum status

- MariaDB documentation read is silent on PQC.
- AWS lists RDS for MariaDB 12.3.3+ as PQ-capable (opt-in).
- Self-managed: hybrid key exchange is only possible on OpenSSL 3.5+ builds; wolfSSL/GnuTLS/Schannel builds follow their own library.

## Actions

1. Encrypt Aria, binlogs and temp files too (`aria_encrypt_tables`, `encrypt_binlog`, `encrypt_tmp_files`), not only InnoDB.
2. Ship logs that may hold query text (general, slow, error) to encrypted storage; TDE skips them.
3. Confirm the TLS library before planning PQC.

## Sources

- https://mariadb.com/docs/server/security/encryption/data-at-rest-encryption/data-at-rest-encryption-tde-fundamentals
- https://mariadb.com/docs/server/security/encryption/data-in-transit-encryption/ssltls-system-variables
- https://mariadb.com/docs/server/security/encryption
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/

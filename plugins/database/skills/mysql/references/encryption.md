# MySQL Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- InnoDB data-at-rest encryption: a keyring **master key** encrypts per-tablespace keys. AES; ECB wraps tablespace keys, CBC encrypts data. Key size not stated on the page read (9.7 manual).
- **Redo and undo log encryption are off by default.** Turn them on (`innodb_redo_log_encrypt`, `innodb_undo_log_encrypt`) or the logs hold plaintext.
- Keyrings: file keyring in all editions; KMIP, AWS KMS and HashiCorp Vault keyrings are Enterprise.
- Binary logs: `binlog_encryption=ON` separately.

## Transport encryption

- TLS 1.2 and 1.3 only. OpenSSL. Controls: `tls_version`, `tls_ciphersuites`, per-channel settings (admin, Group Replication).
- Require TLS for accounts with `REQUIRE SSL` / `require_secure_transport=ON`.

## Post-quantum status

- **Documented in the 26.7 manual.** With OpenSSL 3.5+, post-quantum groups are preferred by default with classical fallback. `force_pqc` (off by default) refuses classical-only handshakes. ML-DSA handshake signatures are advertise-only.
- Verify what a session negotiated:

```sql
SHOW SESSION STATUS LIKE 'Tls_key_exchange_algorithm';
SHOW SESSION STATUS LIKE 'Ssl_version';
```

- 8.0, 8.4 and 9.x: no PQC statement in docs read. The plugin's version files cover 8.0, 8.4 and 9.x; 26.x is newer than this skill's version coverage.

## Actions

1. Plan 26.x on an OpenSSL 3.5+ build to get hybrid key exchange; check `Tls_key_exchange_algorithm` after upgrade.
2. Enable redo, undo and binlog encryption alongside tablespace encryption.
3. Use a KMS/KMIP keyring in production; a file keyring on the same disk protects little.

## Verification gaps

- AES key size for InnoDB encryption not stated on the page read.

## Sources

- https://dev.mysql.com/doc/refman/en/innodb-data-encryption.html
- https://dev.mysql.com/doc/refman/en/encrypted-connection-protocols-ciphers.html
- https://dev.mysql.com/doc/refman/en/post-quantum-crytpography-ssl.html

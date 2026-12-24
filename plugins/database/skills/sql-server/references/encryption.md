# SQL Server Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

**TDE**
- Algorithms: AES_128, AES_192, AES_256. TRIPLE_DES_3KEY is deprecated since 2016; never use it for new work.
- The database encryption key (DEK) is protected by a **server certificate** in `master`, or an **asymmetric key in an EKM provider** (private key up to 3072 bits).
- Covers data files, log, `tempdb`, and backups. Does **not** cover FILESTREAM data or system databases.
- Always back up the TDE certificate and private key separately; a TDE backup cannot be restored without them.

**Always Encrypted**
- Data: AES-256-CBC with HMAC-SHA-256.
- Column encryption keys are wrapped with **RSA-OAEP** by the column master key (Windows cert store, Azure Key Vault, or HSM).

```sql
-- Inventory TDE state and protectors
SELECT d.name, k.encryption_state, k.key_algorithm, k.key_length,
       k.encryptor_type, c.name AS cert_name, c.expiry_date
FROM sys.dm_database_encryption_keys k
JOIN sys.databases d ON d.database_id = k.database_id
LEFT JOIN master.sys.certificates c ON c.thumbprint = k.encryptor_thumbprint;
```

## Transport encryption

- TLS 1.2; **TLS 1.3 on 2022+ with TDS 8.0** (`Encrypt=Strict` in the connection string).
- SQL Server 2025 extends TLS 1.3 to SQL Agent, availability groups, replication, linked servers and log shipping.
- TLS 1.2 is still needed for setup and some satellite services: do not disable it at the OS level without testing those.

## Post-quantum status

- No Microsoft documentation states that SQL Server negotiates post-quantum or hybrid key exchange. Windows has hybrid groups in its TLS stack, but that is not a SQL Server statement.
- **Highest storage-path exposure in this plugin:** TDE certificates/EKM keys and Always Encrypted column master keys are RSA (asymmetric). A stolen backup plus its wrapped key is a harvest-now-decrypt-later target. No PQ replacement is documented yet.

## Actions

1. Inventory every TDE certificate, EKM key and column master key (algorithm, key length, expiry, where backups live).
2. Use AES_256 for TDE DEKs; re-key any AES_128 or 3DES databases.
3. Move clients to TDS 8.0 / `Encrypt=Strict` on 2022+.
4. Keep certificate backups off the same media as database backups.

## Verification gaps

- Schannel as the TLS stack is general knowledge, not stated on the page read.

## Sources

- https://learn.microsoft.com/en-us/sql/relational-databases/security/encryption/transparent-data-encryption
- https://learn.microsoft.com/en-us/sql/t-sql/statements/create-database-encryption-key-transact-sql
- https://learn.microsoft.com/en-us/sql/relational-databases/security/encryption/always-encrypted-cryptography
- https://learn.microsoft.com/en-us/sql/relational-databases/security/networking/tls-1-3

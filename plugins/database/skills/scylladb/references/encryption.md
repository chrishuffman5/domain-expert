# ScyllaDB Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Native encryption at rest (docs read: 2026.4): SSTables per table, commit logs, hints, some system tables.
- Ciphers: AES/CBC/PKCS5Padding with **128-bit default** (192 and 256 available); AES/ECB; Blowfish/CBC. **Always set 256-bit AES/CBC explicitly; never use ECB or Blowfish.**
- Key providers: local file (default), KMIP, AWS KMS, GCP KMS, Azure Key Vault. Prefer a KMS/KMIP provider over a local key file.

```cql
ALTER TABLE ks.t WITH scylla_encryption_options = {
  'cipher_algorithm': 'AES/CBC/PKCS5Padding',
  'secret_key_strength': 256,
  'key_provider': 'KmsKeyProviderFactory', 'kms_host': 'my-kms'
};
```

## Transport encryption

- TLS 1.2 and 1.3 named. `priority_string` in GnuTLS syntax; PEM certificates.
- **Client encryption is disabled by default** (`client_encryption_options.enabled: false`). Enable client and internode encryption.

## Post-quantum status

- No vendor statement found. ScyllaDB is C++ (not JVM); its PQ path depends on the TLS library (GnuTLS-style configuration, see gaps).

## Actions

1. Raise encryption at rest to 256-bit keys.
2. Enable client-to-node and node-to-node TLS.

## Verification gaps

- TLS library not confirmed: the page uses GnuTLS syntax and also references OpenSSL. This skill's version files cover 2025.1, 2026.1, 2026.3, and 2026.4.

## Sources

- https://docs.scylladb.com/manual/stable/operating-scylla/security/encryption-at-rest.html
- https://docs.scylladb.com/manual/stable/operating-scylla/security/client-node-encryption.html

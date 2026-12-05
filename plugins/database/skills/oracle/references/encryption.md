# Oracle Database Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- TDE, column and tablespace. Algorithms: AES (default AES256), ARIA, 3DES168. GOST and SEED removed.
- A master key in the keystore encrypts table and tablespace keys (symmetric hierarchy).
- Keystores: TDE wallet (PKCS#12), Oracle Key Vault, OCI Vault.
- **TDE PKI keys are desupported in 23ai.** Migrate any PKI-based master keys before upgrading.

## Transport encryption

- 26ai: TLS 1.2 and 1.3, **1.3 default**. Controls in `sqlnet.ora`: `TLS_VERSION`, `TLS_CIPHER_SUITES`; default suite TLS_AES_256_GCM_SHA384.
- Oracle Native Network Encryption is a separate, non-TLS option; prefer TLS for new work.

## Post-quantum status

- **Documented for 26ai.** ML-KEM and ML-DSA on TLS 1.3. `TLS_KEY_EXCHANGE_GROUPS` defaults to `hybrid`.

```ini
# sqlnet.ora (26ai) -- defaults shown explicitly
TLS_VERSION = TLSv1.3
TLS_KEY_EXCHANGE_GROUPS = hybrid
```

- 19c: TLS 1.3 and PQ key exchange appear on Oracle's cryptographic roadmap for a future release update (seen in an oracle.com search result, not fetched). Treat 19c as classical-only until a release update says otherwise.

## Actions

1. On 26ai, keep the hybrid default; confirm both ends are 26ai clients/servers or the handshake falls back.
2. Retire 3DES168 tablespaces and PKI-based TDE keys.
3. Put the keystore in Oracle Key Vault or OCI Vault rather than a local wallet beside the datafiles.

## Sources

- https://docs.oracle.com/en/database/oracle/oracle-database/23/asoag/introduction-to-transparent-data-encryption.html
- https://docs.oracle.com/en/database/oracle/oracle-database/23/dbseg/configuring-transport-layer-security-encryption.html

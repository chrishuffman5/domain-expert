# Couchbase Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Native encryption at rest, **Enterprise only** (8.0).
- Data keys are encrypted by key-encryption keys. KEK sources: Couchbase secret management (master password), AWS KMS, KMIP.
- Bucket data encrypted per bucket; configuration, logs and audit optional.
- **The master password is empty until set.** Always set it (or use KMS/KMIP) before relying on secret management.
- Cipher not stated on the pages read.

## Transport encryption

- Minimum TLS 1.2 by default, or 1.3. TLS 1.0 and 1.1 removed since 7.6.
- Per-service cipher lists.
- Node-to-node encryption levels: `control`, `all`, `strict`. Use `strict` (also blocks non-TLS client ports) unless a legacy client forces `all`.

```bash
couchbase-cli setting-security -c localhost -u Administrator -p '***' \
  --set --tls-min-version tlsv1.3
# node-to-node --enable fails while auto-failover is on: disable it, then re-enable afterwards
couchbase-cli node-to-node-encryption -c localhost -u Administrator -p '***' --enable
couchbase-cli setting-security -c localhost -u Administrator -p '***' \
  --set --cluster-encryption-level strict
```

## Post-quantum status

- No vendor statement found.

## Actions

1. Set TLS minimum to 1.3 where SDKs allow; use `strict` cluster encryption.
2. Enable encryption at rest for config, logs and audit, not only buckets.
3. Back KEKs with AWS KMS or KMIP rather than the master password alone.

## Verification gaps

- At-rest cipher not stated.

## Sources

- https://docs.couchbase.com/server/current/learn/security/native-encryption-at-rest-overview.html
- https://docs.couchbase.com/server/current/learn/security/on-the-wire-security.html

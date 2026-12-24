# Redis Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- **None in the docs read.** RDB and AOF files are plaintext. Use file-system or volume encryption.
- Redis Software (Enterprise) recommends Linux file-system encryption; private keys can be PEM-encrypted.

## Transport encryption

- TLS since Redis 6, OpenSSL, **compile-time option** (`BUILD_TLS=yes`). TLS versions not stated on the page read.
- Mutual TLS is on by default once TLS is enabled (`tls-auth-clients yes`).
- Cover replication and cluster bus too: `tls-replication yes`, `tls-cluster yes`.
- `tls-groups` (8.12+) sets key-exchange groups.

```conf
port 0
tls-port 6379
tls-cert-file /etc/redis/tls/redis.crt
tls-key-file  /etc/redis/tls/redis.key
tls-ca-cert-file /etc/redis/tls/ca.crt
tls-protocols "TLSv1.3"
tls-replication yes
tls-cluster yes
# 8.12+, OpenSSL 3.5+ build:
tls-groups X25519MLKEM768:X25519
```

## Post-quantum status

- Not documented. `tls-groups` (8.12+) on an OpenSSL 3.5+ build is the control point for hybrid key exchange. This skill's version files cover up to 8.0.

## Actions

1. Disable the plaintext port (`port 0`) once clients use TLS.
2. Encrypt the volume holding RDB/AOF and any backup copies.
3. On 8.12+, set `tls-groups` with a hybrid group first.

## Sources

- https://redis.io/docs/latest/operate/oss_and_stack/management/security/encryption/
- https://redis.io/docs/latest/operate/rs/security/encryption/

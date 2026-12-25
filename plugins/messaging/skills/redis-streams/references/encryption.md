# Redis Streams Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Engine-level detail (Redis Software, full TLS config): the `redis` skill in the database plugin, `references/encryption.md`.

## Storage encryption

- Streams are ordinary Redis keys: they persist in RDB snapshots and the AOF, which Redis does not encrypt (database `redis` skill, redis.io). Encrypt the volume holding RDB/AOF and every backup copy.
- Retained streams (no `MAXLEN`/`MINID` trimming) keep message history on disk indefinitely; trim to limit what an at-rest compromise exposes.
- Managed services (ElastiCache, Azure Managed Redis, Memorystore) have their own at-rest options: check that cloud vendor's docs.

## Transport encryption

- TLS is a compile-time option (`make BUILD_TLS=yes`, OpenSSL, Redis 6+). Enable with `tls-port` and set `port 0` to drop plaintext.
- Mutual TLS is the default once TLS is on (`tls-auth-clients no` disables client certs).
- Replication and cluster bus need their own switches: `tls-replication yes`, `tls-cluster yes`. Consumers on replicas read over those links.
- TLS protocol versions, ciphers and cipher suites are set in the self-documented `redis.conf`; the TLS page does not state the default versions.
- `tls-groups` (Redis 8.12+) sets key-exchange groups in preference order, changeable with `CONFIG SET`; empty restores the OpenSSL default. `redis-cli --tls-groups` sets the client side.

## Post-quantum status

- Redis documents no PQC feature. On an OpenSSL 3.5+ build, OpenSSL's default already offers hybrid `X25519MLKEM768` in TLS 1.3; on 8.12+ an explicit `tls-groups` list must include it or it is removed.
- Stream consumers' client libraries negotiate with their own TLS stacks (Go 1.24+ with `go.mod` `go` >= 1.24, OpenSSL 3.5+, JDK 27+ or 25.0.5+).

## Actions

1. Run TLS everywhere: `tls-port`, `port 0`, `tls-replication yes`, `tls-cluster yes`.
2. Build or install Redis against OpenSSL 3.5+; on 8.12+ set `tls-groups X25519MLKEM768:X25519`.
3. Encrypt RDB/AOF volumes and backups; trim streams to the retention you need.
4. Test endpoints: `openssl s_client -connect host:6379 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- Default TLS protocol versions not stated on the TLS page as of 2026-12-05.
- No Redis statement on PQC as of 2026-12-05.

## Sources

- https://redis.io/docs/latest/operate/oss_and_stack/management/security/encryption/ (fetched 2026-12-05)
- https://redis.io/docs/latest/operate/rs/security/encryption/ (fetched 2026-12-04 by an earlier agent, via the database `redis` skill)

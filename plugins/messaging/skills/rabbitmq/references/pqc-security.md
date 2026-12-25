# RabbitMQ: Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation (rabbitmq.com, erlang.org). Claims marked [UNVERIFIED] were not confirmed in a vendor source.

For storage and transport encryption beyond PQC, see `encryption.md`. For algorithm standards and certificate strategy, see the `pki` skill in the security plugin.

## Quantum exposure inventory

| Channel | Crypto | HNDL risk (key exchange) | Signature/auth risk |
|---|---|---|---|
| AMQP 0-9-1 / AMQP 1.0 over TLS (5671) | TLS, optional mTLS (EXTERNAL auth) | High for durable/stream queues and long-lived payloads | Server/client certs |
| MQTT (8883), STOMP (61614), WebSocket variants | TLS | High | Server certs |
| Streams protocol over TLS (5551) | TLS | High: streams are long-retention logs | Server certs |
| Inter-node Erlang distribution (25672) | TLS when `inter_node_tls.config` is used, otherwise **plaintext** | High: replication of quorum queues/streams, Khepri/Mnesia metadata | Node certs |
| Shovel / Federation to remote brokers | TLS client (`amqps://` URIs) | Very high: WAN bulk copies | Remote certs |
| Management UI / HTTP API (15671) | HTTPS | Medium | Server certs |
| OAuth 2.0 (JWT access tokens via JWKS) | RS256/ES256 signature validation | Low | Token forgery later; IdP signing keys |
| Erlang cookie | Shared secret (challenge-response) | Low | Not public-key |

The inter-node link is the most commonly forgotten one: without distribution TLS it is plaintext today, which is worse than any quantum concern.

## Vendor PQC status

- **RabbitMQ**: the TLS guide documents no `supported_groups`, key-exchange-group or PQC setting (fetched 2026-12-05). RabbitMQ's TLS is Erlang/OTP's `ssl` application on top of the OpenSSL that `crypto` was built against, so PQC is decided by the OTP release and the linked OpenSSL. The only PQC mention found is in the Erlang compatibility matrix: its 4.3.6 row notes that Erlang 28.5 adds Post-Quantum Cryptography support. No RabbitMQ PQC roadmap found.
- **RabbitMQ series vs OTP** (which-erlang matrix, fetched 2026-12-05): 4.4.x and 4.3.7+ support OTP 27.0 to 29.x; 4.3.6 supports up to 28.x; 4.3.3 to 4.3.5 and 4.2.9 cap at 27.x (OTP 28 only for brand-new clusters, Khepri rolling-upgrade issue); 4.2.0 to 4.3.2 and 4.1.x cap at 27.x. OTP 26 is end of life and unsupported.
- **Erlang/OTP `ssl`**: ssl 11.4 added ML-KEM key exchange and ML-DSA signatures; ssl 11.5 added the TLS 1.3 hybrids `x25519mlkem768`, `secp384r1mlkem1024` and `secp256r1mlkem768` (OTP 28 ssl release notes). The OTP 29 `ssl` reference also lists pure `mlkem512/768/1024` groups and says ML-DSA works since 28.1 and SLH-DSA since 28.3, TLS 1.3 only. OTP 27 and earlier have no ML-KEM groups (ML-KEM first appears in ssl 11.4).
- **Defaults**: the OTP 29 TLS hardening guide says that of the hybrid groups, "only x25519mlkem768 is offered" by default. `ssl:groups(default)` returns the default list, which is filtered by the installed crypto library. Whether OTP 28.x offers the hybrid by default is not stated [UNVERIFIED]; the minimum linked OpenSSL version for ML-KEM is not stated [UNVERIFIED].
- **Clients** inherit their own stacks: Java client (hybrids in JDK 27+ and 25.0.5+ (JEP 527)), .NET client (SChannel hybrid groups are off by default on Windows: see the `windows-server` / `windows-client` skills in the os plugin; OpenSSL 3.5+ on Linux), Python pika / Node amqplib (linked OpenSSL; OpenSSL 3.5+ sends `X25519MLKEM768` by default; Node release lines that bundle 3.5 [UNVERIFIED]), Go amqp091-go (Go 1.24+ default `X25519MLKEM768` when `go.mod` `go` >= 1.24).

## Configuration

Check what the runtime offers first:

```bash
rabbitmq-diagnostics erlang_version
rabbitmq-diagnostics tls_versions
rabbitmqctl eval 'ssl:groups(default).'     # groups offered by default on this OTP build
rabbitmqctl eval 'ssl:groups().'            # all groups this OTP build supports
rabbitmqctl eval 'crypto:info_lib().'       # which OpenSSL libcrypto OTP is linked to
```

If `ssl:groups()` lists an ML-KEM hybrid, set the list explicitly in `advanced.config` (the classic `rabbitmq.conf` format has no `supported_groups` key [UNVERIFIED]):

```erlang
%% advanced.config
[
 {rabbit, [
   {ssl_options, [
     {versions, ['tlsv1.3', 'tlsv1.2']},
     {supported_groups, [x25519mlkem768, x25519, secp256r1, secp384r1]}  %% names as ssl:groups() reports them
   ]}
 ]}
].
```

Rules:

- Use the exact group atoms that `ssl:groups()` prints on your node; never copy names from another stack (OpenSSL spells it `X25519MLKEM768`).
- Keep one classical group during migration; clients on older runtimes still need it.
- Apply the same `supported_groups` to every TLS listener you use (`rabbitmq_mqtt`, `rabbitmq_stomp`, `rabbitmq_stream`, `rabbitmq_management` `ssl_opts`) and to `inter_node_tls.config` for distribution.
- Shovel/Federation URIs carry their own TLS options; set groups there too or that WAN leg stays classical.
- If your OTP has no ML-KEM groups, front client listeners with a PQC-capable TLS proxy (HAProxy/NGINX on OpenSSL 3.5+), keep proxy-to-broker on a private network, and tunnel inter-node/WAN links (IPsec/WireGuard).

## Verification

```bash
openssl s_client -connect rabbit.example.com:5671 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -Ei 'Negotiated TLS1.3 group|Protocol'
openssl s_client -connect rabbit.example.com:15671 -tls1_3 -groups X25519MLKEM768 </dev/null   # management
openssl s_client -connect rabbit.example.com:5551 -tls1_3 -groups X25519MLKEM768 </dev/null    # streams
rabbitmq-diagnostics listeners
```

For inter-node TLS, confirm with a packet capture of port 25672 (ServerHello `key_share`, `X25519MLKEM768` = codepoint 0x11EC).

## Interim hardening

- Enable inter-node TLS (`inter_node_tls.config`) if it is not on; plaintext distribution is the larger risk today.
- TLS 1.3 only (`ssl_options.versions.1 = tlsv1.3`) once clients allow; TLS 1.2 can never carry ML-KEM.
- AES-256-GCM suites where policy allows.
- Upgrade to an OTP release with ML-KEM groups as soon as your RabbitMQ series supports it; that is the actual migration step.
- Short-lived TLS certificates with automated rotation.
- Envelope-encrypt highly sensitive payloads at the application layer with a KMS; confirm hybrid ML-KEM endpoint support in that KMS vendor's own docs.

## Gaps and roadmap

- Whether OTP 28.x offers `x25519mlkem768` by default [UNVERIFIED]. The minimum OpenSSL for ML-KEM in `crypto` is 3.5 (RabbitMQ 4.4 announcement, https://www.rabbitmq.com/blog/2026/10/20/rabbitmq-4.4-release; confirmed 2026-12-25 on the `rabbitmq:4.4-management` image: OTP 29.2, OpenSSL 3.5.10, `x25519mlkem768` first in `ssl:groups()`).
- Classic `rabbitmq.conf` has no documented `supported_groups` key; use `advanced.config` [UNVERIFIED: absence on the TLS guide, not an explicit statement].
- No RabbitMQ PQC statement or roadmap beyond the compatibility-matrix note.

## Sources

- RabbitMQ, TLS support: https://www.rabbitmq.com/docs/ssl (fetched 2026-12-05)
- RabbitMQ, Erlang version requirements: https://www.rabbitmq.com/docs/which-erlang (fetched 2026-12-05)
- Erlang/OTP `ssl` reference (OTP 29.1.3): https://www.erlang.org/doc/apps/ssl/ssl.html (fetched 2026-12-05)
- Erlang/OTP SSL release notes (OTP 28): https://www.erlang.org/docs/28/apps/ssl/notes.html (fetched 2026-12-05)
- Erlang/OTP TLS hardening guide: https://www.erlang.org/doc/apps/ssl/ssl_hardening.html (fetched 2026-12-05)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- Go GODEBUG (`tlsmlkem`): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
- OpenSSL 3.5 release notes (ML-KEM, hybrid default keyshare): https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04 by an earlier agent)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final

# RabbitMQ: Post-Quantum Cryptography

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web research budget was exhausted for this pass, so Erlang/OTP and RabbitMQ PQC claims could not be checked against the OTP release notes or rabbitmq.com and are marked [UNVERIFIED]. Re-check before relying on them. For algorithm standards and certificate strategy, see the `pki` skill in the security plugin.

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

- **RabbitMQ**: no PQC-specific setting, statement or roadmap found [UNVERIFIED: research budget exhausted]. RabbitMQ's TLS is Erlang/OTP's `ssl` application, which uses the OpenSSL (libcrypto) the Erlang `crypto` application was built against. PQC is therefore decided by the OTP release and the linked OpenSSL.
- **Erlang/OTP `ssl`**: OTP 28 is reported to add TLS 1.3 hybrid groups named `x25519mlkem768`, `secp256r1mlkem768` and `secp384r1mlkem1024` [UNVERIFIED: not confirmed in OTP release notes in this pass]. They require `crypto` linked against an OpenSSL with ML-KEM (OpenSSL 3.5+) [UNVERIFIED]. Whether they are in the default `supported_groups` list is not confirmed [UNVERIFIED]. OTP 27 has no ML-KEM groups [UNVERIFIED].
- **RabbitMQ on OTP 28**: check the RabbitMQ "Erlang version requirements" page for which RabbitMQ 4.x releases support OTP 28 [UNVERIFIED which versions].
- **Clients** inherit their own stacks: Java client (hybrids pending JEP 527, a Candidate with no target release as of 2026-12), .NET client (SChannel hybrid groups off by default on Windows; OpenSSL 3.5+ on Linux), Python pika / Node amqplib (linked OpenSSL; Node 22.20+/24.9+ bundle OpenSSL 3.5), Go amqp091-go (Go 1.24+ default `X25519MLKEM768` when `go.mod` `go` >= 1.24).

## Configuration

Check what the runtime offers first:

```bash
rabbitmq-diagnostics erlang_version
rabbitmq-diagnostics tls_versions
rabbitmqctl eval 'ssl:groups().'            # groups this OTP build supports [UNVERIFIED output names]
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
- Envelope-encrypt highly sensitive payloads at the application layer with a KMS whose endpoint accepts hybrid ML-KEM (AWS KMS, Google Cloud KMS).

## Gaps and roadmap

- OTP ML-KEM group names, versions and defaults [UNVERIFIED].
- RabbitMQ series support matrix for OTP 28 [UNVERIFIED].
- No RabbitMQ PQC statement or roadmap found [UNVERIFIED].
- PQ certificates (ML-DSA) in OTP `ssl`: not confirmed [UNVERIFIED].

## Sources

- RabbitMQ, TLS support: https://www.rabbitmq.com/docs/ssl (not fetched in this pass; budget exhausted)
- Erlang/OTP `ssl` application reference: https://www.erlang.org/doc/apps/ssl/ssl.html (not fetched in this pass; budget exhausted)
- OpenJDK JEP 527 (Java client hybrid TLS; Candidate, no target release): https://openjdk.org/jeps/527 (fetched 2026-12-04 by an earlier agent in this effort)
- Go GODEBUG (`tlsmlkem`): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
- Microsoft, TLS supported groups (SChannel hybrids off by default): https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups (fetched 2026-12-04 by an earlier agent)
- OpenSSL 3.5 release notes (ML-KEM, hybrid default keyshare): https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04 by an earlier agent)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final

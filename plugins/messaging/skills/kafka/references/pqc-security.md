# Apache Kafka: Post-Quantum Cryptography

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web research budget was exhausted for this pass. JDK facts below were verified by earlier agents in this effort against the OpenJDK JEP pages; Kafka- and Confluent-specific PQC statements could not be checked and are marked accordingly. Re-check before relying on them. For algorithm standards and certificate hierarchy strategy, see the `pki` skill in the security plugin.

## Quantum exposure inventory

Kafka is a long-retention store: topics often hold months or years of events, and every byte crossed a network at least twice (producer to broker, broker to followers, broker to consumers, often MirrorMaker to another region). That makes Kafka a prime harvest-now-decrypt-later (HNDL) target.

| Channel | Crypto | HNDL risk (key exchange) | Signature/auth risk |
|---|---|---|---|
| Client listeners (`SSL`, `SASL_SSL`) | TLS, optional mTLS | High: full event payloads | Broker cert, client certs |
| Inter-broker replication (`inter.broker.listener.name`) | TLS/mTLS | High: every partition replica | Broker certs |
| KRaft controller quorum (`controller.listener.names`) | TLS/mTLS | Medium: metadata, ACLs, SCRAM credential records | Controller certs |
| MirrorMaker 2 / cluster linking across regions or clouds | TLS client to remote cluster | Very high: bulk copies over WAN | Remote cluster certs |
| Kafka Connect / Schema Registry / REST Proxy REST APIs | HTTPS | Medium: connector configs often contain secrets | Server certs |
| SASL/OAUTHBEARER | JWT validation (RS256/ES256 via JWKS) | Low | Token forgery later; IdP signing keys |
| SASL/SCRAM | Salted challenge-response inside TLS | Low on its own; exposed if the TLS session is recorded | n/a |
| Tiered storage (S3/GCS/Azure Blob remote log) | TLS to cloud endpoint | High: whole log segments | Decided by cloud endpoint + client SDK |

Kafka has no native end-to-end payload encryption; payload confidentiality at rest and in transit rests on TLS plus disk/object-store encryption.

## Vendor PQC status

- **Apache Kafka**: no PQC-specific feature, setting or roadmap found in Apache Kafka documentation as of 2026-12-04 [UNVERIFIED: research budget exhausted]. Kafka uses the JDK's JSSE for TLS (or a pluggable `ssl.engine.factory.class`), so PQC is decided by the JVM.
- **JDK (decides broker and Java-client PQC)**:
  - JDK 24 added ML-KEM and ML-DSA APIs (JEP 496/497); these do not change TLS.
  - JEP 527 adds TLS 1.3 hybrid named groups `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`, with `X25519MLKEM768` first in the default list, configurable with `jdk.tls.namedGroups`. It shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027).
  - JDK 25 has it from 25.0.5. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027).
  - JEP 527 covers key exchange only; ML-DSA TLS certificates are not covered.
- **Kafka on a JEP 527 JDK**: Kafka 4.4 fully supports Java 25; JDK 27 is newer than the latest LTS, so support is best-effort (https://kafka.apache.org/44/operations/java-version/, fetched 2026-12-25). Deploy 25.0.5.1+ or 27.0.1.1+: earlier builds are affected by CVE-2026-114938 (https://kafka.apache.org/blog/2026/11/19/mitigating-cve-2026-114938-java4shell-in-apache-kafka-deployments/).
- **Confluent Platform / Confluent Cloud**: no Confluent PQC statement could be confirmed in this pass [UNVERIFIED]. Confluent Cloud endpoint TLS is Confluent-operated; test it (Verification) rather than assume.
- **librdkafka-based clients** (confluent-kafka-python/-go/-dotnet, many others): TLS comes from the OpenSSL librdkafka is linked against. librdkafka exposes `ssl.curves.list` and `ssl.sigalgs.list` [UNVERIFIED in this pass]; with OpenSSL 3.5+ a hybrid group can be offered. Which OpenSSL the prebuilt wheels/packages bundle is not confirmed [UNVERIFIED].
- **Go clients** (franz-go, segmentio/kafka-go, sarama): Go `crypto/tls` offers `X25519MLKEM768` by default from Go 1.24, but only when the main module's `go.mod` `go` line is >= 1.24 and `tls.Config.CurvePreferences` is nil.
- **FIPS**: SunJSSE PQC and FIPS-validated providers are separate tracks; Bouncy Castle FIPS (BCFIPS/BCJSSE) deployments do not get JEP 527 [UNVERIFIED for BC's own ML-KEM TLS support].

## Configuration

Broker and Java client on JDK 27+ or 25.0.5+ (JEP 527):

```properties
# server.properties / client.properties
ssl.protocol=TLSv1.3
ssl.enabled.protocols=TLSv1.3,TLSv1.2   # drop TLSv1.2 once every client speaks 1.3
# ssl.cipher.suites: TLS 1.3 suites only affect bulk cipher, not key exchange
```

```bash
# kafka-server-start.sh / connect / mirror-maker all read KAFKA_OPTS
export KAFKA_OPTS="$KAFKA_OPTS -Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1,secp384r1"
```

Rules:

- Kafka has no broker property for TLS named groups; the JVM system property `jdk.tls.namedGroups` is the control. Never leave a classical-only `jdk.tls.namedGroups` from older hardening guides; it disables the JEP 527 hybrids.
- Keep one classical group (`x25519`) during migration so JDK 17/21/25 clients and librdkafka on OpenSSL 3.0 still connect.
- Upgrade all three legs: a hybrid-capable broker with classical-JDK followers keeps inter-broker replication classical. Order: controllers and brokers (rolling restart), MirrorMaker/Connect workers, then clients.
- Until the JVM runs on JDK 27+ or 25.0.5+ (JEP 527): plug a provider through `ssl.engine.factory.class` (e.g. Bouncy Castle JSSE) [UNVERIFIED: BCJSSE hybrid group support and Kafka compatibility not confirmed in this pass], or terminate client TLS on a PQC-capable proxy (HAProxy/NGINX/Envoy on OpenSSL 3.5+ or BoringSSL). A TCP/TLS proxy in front of Kafka must preserve per-broker addressing (one listener/route per broker in `advertised.listeners`); SNI routing is the usual pattern.
- librdkafka clients: `ssl.curves.list=X25519MLKEM768:X25519` when linked to OpenSSL 3.5+ [UNVERIFIED property behavior in this pass].
- Go clients: leave `CurvePreferences` nil (or include `tls.X25519MLKEM768`) and make sure `go.mod` declares `go 1.24` or later.

## Verification

```bash
# Prove a broker listener negotiates the hybrid (OpenSSL 3.5+ client)
openssl s_client -connect broker1.example.com:9093 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -Ei 'Negotiated TLS1.3 group|Protocol'

# Classical fallback still accepted?
openssl s_client -connect broker1.example.com:9093 -tls1_3 -groups X25519 </dev/null

# What the broker JVM actually runs and which groups it was given
jcmd <broker-pid> VM.version
jcmd <broker-pid> VM.system_properties | grep -i namedGroups

# JSSE handshake trace (very verbose; one broker, briefly)
# 4.4+: this tool is deprecated; use bin/kafka-cluster.sh api-versions with the same two options
KAFKA_OPTS="-Djavax.net.debug=ssl:handshake" bin/kafka-broker-api-versions.sh \
  --bootstrap-server broker1:9093 --command-config client-ssl.properties 2>&1 | grep -i 'named group\|key_share'
```

Packet capture: the ServerHello `key_share` shows the selected group (`X25519MLKEM768` is codepoint 0x11EC). Check the inter-broker port too, not only the client listener.

## Interim hardening (JDK 17/21/25, librdkafka on OpenSSL 3.0)

- TLS 1.3 everywhere (`ssl.enabled.protocols=TLSv1.3`) once clients allow; TLS 1.2 can never carry the hybrid.
- Prefer AES-256-GCM suites (`TLS_AES_256_GCM_SHA384`) where policy allows.
- Keep replication and MirrorMaker traffic on private links, or inside a PQ-capable IPsec/WireGuard tunnel (see the networking plugin's `ipsec` skill) when it must cross untrusted networks.
- For payloads that must stay confidential for decades, encrypt at the application layer before producing (envelope encryption with a KMS whose endpoint accepts hybrid ML-KEM; confirm that in the KMS vendor's own documentation).
- Short-lived internal certificates with automated rotation, so the later move to PQC certificates is a renewal.
- Inventory every listener (`listeners`, `advertised.listeners`, `listener.security.protocol.map`) and every JVM's version now.

## Gaps and roadmap

- No Apache Kafka or Confluent PQC roadmap confirmed [UNVERIFIED].
- Kafka 4.4 support for JDK 27 is best-effort; Java 25 is the newest fully supported version.
- PQC (ML-DSA) certificates for broker/client auth: not available in SunJSSE via JEP 527.
- OAUTHBEARER with ML-DSA-signed JWTs: depends on the IdP and the JOSE library; RFC 9964 defines ML-DSA for JOSE/COSE, library support mostly unconfirmed.

## Sources

- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- OpenJDK JEP 496 (ML-KEM) and JEP 497 (ML-DSA): https://openjdk.org/jeps/496 , https://openjdk.org/jeps/497 (fetched 2026-12-04 by an earlier agent in this effort)
- Apache Kafka documentation, Security / SSL: https://kafka.apache.org/documentation/#security_ssl (fetch attempted 2026-12-05; returned a redirect stub)
- Go GODEBUG history (`tlsmlkem`, go.mod `go` line semantics): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent in this effort)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final
- IETF RFC 9964, ML-DSA for JOSE and COSE: https://www.rfc-editor.org/rfc/rfc9964

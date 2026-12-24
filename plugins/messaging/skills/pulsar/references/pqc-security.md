# Apache Pulsar: Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web research budget was exhausted for this pass. JDK facts were verified by earlier agents in this effort against the OpenJDK JEP pages; Pulsar-specific PQC statements could not be checked and are marked accordingly. For algorithm standards and certificate strategy, see the `pki` skill in the security plugin.

## Quantum exposure inventory

Pulsar retains messages in BookKeeper and tiered storage, often for long periods, and geo-replicates across regions: harvest-now-decrypt-later (HNDL) exposure is high.

| Channel | Crypto | HNDL risk (key exchange) | Signature/auth risk |
|---|---|---|---|
| Client to broker / proxy (`pulsar+ssl://`, 6651) | TLS, optional mTLS | High: message payloads | Broker/proxy certs |
| Admin/REST (`https://`, 8443) | TLS | Medium | Server certs |
| Broker to BookKeeper bookies | TLS (when `bookkeeperTLSClientAuthentication` etc. enabled) | High: every stored entry | Bookie certs |
| Broker to metadata store (ZooKeeper / Oxia / etcd) | TLS | Medium | Metadata store certs |
| Geo-replication (broker to remote cluster) | TLS client | Very high: bulk WAN copies | Remote certs |
| Tiered storage offload (S3/GCS/Azure) | TLS to cloud endpoint | High: whole ledgers | Cloud endpoint + SDK |
| JWT token auth (`AuthenticationProviderToken`) | RS256/ES256 or HS256 | Low | Token forgery later if asymmetric signing keys are long-lived |
| End-to-end message encryption | AES data key wrapped with the consumer's RSA or ECDSA/EC public key | **High**: wrapped keys are stored with the message; a future quantum break of the RSA/EC key opens retained messages | n/a |

End-to-end encryption is the notable Pulsar-specific item: it protects payloads from the broker, but the per-message data key is wrapped with classical public-key crypto and stored alongside the message, so retained and offloaded data is exposed to a future quantum adversary even if every TLS link is PQ.

## Vendor PQC status

- **Apache Pulsar**: no PQC-specific feature, setting or roadmap found in Pulsar documentation as of 2026-12-04 [UNVERIFIED: research budget exhausted].
- **JVM TLS (default provider)**: JEP 527 adds TLS 1.3 hybrid named groups `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`, `X25519MLKEM768` first by default, controlled by `jdk.tls.namedGroups`. It shipped in JDK 27 (2026-09-15) and was backported to OpenJDK 25.0.5 (2026-10-20), on by default in both. JDK 21 and 17 have no hybrid TLS in current releases (Oracle plans backports for the first half of 2027). Pulsar support for a JDK that ships it is not confirmed [UNVERIFIED].
- **OpenSSL provider**: Pulsar documents `tlsProvider` = `JDK`, `OPENSSL` or `OPENSSL_REFCNT` (unset = native engine when available, else JDK) and `jsseProvider` (`SunJSSE`, `Conscrypt`, `BCJSSE`). Whether the bundled native build offers ML-KEM hybrids, and how to set the group list through Pulsar, is not documented [UNVERIFIED].
- **End-to-end encryption**: Pulsar's `CryptoKeyReader` uses RSA or EC keys; no ML-KEM key wrapping found [UNVERIFIED].
- **Clients**: Java client inherits the JDK; C++/Python clients use OpenSSL (3.5+ needed for hybrids); Go client uses Go `crypto/tls` (Go 1.24+ default `X25519MLKEM768` when `go.mod` `go` >= 1.24); Node client wraps the C++ client.

## Configuration

Brokers, proxies and bookies on JDK 27+ or 25.0.5+ (JEP 527):

```properties
# broker.conf / proxy.conf
tlsProtocols=TLSv1.3,TLSv1.2        # drop TLSv1.2 once clients allow
webServiceTlsProtocols=TLSv1.3,TLSv1.2
```

```bash
# conf/pulsar_env.sh (and bkenv.sh for bookies)
PULSAR_EXTRA_OPTS="$PULSAR_EXTRA_OPTS -Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1,secp384r1"
```

Rules:

- Pulsar has no named-groups setting of its own; the JVM property is the control on the JDK provider. Never leave a classical-only `jdk.tls.namedGroups` from older hardening guides; it disables the JEP 527 hybrids.
- Upgrade brokers, bookies, proxies and the remote geo-replication cluster together; any classical peer keeps that leg classical.
- Until the JVM runs on JDK 27+ or 25.0.5+ (JEP 527), terminate client TLS on the Pulsar proxy fronted by a PQC-capable TLS proxy (OpenSSL 3.5+/BoringSSL), or carry geo-replication inside a PQ-capable IPsec/WireGuard tunnel.
- For end-to-end encryption, treat the consumer key pair as a long-lived secret; rotate it and limit retention of encrypted topics until a PQ key-wrapping option exists.

## Verification

```bash
openssl s_client -connect pulsar.example.com:6651 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -Ei 'Negotiated TLS1.3 group|Protocol'
openssl s_client -connect pulsar.example.com:8443 -tls1_3 -groups X25519MLKEM768 </dev/null   # admin/REST
jcmd <broker-pid> VM.version
jcmd <broker-pid> VM.system_properties | grep -i namedGroups
```

Also test bookie and metadata-store ports, and the remote cluster's service URL used for geo-replication.

## Interim hardening

- TLS 1.3 only on every listener once clients allow; TLS 1.2 can never carry the hybrid.
- AES-256-GCM suites where policy allows.
- Keep broker-to-bookie and metadata traffic on private networks.
- Shorter TTL/retention on sensitive topics, especially end-to-end-encrypted ones whose wrapped keys are stored with the data.
- Short-lived internal certificates with automated rotation.
- Envelope-encrypt highly sensitive payloads at the application layer with a KMS whose endpoint accepts hybrid ML-KEM (confirm that in the KMS vendor's own documentation).

## Gaps and roadmap

- No Pulsar PQC roadmap confirmed [UNVERIFIED].
- ML-KEM key wrapping for end-to-end encryption: none found [UNVERIFIED].
- ML-DSA certificates and ML-DSA-signed JWTs: not available via SunJSSE (JEP 527 is key exchange only); RFC 9964 defines ML-DSA for JOSE, library support mostly unconfirmed.

## Sources

- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- Apache Pulsar, TLS encryption docs: https://pulsar.apache.org/docs/next/security-tls-transport/ (fetched 2026-12-05)
- Apache Pulsar, end-to-end encryption docs: https://pulsar.apache.org/docs/next/security-encryption/ (fetched 2026-12-05)
- Go GODEBUG (`tlsmlkem`): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final
- IETF RFC 9964, ML-DSA for JOSE and COSE: https://www.rfc-editor.org/rfc/rfc9964

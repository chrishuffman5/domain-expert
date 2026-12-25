# Apache Pulsar Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running Pulsar version and `broker.conf` / `proxy.conf`.

## Storage encryption

- **No broker-side at-rest encryption is documented** on the pages read: BookKeeper ledgers, ZooKeeper/Oxia metadata and broker caches rely on volume/filesystem encryption; tiered-storage offload relies on the object store's SSE/CMK.
- **End-to-end encryption (E2EE)** is Pulsar's payload protection: the producer encrypts each payload with a symmetric session key ("such as AES") and wraps that key with each consumer's public key ("such as RSA"; RSA and ECDSA key pairs are documented). Brokers and bookies only handle ciphertext.
- Session keys rotate every 4 hours or after a number of messages; the producer re-fetches public keys every 4 hours.
- Key management is yours: implement `CryptoKeyReader` (built-in readers for Python, C++, Go; custom for Java), ideally backed by a KMS/PKI. "Pulsar does not store the encryption key anywhere in the Pulsar service": a lost private key means unreadable messages.
- Consumer failure policy: `cryptoFailureAction()` defaults to failing the request; `CONSUME` delivers ciphertext. Batched messages that fail decryption block consumption even with `CONSUME`.
- Client support: Java, Python, C++, Node.js (2.7.1+), Go (0.6.0+); multi-key encryption is Java-only.

## Transport encryption

- **TLS is off by default**: "By default, Pulsar clients communicate with Pulsar services in plain text." Set `brokerServicePort` and `webServicePort` empty to disable plaintext ports.
- Broker: `brokerServicePortTls=6651`, `webServicePortTls=8081`, PEM (`tlsCertificateFilePath`, `tlsKeyFilePath`, `tlsTrustCertsFilePath`) or KeyStore (`tlsEnabledWithKeyStore=true`). mTLS: `tlsRequireTrustedClientCertOnConnect=true` (default `false`, one-way TLS).
- Protocols: `tlsProtocols` (unset = TLS 1.3 and TLS 1.2), `tlsCiphers` (unset = provider defaults); HTTPS uses `webServiceTlsProtocols` / `webServiceTlsCiphers`.
- TLS engine: `tlsProvider` = `JDK`, `OPENSSL` or `OPENSSL_REFCNT` (unset = native when available, else JDK); `jsseProvider` selects the JSSE provider (`SunJSSE`, `Conscrypt`, `BCJSSE`). Outbound: `brokerClientTlsProvider`, `brokerClientJsseProvider`.
- Internal legs: broker internal client `brokerClientTlsEnabled=true`; proxy-to-broker `tlsEnabledWithBroker=true`. Broker-to-bookie and metadata-store TLS are configured separately (not on the TLS page read).
- Clients: `pulsar+ssl://host:6651`, `https://host:8443`; keep hostname verification on (`enableTlsHostnameVerification(true)`, `allowTlsInsecureConnection(false)`). Certificate reload: `tlsCertRefreshCheckDurationSec` (default 300).

## Post-quantum status

- No Pulsar PQC statement found. With `tlsProvider=JDK` and SunJSSE, hybrid `X25519MLKEM768` needs JDK 27+ or 25.0.5+ (JEP 527). Pulsar 5.0 recommends Java 25; deploy 25.0.5.1+ (CVE-2026-114938).
- The `OPENSSL` provider and alternative `jsseProvider` values are the documented hooks for a non-JDK TLS stack; whether any bundled build offers ML-KEM groups, and how to set groups through Pulsar, is not documented [UNVERIFIED].
- E2EE wraps session keys with RSA/EC only: retained encrypted messages are quantum-exposed.
- Read `pqc-security.md` for the exposure inventory, configuration, verification and interim hardening.

## Actions

1. Enable TLS on brokers, proxies, bookies and metadata stores; empty the plaintext ports and set `tlsRequireTrustedClientCertOnConnect=true`.
2. Set `tlsProtocols=TLSv1.3` once all clients allow; never pin a classical-only `jdk.tls.namedGroups`.
3. Encrypt bookie and metadata volumes and offload buckets with customer-managed keys.
4. Use E2EE for topics the broker operator must not read; back `CryptoKeyReader` with a KMS and rotate consumer key pairs.
5. Keep hostname verification on in every client and internal broker client.

## Verification gaps

- Broker-to-bookie and metadata-store TLS settings, and any BookKeeper at-rest encryption, not on the pages read (2026-12-05).
- E2EE symmetric mode/key size and ECDSA wrapping mechanism not stated.

## Sources

- https://pulsar.apache.org/docs/next/security-tls-transport/ (fetched 2026-12-05)
- https://pulsar.apache.org/docs/next/security-encryption/ (fetched 2026-12-05)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java

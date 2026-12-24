# New Relic Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your data region (US/EU, FedRAMP) and agent versions.

Read this for: New Relic at-rest encryption and key options, ingest TLS, FIPS availability, agent runtime TLS, PQ exposure, actions.

## Storage encryption

- **Default, always on:** "data in AWS and Azure is encrypted using an AES-256 block cipher, which can be implemented in a FIPS-validated cryptographic hardware module." Encryption at rest is free for all customers and "cannot be disabled".
- **Customer keys:** the data-encryption page states "External encryption keys cannot be provided." A separate "Key management for encryption at rest" page exists (located via search, not fetched): check it for any customer-managed key offering before telling users BYOK is impossible [UNVERIFIED].
- **FIPS 140-3:** compliant encryption available in AWS US and EU regions; at-rest FIPS 140-3 on request.
- **Agent hosts:** the infrastructure agent supports secrets management for integration credentials (page located via search, not fetched); synthetic monitors use the secure-credentials store.

## Transport encryption

- "TLS is required for all domains." New Relic's preferred protocol is TLS 1.3.
- TLS 1.2 minimum: a 2023-02 What's New post announces New Relic requires TLS 1.2 (located via search, not fetched).
- **Agents:** each agent uses its runtime TLS: infrastructure agent Go `crypto/tls`; APM agents inherit Java JSSE, Node/OpenSSL, Python/Ruby/PHP OpenSSL, .NET SChannel/OpenSSL.
- **FedRAMP-compliant endpoints** are separate hostnames; use them when required.
- Outbound proxies decide the leg to New Relic.

## Post-quantum status

- No New Relic PQC statement found [UNVERIFIED]; the data-encryption page does not mention PQC.
- Infrastructure agent: Go 1.24+ with go.mod `go` >= 1.24 offers `X25519MLKEM768` by default (agent build Go version not checked).
- APM agents: Java on JDK 27+ or 25.0.5+ (JEP 527); Node 22.20+/24.9+; Python/Ruby/PHP on OpenSSL 3.5+; .NET on Windows needs SChannel ML-KEM groups enabled (off by default; see the os plugin's Windows skills).
- Ingest endpoint hybrid support is not documented; test it. At rest is AES-256 (symmetric).

## Actions

1. Use TLS 1.2+ (prefer 1.3) runtimes on every agent and proxy; use FedRAMP or EU endpoints where required.
2. Drop or obfuscate sensitive attributes before export (drop rules, obfuscation).
3. Keep integration credentials in the infrastructure agent's secrets management, not plaintext configs.
4. Request FIPS 140-3 at-rest if regulated.
5. Test ingest endpoints: `openssl s_client -connect <endpoint>:443 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- Customer-managed key options (key-management page not fetched), minimum TLS version wording, ingest PQ groups: not confirmed as of 2026-12-05.

## Sources

- https://docs.newrelic.com/docs/security/security-privacy/compliance/data-encryption/ (fetched 2026-12-05)
- https://docs.newrelic.com/docs/security/security-privacy/compliance/key-management-encryption-rest/ (located via search 2026-12-05, not fetched)
- https://docs.newrelic.com/whats-new/2023/02/what-new-02-01-tls-eol/ (located via search 2026-12-05, not fetched)
- https://docs.newrelic.com/docs/infrastructure/host-integrations/installation/secrets-management/ (located via search 2026-12-05, not fetched)
- https://docs.newrelic.com/docs/security/security-privacy/compliance/fedramp-compliant-endpoints/ (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java

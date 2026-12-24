# Informatica (IDMC / Secure Agent) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your IDMC pod and Secure Agent version.

## Storage encryption

- **IDMC (Informatica-operated)**: "All sensitive customer data is encrypted at rest using an AES-256 key." Key location, rotation and customer-managed key options are not stated on that page.
- **Connection credentials**: stored by IDMC and pushed to Secure Agents; how they are wrapped is not stated on the page read. Mark agent configuration passwords (keystore/truststore passwords in System Configuration Details) as **sensitive** so they are masked.
- **Secure Agent host**: staging files, cache files, logs and the agent's local configuration sit on your disk; protect them with host or volume encryption. Advanced clusters have a separate data-encryption configuration (not read in this pass).
- Data at rest in sources and targets is the endpoint's own encryption.

## Transport encryption

- IDMC encrypts customer data in transit with **TLS 1.2 or TLS 1.3**, depending on the ciphers in the customer's environment.
- Secure Agent to IDMC: outbound HTTPS only (port 443), per this skill's architecture reference.
- Secure Agent to the CDI-PC domain: TLS with keystore/truststore set under Domain Management App `SECURITY_CFG` (`DMA_DOMAINS_COMM_KEYSTORE`, `DMA_DOMAINS_COMM_KEYSTORE_PASS`, `DMA_DOMAINS_COMM_TRUSTSTORE`, `DMA_DOMAINS_COMM_TRUSTSTORE_PASS`); import the domain truststore certificate first.
- Source/target connections: TLS per connector (JDBC/ODBC/REST), negotiated by the agent's bundled JVM (or the native driver).

## Post-quantum status

- No Informatica PQC statement on the pages read (fetched 2026-12-05).
- The Secure Agent is JVM-based: it gets hybrid `X25519MLKEM768` only when Informatica ships it on JDK 27+ or 25.0.5+ (JEP 527). The IDMC side is Informatica-operated.
- AES-256 at rest is symmetric and not Shor-exposed.

## Actions

1. Require TLS on every connection; prefer TLS 1.3 where the endpoint supports it.
2. Encrypt Secure Agent host volumes (staging, cache, logs) and restrict the agent service account.
3. Mark all agent configuration passwords as sensitive; keep connection secrets in a supported secrets-manager integration.
4. Use private connectivity or IPsec between on-prem agents and cloud endpoints for bulk data legs.
5. Never swap the agent's bundled JDK yourself; ask Informatica for its JEP 527 and PQC roadmap.

## Verification gaps

- Credential wrapping, customer-managed keys, the agent's bundled JDK version and TLS defaults: not stated on the pages read 2026-12-05. The security page defers to the IDMC Trust Center and a "Change in Cipher Suites for IDMC" knowledge article (not fetched).

## Sources

- https://docs.informatica.com/integration-cloud/data-integration/current-version/introduction/introducing-informatica-cloud--data-integration/security.html (fetched 2026-12-05)
- https://docs.informatica.com/integration-cloud/cloud-data-integration-for-powercenter/current-version/installation-guide-for-informatica-data-quality--modernization-/installing-secure-agents/configure-tls-for-the-secure-agent.html (fetched 2026-12-05)
- https://www.informatica.com/trust-center.html (located via search 2026-12-05, not fetched)
- https://docs.informatica.com/cloud-common-services/administrator/current-version/advanced-clusters/advanced-configurations/local-cluster-advanced-configuration/data-encryption.html (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java

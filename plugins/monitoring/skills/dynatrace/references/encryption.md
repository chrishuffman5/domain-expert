# Dynatrace Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your SaaS region or Managed cluster and ActiveGate version.

Read this for: SaaS at-rest encryption and key rotation, OneAgent/ActiveGate/cluster TLS, ActiveGate cipher configuration, PQ exposure, actions.

## Storage encryption

- **Dynatrace SaaS:** "All Dynatrace SaaS monitoring data is encrypted at rest using AES-256." Each storage space has a unique key, rotated every 365 days. Dynatrace manages the keys.
- Separate storage and per-tenant keys are available on SaaS on AWS and Azure; Google Cloud support is described as planned.
- **Customer-managed keys:** not mentioned on the data-security page as of 2026-12-05.
- **Credential vault:** stored in databases with logical separation; the page does not state whether the at-rest statement (scoped to "monitoring data") covers vault data.
- **Dynatrace Managed:** not covered by the page read. Encryption of the customer-operated cluster's disks is your responsibility [UNVERIFIED].

## Transport encryption

- All data between OneAgent, ActiveGate and the Dynatrace cluster is encrypted in transit. SaaS supports TLS 1.2 and TLS 1.3.
- ActiveGate is optional: it proxies OneAgent traffic to the cluster; without it, OneAgent connects directly.
- **ActiveGate ciphers:** MD5, RC4, DES and DSS suites are excluded by default. Tune with `excluded-ciphers` / `included-ciphers` in section `com.compuware.apm.webserver` (`custom.properties`, or `agctl property set` on 1.333+); exclude wins over include; restart after changes.
- ActiveGate FIPS mode is documented separately (activegate-fips-compliance page, located via search, not fetched).
- **TLS library:** ActiveGate is Java-based, so the JDK's JSSE decides its TLS; OneAgent's TLS stack is not stated on the pages read.

## Post-quantum status

- No Dynatrace PQC statement found [UNVERIFIED]; the data-security and cipher pages read do not mention PQC or named groups.
- ActiveGate: hybrid TLS in the JDK is on by default in JDK 27+ and 25.0.5+ (JEP 527). Do not set a classical-only `jdk.tls.namedGroups` that would disable it.
- At rest: AES-256 is symmetric and needs no PQ migration.
- Harvest-now-decrypt-later exposure: OneAgent and ActiveGate links carrying traces, logs and captured request data.

## Actions

1. Route OneAgents through an environment ActiveGate on a private network, so only one hop crosses the internet.
2. Harden ActiveGate ciphers (`excluded-ciphers`) and verify with a TLS scan after restart.
3. Mask sensitive data (data privacy settings) before capture.
4. Test each hop: `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768`.
5. Managed: encrypt cluster node disks and backups yourself.

## Verification gaps

- BYOK/HYOK, Managed at-rest encryption, OneAgent TLS library and default ActiveGate protocol list: not stated as of 2026-12-05.

## Sources

- https://docs.dynatrace.com/docs/manage/data-privacy-and-security/data-security/data-security-controls (fetched 2026-12-05)
- https://docs.dynatrace.com/docs/ingest-from/dynatrace-activegate/configuration/how-to-configure-ciphers-on-activegate (fetched 2026-12-05)
- https://docs.dynatrace.com/docs/ingest-from/dynatrace-activegate/activegate-fips-compliance (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java

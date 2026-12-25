# Talend (Qlik Talend) Encryption and Post-Quantum Status

> Baseline from Qlik documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your Talend/Qlik release.

Read this for: Qlik Talend Cloud at-rest and in-transit statements, gateway and Remote Engine security, job connection encryption, Java-inherited PQ status.

## Storage encryption

- **Qlik Talend Cloud / Qlik Talend Data Integration (SaaS)**: tenant data is encrypted with the tenant's unique keys; customer-managed keys are supported where configured. The algorithm is not named on the evaluation page.
- Data Movement Gateway metadata is held in memory, not persisted on the gateway server. Customer-owned S3 landing storage can use server-side encryption (customer configured).
- **Remote Engine**: supports encrypting sensitive engine configuration values (set up before first start) and securing the engine's key pair; see the Remote Engine advanced security pages.
- **Studio/job artifacts**: context variables and exported jobs can hold credentials; keep them in a vault/secret manager. Job routines that encrypt data should use AES-256, not RSA.

## Transport encryption

- Qlik Talend Data Integration: "All data in transit is secured by the TLS 1.2 and 1.3 protocol"; gateway-to-Qlik Cloud traffic is always TLS 1.2+, with command/control additionally encrypted with a per-connection random channel key.
- Gateway/engine to sources and targets: encryption is **the endpoint vendor's** (JDBC/driver TLS settings); enable and require it per connection.
- Remote Engine to JobServer: SSL can be enabled (Remote Engine guide); jobs and engines run on the JVM's JSSE.

## Post-quantum status

- The Qlik security/governance page does not mention PQC (checked 2026-12-05).
- Jobs, Remote Engines and Runtime use JSSE: hybrid `X25519MLKEM768` is on by default in JDK 27+ and 25.0.5+ (JEP 527); on Java 17 or 21, job connections from the JVM are classical.
- Harvest-now-decrypt-later exposure: job data connections and engine links. See the PQC section in `SKILL.md`.

## Actions

1. Require TLS on every job connection (driver-level `ssl`/`encrypt` options) and on Remote Engine to JobServer links.
2. Enable Remote Engine sensitive-value encryption before first start; protect the engine key pair.
3. Use customer-managed keys in Qlik Talend Cloud where data sensitivity requires it.
4. Keep credentials in a secret manager, not context variables; use private links or PQ-capable IPsec for the most sensitive legs.

## Verification gaps

- At-rest algorithm, CMK setup steps and Remote Engine TLS properties: not stated on the fetched pages as of 2026-12-05.
- Supported Java version for current Remote Engine/Runtime not re-checked this pass [UNVERIFIED].

## Sources

- https://help.qlik.com/en-US/evaluation-guides/Content/data-integration/security-governance.htm (fetched 2026-12-05)
- https://help.qlik.com/talend/en-US/remote-engine-user-guide-linux/Cloud/advanced-security-setup-for-remote-engine-service (fetched 2026-12-05)
- https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/Introduction/tenant-encryption.htm (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JVM runtime vendor; fetched 2026-12-04 by an earlier agent)

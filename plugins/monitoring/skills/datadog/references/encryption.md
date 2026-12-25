# Datadog Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the Agent version and Datadog site (US1/EU1/US3/US5/AP1/GovCloud) in use.

Read this for: what Datadog says about telemetry at rest, Agent-to-intake TLS settings, Agent secrets handling, PQ exposure of the Agent and intake, actions.

## Storage encryption

- **Datadog SaaS:** "Data stored by Datadog is protected by encryption, access controls, and authentication", including data from third-party integrations. The data-security page names no algorithm, key hierarchy or rotation period (see `https://www.datadoghq.com/security/`, which it points to).
- **Customer-managed keys:** none found in the docs pages read. Treat Datadog-held telemetry as vendor-keyed [UNVERIFIED: no BYOK/HYOK statement found 2026-12-05].
- **Log Archives** are written to your own bucket (S3/Azure/GCS), so at-rest encryption there is your bucket's SSE/KMS setting (archive page located via search 2026-12-05, not fetched).
- **Agent host:** secrets in `datadog.yaml` and integration configs can be resolved at runtime through the secrets-management executable instead of being stored in plaintext. Agent logs obfuscate API keys, passwords and tokens before writing to disk.
- Local Agent HTTPS API and GUI bind to localhost and require a token readable only by the Agent user.

## Transport encryption

- **Agent to intake:** TLS over TCP by default; traffic is always Agent-initiated (Datadog never opens sessions back to the Agent).
- **Minimum version:** `min_tls_version: 'tlsv1.2'` (Agent v6/v7); older Agents before 6.39.0/7.39.0 used `force_tls_12: true`. Set it explicitly for PCI-style requirements.
- **Web UI/API:** "protected with TLS and HSTS". TLS versions and cipher suites are not stated on the pages read.
- **Proxy:** hosts without direct egress send through a proxy (`proxy:` settings); the proxy then decides the outbound TLS leg. GovCloud uses the Datadog Agent FIPS Proxy.
- **TLS library:** the core Agent is Go, so `crypto/tls` decides the client side.

## Post-quantum status

- Datadog documents the Agent's behavior (checked 2026-12-25): Agents 7.63.3 to 7.87 **disable** hybrid `X25519MLKEM768` by default, and 7.88.0 enables it by default. `GODEBUG=tlsmlkem=1` turns it on for 7.68.0 to 7.87, and `GODEBUG=tlsmlkem=0` turns it off on 7.88+. Set it for every Agent container, including the Cluster Agent.
- The larger ClientHello can span several TCP segments. Firewalls that drop it block the Agent from Datadog, so test before upgrading to 7.88.
- Intake side is Datadog-operated; whether intake endpoints accept the hybrid group is not documented. Test it.
- Harvest-now-decrypt-later exposure: logs, traces and RUM payloads in transit. At-rest data is symmetric (no PQ migration needed if AES), but the algorithm is not stated.

## Actions

1. Set `min_tls_version: 'tlsv1.2'` on every Agent (and remove legacy `force_tls_12`).
2. Use the secrets-management executable so no API/app keys or integration passwords sit in plaintext configs.
3. Scrub sensitive data on the host (log processing rules, APM obfuscation, Sensitive Data Scanner) before it leaves.
4. Test intake hybrid support per site: `openssl s_client -connect <intake-host>:443 -tls1_3 -groups X25519MLKEM768`; on the Agent, compare `datadog-agent diagnose --local --include connectivity-datadog-core-endpoints` with `GODEBUG=tlsmlkem=1` and `=0` (7.68+).
5. Keep any outbound proxy on OpenSSL 3.5+ or equivalent so it does not downgrade the leg to classical.
6. Encrypt Log Archive buckets with KMS keys you control.

## Verification gaps

- At-rest algorithm, key rotation and BYOK: not stated in the data-security docs as of 2026-12-05.
- Intake TLS 1.3 support, cipher suites and PQ groups: not stated as of 2026-12-05.

## Sources

- https://docs.datadoghq.com/agent/configuration/network/ (post-quantum section, fetched 2026-12-25)
- https://github.com/DataDog/datadog-agent/blob/main/CHANGELOG.rst (7.87.0 upgrade notes, fetched 2026-12-25)
- https://docs.datadoghq.com/data_security/agent/ (fetched 2026-12-05)
- https://docs.datadoghq.com/data_security/ (fetched 2026-12-05)
- https://docs.datadoghq.com/logs/log_configuration/archives/ (located via search 2026-12-05, not fetched)
- https://www.datadoghq.com/security/ (linked from data_security page, not fetched)

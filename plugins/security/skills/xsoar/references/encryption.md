# Cortex XSOAR Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (6.x on-prem, 8.x on-prem, or 8.x SaaS).

## Storage encryption

- **XSOAR 8 on-prem:** HTTPS certificates and private keys are stored as Kubernetes secrets. The vendor recommends host drive encryption for better at-rest protection; no built-in database encryption is described on that page.
- **XSOAR 6:** encryption at rest for the server database or Elasticsearch backend is not stated on the pages read; use volume encryption and follow the vendor's Elasticsearch security guidelines.
- **XSOAR 8 SaaS:** tenant at-rest encryption and BYOK are not stated on the pages read. [UNVERIFIED]
- Integration credentials: store them in credential objects / instance parameters, never in playbook inputs, lists or incident context.

## Transport encryption

- **XSOAR 6 supported ciphers:** TLS 1.2 and 1.3. TLS 1.2 suites: ECDHE-ECDSA-AES256-GCM-SHA384, ECDHE-RSA-AES256-GCM-SHA384, ECDHE-ECDSA-AES128-GCM-SHA256, and RSA key exchange AES128-GCM-SHA256 (no forward secrecy).
- **XSOAR 6 multi-tenant:** main account to host on 443 and host to tenant on 1850x use TLS 1.2 with a Cortex XSOAR self-signed certificate by default; authentication is an internal API key (no mTLS stated). You can supply your own certificate and key.
- **XSOAR 8 on-prem:** tenant HTTPS uses a self-signed certificate by default; TLS 1.2 and 1.3. Replace it with `sudo ./sbin/set_ssl_certificate --key <key> --cert <chain>` (key without passphrase). The certificate must cover cluster, API and external hostnames (SANs or wildcard), or engines, brokers and API clients fail hostname verification.
- Engines and integrations: outbound TLS is decided by the engine host and each integration's Docker image runtime.

## Post-quantum status

- No PQC support or roadmap found in Cortex XSOAR documentation as of 2026-12-05. The listed cipher suites are TLS 1.2 classical; TLS 1.3 groups are not documented. See the PQC section in `../SKILL.md`.

## Actions

1. Replace self-signed certificates (server, 8.x tenant, 6.x multi-tenant hosts) with CA-issued ones covering every hostname.
2. Where a fronting load balancer or proxy is used, disable the non-PFS RSA key-exchange suite and prefer TLS 1.3.
3. Encrypt server and engine host volumes; on 8.x on-prem restrict who can read Kubernetes secrets.
4. Keep engines and integration Docker images current; never set `insecure: true` outside a lab.

## Verification gaps

- Config keys to restrict TLS versions or ciphers; TLS 1.3 groups; database/Elasticsearch at-rest encryption; XSOAR 8 SaaS key management and FIPS status: not stated on the pages read as of 2026-12-05.

## Sources

- https://cortex-docs.paloaltonetworks.com/xsoar-6-administrator-guide/6.14/reference-docs/reference/supported-ciphers (fetched 2026-12-05)
- https://cortex-docs.paloaltonetworks.com/cortex-xsoar-6-multi-tenant-guides/6.14/configure-multi-tenant/configure-the-multi-tenant-deployment/main-account-to-tenant-communication-encryption (fetched 2026-12-05)
- https://cortex-docs.paloaltonetworks.com/cortex-xsoar-8-on-prem/8.12/install-cortex-xsoar/post-installation/https-with-a-signed-certificate (fetched 2026-12-05)
- https://cortex-docs.paloaltonetworks.com/xsoar-6-administrator-guide/6.13/onboard-cortex-xsoar/elasticsearch/elasticsearch-security/elasticsearch-general-security-guidelines (located via search 2026-12-05, not fetched)

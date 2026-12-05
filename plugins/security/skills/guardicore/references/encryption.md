# Akamai Guardicore Segmentation Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Guardicore product documentation is largely behind the customer portal; public Akamai pages say little about the product's own cryptography.

## Storage encryption

- **SaaS management (Centra):** Akamai's public pages read do not state at-rest encryption or customer-managed keys for Guardicore data (flow maps, process data, policy, labels) [UNVERIFIED].
- **On-prem management and aggregators:** database and disk encryption not stated in public docs [UNVERIFIED]. Treat the flow/process inventory as highly sensitive: it maps every workload.
- Akamai's PCI DSS whitepaper marks Requirement 3 (protect stored account data) as N/A for Guardicore Segmentation; it makes no claim about the product's own at-rest encryption.

## Transport encryption

- **Agent ↔ aggregator ↔ management:** TLS with certificates is expected, but ports, TLS versions and mutual-auth details are not in public Akamai docs [UNVERIFIED].
- **Management UI / API:** HTTPS; whether the SaaS console sits behind Akamai's PQ-enabled edge is not stated [UNVERIFIED]. Test it.
- **Workload traffic:** Guardicore does not encrypt workload-to-workload traffic. The PCI whitepaper marks Requirement 4 (strong cryptography in transmission) as N/A, and for Requirement 2.2.7 says the product "offers visibility to determine whether the communication is encrypted or not." Akamai's PQC readiness page: "Segmentation does not change the cryptography a legacy system uses."
- Use Guardicore policy to *enforce* that only encrypted ports and processes are allowed between tiers.

## Post-quantum status

- Akamai has deployed X25519MLKEM768 by default on its CDN client-to-edge and internal links; origin connections need customer action. None of this is stated for Guardicore agents, aggregators or management.
- No Guardicore Segmentation PQC support or roadmap found as of 2026-12-05. Details, inventory and verification: `references/pqc-security.md`.

## Actions

1. Keep aggregators and on-prem management on dedicated management segments; carry remote-site agent ↔ aggregator traffic over PQ-capable IPsec.
2. Use Guardicore's visibility map to list cleartext and classical-TLS-only east-west flows; that list is the encryption backlog.
3. Write deny rules for cleartext protocols between application tiers.
4. Test the management and aggregator endpoints with `openssl s_client -groups X25519MLKEM768` (OpenSSL 3.5+).
5. Encrypt exported flow and process data at rest (SIEM, backups).

## Verification gaps

- Agent/aggregator ports and TLS versions, management at-rest encryption, SaaS key management, FIPS: not stated in public Akamai documentation as of 2026-12-05.

## Sources

- https://www.akamai.com/site/en/documents/white-paper/2024/pci-whitepaper-akamai-guardicore-segmentation-revision.pdf (fetched 2026-12-05)
- https://www.akamai.com/blog/security/post-quantum-readiness-akamai-deployment (fetched 2026-12-05)
- https://www.akamai.com/blog/security/akamai-enables-post-quantum-cryptography-edge (located via search 2026-12-05, not fetched)
- https://techdocs.akamai.com/guardicore-platform-agent/docs/welcome (Guardicore Platform agent docs; located via search 2026-12-05, not fetched)

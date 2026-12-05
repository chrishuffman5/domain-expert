# Akamai Guardicore Segmentation and Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note (2026-12-05): Akamai's "Post-Quantum Readiness: What Akamai Has Deployed" page and the Guardicore Segmentation PCI DSS whitepaper were fetched; neither states PQC for Guardicore. Earlier sources located through search but not fetched: "Akamai enables post-quantum cryptography at the edge" (Aug 2025), "Defend against post-quantum harvest-now-decrypt-later with WAAP" (Nov 2025), "Post-quantum cryptography implementation considerations in TLS", and Guardicore Segmentation product briefs. None of the sources located covers PQC in the Guardicore Segmentation agent, aggregator, or management plane.

## 1. Quantum exposure inventory

| Guardicore surface | Public-key crypto | Risk type | Urgency |
|---|---|---|---|
| Agent ↔ Aggregator (flow reports, policy, enforcement state) | TLS + aggregator/agent certificates [UNVERIFIED mutual auth] | Harvest-now-decrypt-later (HNDL) on process-level flow data and policy | **High**. The data maps every workload and process |
| Aggregator ↔ Management server (Centra) | TLS | HNDL on aggregated visibility and policy | High |
| Management UI / REST API (SaaS or on-prem) | TLS + server certificate, API tokens | HNDL on admin sessions and tokens | Medium/high |
| Network sensor / deception server ↔ aggregator | TLS | HNDL on mirrored-traffic metadata and deception telemetry | Medium |
| Deception decoys (SSH/RDP/HTTP honeypots) | Decoy SSH host keys / TLS certs | Not a confidentiality asset, but realistic PQ KEX offers keep decoys believable | Low |
| SIEM/syslog/integrations | TLS of the exporter | HNDL on alerts and flow data | Medium |
| Agent installers and updates | Vendor code signing | Forgery later | Medium |

## 2. Vendor PQC status (as found 2026-12-04)

- **Akamai platform:** Akamai publishes PQC work for its edge (hybrid ML-KEM on client-to-edge and WAAP HNDL protection). Akamai states X25519MLKEM768 is deployed and enabled by default for client-to-edge and internal links, with origin connections needing customer action. Those statements are about the CDN/App & API Protector edge, **not** Guardicore Segmentation's control plane; the readiness page says only that "Segmentation does not change the cryptography a legacy system uses" (fetched 2026-12-05).
- **Guardicore agent/aggregator/management hybrid ML-KEM:** no documentation found. [UNVERIFIED]
- **ML-DSA certificates for aggregator/management:** none found. [UNVERIFIED]
- **Encryption of workload traffic:** Guardicore enforces allow/deny policy and does not encrypt the workload-to-workload data path. Akamai's PCI DSS whitepaper marks Requirement 4 (strong cryptography in transmission) N/A and says the product "offers visibility to determine whether the communication is encrypted or not" (fetched 2026-12-05).
- **SaaS management plane:** whether the Guardicore SaaS console is served through the Akamai edge with hybrid ML-KEM is unconfirmed. [UNVERIFIED] Test it (section 4).

## 3. Configuration and where PQC is decided

- **Agent TLS** is decided by the agent build per OS. **Aggregator/management TLS** is decided by the Guardicore appliance software (on-prem) or Akamai (SaaS). No customer-facing key-exchange group setting is documented. [UNVERIFIED]
- **Data-in-transit PQ protection** must come from the application or network layer: TLS 1.3 with X25519MLKEM768 (OpenSSL 3.5+, Go 1.24+, rustls) or PQ-capable IPsec (IKEv2 + ML-KEM, RFC 9370) on gateways. Use Guardicore policy to *enforce* that only those encrypted ports and processes are allowed. For example, allow 443 and deny cleartext 80/8080 between tiers.
- **On-prem aggregators** in remote sites: carry agent ↔ aggregator ↔ management traffic over PQ-capable site-to-site IPsec when it crosses untrusted networks.

## 4. Verification

```bash
# Management console / API and aggregator listener (OpenSSL 3.5+)
openssl s_client -connect <management-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -Ei 'Negotiated|group|Protocol'
openssl s_client -connect <aggregator-host>:<agent-port> -tls1_3 -groups X25519MLKEM768 </dev/null
# Failure with only the hybrid group offered = no hybrid support on that endpoint.
```

- Use Guardicore's own visibility map, or a Zeek/Suricata sensor (see the `zeek` and `suricata` skills), to build a list of east-west flows that are cleartext or classical-TLS-only. That list is the PQ migration backlog.

## 5. Interim hardening

- Keep aggregators and management on dedicated management segments, and segment them with Guardicore policy itself.
- Enforce TLS 1.3 / AES-256-GCM where configurable. Rotate API tokens and integration credentials.
- Shorten certificate lifetimes for on-prem management and aggregator certificates. Automate renewal (see the `pki` skill).
- Write policies that deny cleartext protocols between application tiers, so data-in-transit protection is mandatory and its algorithm can be upgraded centrally (crypto agility).
- Treat exported flow and process data as sensitive. Encrypt it at rest with AES-256.

## 6. Gaps and roadmap

- No Guardicore Segmentation PQC support or roadmap found. [UNVERIFIED]
- Ports and mutual-auth details of agent ↔ aggregator channels were not reached in this pass. [UNVERIFIED]

## Sources

- https://www.akamai.com/blog/security/post-quantum-readiness-akamai-deployment (fetched 2026-12-05)
- https://www.akamai.com/site/en/documents/white-paper/2024/pci-whitepaper-akamai-guardicore-segmentation-revision.pdf (fetched 2026-12-05)
- https://www.akamai.com/blog/security/2025/aug/akamai-enables-post-quantum-cryptography-edge (located via search 2026-12-04, not fetched)
- https://www.akamai.com/blog/security/2025/nov/defend-post-quantum-harvest-now-decrypt-later-waap (located via search 2026-12-04, not fetched)
- https://www.akamai.com/blog/security/post-quantum-cryptography-implementation-considerations-tls (located via search 2026-12-04, not fetched)
- https://akamai.com/content/dam/site/es/documents/product-brief/2024/akamai-guardicore-segmentation.pdf (located via search 2026-12-04, not fetched)
- https://www.rfc-editor.org/rfc/rfc9370 — IKEv2 multiple key exchanges (IETF; not fetched)
- Standards primer: see the `pki` and `overview` skills.

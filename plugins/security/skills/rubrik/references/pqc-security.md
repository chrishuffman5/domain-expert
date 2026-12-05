# Rubrik: Post-Quantum Cryptography Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note (2026-12-05): web searches for Rubrik PQC, ML-KEM and quantum-safe content, including searches restricted to rubrik.com and docs.rubrik.com, returned no Rubrik product, documentation or blog page on PQC. Status: No PQC statement found in Rubrik's public website or public documentation as of 2026-12-05. CDM release notes sit behind the Rubrik support portal login and were not checked.

## 1. Quantum exposure inventory

| Channel | Public-key use | Quantum risk | Priority |
|---|---|---|---|
| Rubrik Security Cloud (SaaS) to on-prem CDM clusters and cloud-native workloads | TLS key exchange and certificates | Harvest-now-decrypt-later (HNDL) on metadata and control traffic | High |
| Inter-node traffic inside a CDM cluster | mTLS | HNDL only if an attacker can record the cluster network | Medium |
| Replication between clusters / to Rubrik Cloud Vault | TLS | HNDL of full snapshot data | Urgent for long retention |
| Archival to object storage (S3, Azure Blob, GCS, NFS) | HTTPS to provider endpoint | HNDL of archived snapshots, often retained for years | Urgent |
| Encryption at rest | AES-256; keys from Rubrik key management or external KMS (KMIP) | AES-256 fine; KMIP TLS and any RSA wrapping are the exposure | High |
| Backup agents (RBS) on hosts | TLS to cluster | HNDL of agent streams | High |
| API / UI | TLS server certificates, service-account tokens | HNDL on admin sessions; token forgery later | Medium |

Archive and replication targets carry the longest retention, so they are the first priority.

## 2. Vendor PQC status

- Hybrid or pure ML-KEM key exchange: no PQC statement found in Rubrik public docs or blog as of 2026-12-05.
- ML-DSA / SLH-DSA certificates or signatures: no PQC statement found in Rubrik public docs or blog as of 2026-12-05.
- FIPS 140-3: Rubrik markets FIPS-validated encryption for CDM; no public statement found that any validated module includes FIPS 203/204 algorithms as of 2026-12-05.
- Roadmap: none found. Ask your Rubrik account team for a written PQC roadmap and record it as vendor-risk evidence (see the `grc` skill).

## 3. Configuration (where PQC is actually decided)

No Rubrik PQC setting exists that we could confirm, so control the inherited legs:

1. **Archival to cloud**: the provider endpoint decides what is offered; AWS KMS, ACM and Secrets Manager endpoints accept hybrid ML-KEM, and googleapis.com endpoints use hybrid ML-KEM, but the Rubrik client must also offer it [UNVERIFIED for Rubrik's client stack]. Prefer private connectivity (VPC endpoints, Private Link) for archive traffic.
2. **External KMS**: put key custody in a KMS whose own master keys are AES-256 and whose API endpoint supports hybrid ML-KEM; see the `vault` skill and cloud KMS skills.
3. **Replication**: run replication over a network path you control (private WAN or IPsec tunnel on a PQC-capable gateway) so the classical TLS session is not exposed on the internet. See the `vpn` skill (networking plugin) for PQC IKEv2.
4. **Security Cloud access**: admin browsers (Chrome, Edge, Firefox) already offer X25519MLKEM768; whether Rubrik's SaaS edge accepts it is testable with section 4.

## 4. Verification

```bash
# Test a Rubrik Security Cloud tenant or CDM cluster endpoint (OpenSSL 3.5+ client).
# "Negotiated group: X25519MLKEM768" means hybrid PQC; a handshake failure means not offered.
openssl s_client -connect <tenant>.my.rubrik.com:443 -groups X25519MLKEM768 -brief </dev/null
openssl s_client -connect cdm-node.example.com:443 -groups X25519MLKEM768 -brief </dev/null

# Archival / replication legs: capture ClientHello from the cluster and look for codepoint 0x11ec
tshark -i eth0 -Y 'tls.handshake.type == 1' -T fields -e ip.dst -e tls.handshake.extensions_supported_group
```

If the ClientHello from the cluster never lists 0x11ec, Rubrik's client stack is classical regardless of what the far end supports.

## 5. Interim hardening

- Keep AES-256 encryption at rest with external KMS; never store keys with the data.
- Segment cluster, replication and archive networks; use private links for cloud archival.
- Keep immutable copies and Rubrik Cloud Vault isolation; they protect recoverability, not confidentiality.
- Shorten archive retention where regulation allows; data that is deleted cannot be decrypted later.
- Record each SLA Domain's longest retention in your crypto inventory to rank PQC exposure.

## 6. Gaps and roadmap

- No PQC roadmap statement found in Rubrik public sources as of 2026-12-05; support-portal release notes not checked.
- Unknown TLS stack inside CDM and RBS agents, so the inherited PQC path cannot be stated [UNVERIFIED].

## 7. Sources

- Searches for Rubrik PQC (2026-12-04 and 2026-12-05, including rubrik.com/docs.rubrik.com-restricted) returned no Rubrik-owned PQC page; the Rubrik skill's existing architecture reference covers AES-256, external KMS and inter-node mTLS.
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (verified by another agent in this project, 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (standards; see the `overview` skill's PQC reference)

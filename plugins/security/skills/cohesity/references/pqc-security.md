# Cohesity: Post-Quantum Cryptography Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared fetch and search budgets ran out during this pass. Cohesity's PQC pages were located by search (titles and URLs below) but not read. Claims that rest only on a page title are cited as such; everything more specific is [UNVERIFIED].

## 1. Quantum exposure inventory

| Channel | Public-key use | Quantum risk | Priority |
|---|---|---|---|
| Cluster-to-cluster replication | TLS | Harvest-now-decrypt-later (HNDL) of full snapshot data | Urgent for long retention |
| FortKnox cyber vault (Cohesity-managed cloud vault) | TLS from source cluster; source compresses and encrypts before sending | HNDL on transport; data already AES-256 encrypted end to end, so the key-wrapping path is what matters | High |
| CloudArchive / CloudTier to object storage | HTTPS to provider endpoint | HNDL of archived data retained for years | Urgent |
| Encryption at rest (SpanFS) | AES-256; Cohesity-managed keys or customer-managed via KMS (KMIP / cloud KMS) | AES-256 fine; KMS channel and any RSA wrapping are the exposure | High |
| Helios SaaS management plane | TLS between clusters and Helios; admin sessions | HNDL on control/metadata traffic | Medium |
| Agents (physical, database) and SmartFiles protocols (SMB3, NFS with Kerberos, S3) | TLS / Kerberos / SMB3 encryption | Kerberos and SMB3 session keys are symmetric-derived; S3 uses TLS | Medium |
| UI / REST API | TLS certificates, API keys | HNDL on admin sessions | Medium |

## 2. Vendor PQC status

- Cohesity published "The Cohesity post-quantum cryptography strategy" (blog, December 2024) (located via search, not read).
- Cohesity NetBackup 11.0 (March 2025) was launched with what Cohesity and the press called "quantum-proof encryption" (Cohesity blog "Cohesity NetBackup 11.0: protecting data from the cyber threats of today and tomorrow"; Blocks and Files, "Cohesity launches NetBackup 11 with quantum-proof encryption") (located via search, not read). The algorithms and channels covered are [UNVERIFIED].
- NetBackup 11.1 and 11.2 documentation includes "Managing post-quantum cryptography (PQC) mode from the deduplication shell" for the MSDP deduplication pool (located via search, not read). The shell commands and defaults are [UNVERIFIED]; read that page before configuring.
- Cohesity DataProtect (the SpanFS platform this skill covers) and Helios: no PQC feature statement found [UNVERIFIED]. Do not assume NetBackup PQC features apply to DataProtect; they are separate code bases after the Veritas merger.
- ML-DSA certificates, FIPS 140-3 validation of PQC modules: no statement found [UNVERIFIED].

## 3. Configuration

1. **NetBackup estates**: upgrade to 11.0+ for the PQC capability, then follow the 11.x "PQC mode" page for MSDP [UNVERIFIED commands; do not guess them].
2. **DataProtect replication and FortKnox**: no confirmed PQC toggle. Carry replication over a network path you control (private WAN, or an IPsec tunnel terminated on a PQC-capable gateway; see the `vpn` skill in the networking plugin).
3. **Cloud archive**: prefer private connectivity to the object store. PQC on that leg needs both the Cohesity client and the provider endpoint to offer ML-KEM [UNVERIFIED for Cohesity's client].
4. **KMS**: hold keys in an external KMS whose master keys are AES-256 and whose API supports hybrid ML-KEM TLS (AWS KMS endpoints do); see the `vault` skill and cloud KMS skills.

## 4. Verification

```bash
# Cluster UI/API and Helios (OpenSSL 3.5+ client). "Negotiated group: X25519MLKEM768" = hybrid PQC.
openssl s_client -connect cohesity-vip.example.com:443 -groups X25519MLKEM768 -brief </dev/null
openssl s_client -connect helios.cohesity.com:443 -groups X25519MLKEM768 -brief </dev/null

# Replication / archive / NetBackup legs: capture ClientHellos and look for codepoint 0x11ec
tshark -i eth0 -Y 'tls.handshake.type == 1' -T fields -e ip.dst -e tls.handshake.extensions_supported_group
```

A packet capture from the source cluster is the only way to prove what the replication client offers; a server-side test only proves what the far end accepts.

## 5. Interim hardening

- Keep AES-256 at rest with customer-managed keys in an external KMS.
- Keep DataLock/WORM and FortKnox isolation; they preserve recoverability, not confidentiality.
- Segment replication networks; avoid internet-routed replication without a tunnel.
- Rank protection groups by longest retention in your crypto inventory; archives past 2030 go first.

## 6. Gaps and roadmap

- DataProtect/Helios PQC scope and timeline [UNVERIFIED].
- Exact NetBackup 11 PQC algorithms (ML-KEM parameter set, hybrid or pure) [UNVERIFIED].

## 7. Sources

- https://www.cohesity.com/blogs/the-cohesity-post-quantum-cryptography-strategy/ (located via search 2026-12-04, not fetched)
- https://www.cohesity.com/blogs/cohesity-netbackup-11-0-protecting-data-from-the-cyber-threats-of-today-and-tomorrow/ (located via search 2026-12-04, not fetched)
- https://docs.cohesity.com/docs/netbackup/11.2/25074086-172090016-0/v168536229-172090016 ("Managing post-quantum cryptography (PQC) mode from the deduplication shell"; located via search 2026-12-04, not fetched)
- https://www.blocksandfiles.com/public-cloud/2025/03/26/cohesity-launches-netbackup-11-with-quantum-proof-encryption/1601511 (secondary, located via search 2026-12-04, not fetched)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (verified by another agent in this project, 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (standards; see the `overview` skill's PQC reference)

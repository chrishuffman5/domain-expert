# Cohesity: Post-Quantum Cryptography Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note (2026-12-05): the Cohesity PQC strategy blog, the NetBackup 11.0 launch blog and the NetBackup 11.2 MSDP PQC mode page were read. None of them names an ML-KEM parameter set.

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

- Cohesity published "The Cohesity post-quantum cryptography strategy" (blog, byline December 12, 2024; fetched 2026-12-05). Its four steps are "monitor, extend, adopt, and wait": AES-256 at rest, a migration in progress to 4096-bit RSA/Diffie-Hellman keys to extend classical lifetime, and adoption of PQC once implemented in FIPS 140-3 certified libraries, targeting full PQC support by 2030. It names no product release and no specific PQC algorithm.
- Cohesity NetBackup 11.0 (March 2025): the launch blog says "NetBackup 11 introduces quantum-resistant encryption" against harvest-now/decrypt-later, with AES unchanged (fetched 2026-12-05); press called it "quantum-proof encryption" (Blocks and Files, secondary). The blog names no algorithm, channel list or default state [UNVERIFIED: channels beyond MSDP].
- NetBackup 11.2 "Managing post-quantum cryptography (PQC) mode from the deduplication shell" (fetched 2026-12-05): on a WORM storage server (MSDP), PQC mode allows "use of the PQC algorithm in TLS 1.3 Hybrid Key Exchange". NetBackup "uses the OQS provider" (Open Quantum Safe), which Cohesity itself notes is "currently widely used in experimental and research environments". "PQC mode can be enabled only if FIPS mode is disabled." The page does not state the default or the group name.
- Cohesity DataProtect (the SpanFS platform this skill covers), FortKnox and Helios: no PQC feature statement found in the Cohesity PQC strategy blog as of 2026-12-05 (DataProtect release notes not checked). Do not assume NetBackup PQC features apply to DataProtect; they are separate code bases after the Veritas merger.
- ML-DSA certificates: no statement found in the pages above as of 2026-12-05. FIPS: NetBackup PQC mode and FIPS mode are mutually exclusive, and the OQS provider is not a FIPS-validated module, so NetBackup PQC is not a FIPS 140-3 control.

## 3. Configuration

1. **NetBackup estates (MSDP WORM storage server)**: log in over SSH as `msdpadm` to the deduplication shell and run `setting PQC status`, then `setting PQC enable` (`setting PQC disable` to revert). FIPS mode must be off first. Weigh that the OQS provider is research-grade by Cohesity's own description; document the FIPS trade-off for auditors. The page was read for 11.2; earlier 11.x availability is [UNVERIFIED].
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
- NetBackup 11.2 MSDP uses hybrid TLS 1.3 key exchange (vendor doc); the exact ML-KEM parameter set and group name are not stated [UNVERIFIED]. Verify with the packet capture above.

## 7. Sources

- https://www.cohesity.com/blogs/the-cohesity-post-quantum-cryptography-strategy/ (fetched 2026-12-05)
- https://www.cohesity.com/blogs/cohesity-netbackup-11-0-protecting-data-from-the-cyber-threats-of-today-and-tomorrow/ (fetched 2026-12-05)
- https://docs.cohesity.com/docs/netbackup/11.2/25074086-172090016-0/v168536229-172090016 ("Managing post-quantum cryptography (PQC) mode from the deduplication shell"; fetched 2026-12-05)
- https://www.blocksandfiles.com/public-cloud/2025/03/26/cohesity-launches-netbackup-11-with-quantum-proof-encryption/1601511 (secondary, located via search 2026-12-04, not fetched)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (verified by another agent in this project, 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (standards; see the `overview` skill's PQC reference)

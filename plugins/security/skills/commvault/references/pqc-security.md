# Commvault: Post-Quantum Cryptography Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared fetch and search budgets ran out during this pass. Commvault's PQC pages were located by search (titles and URLs below) but not read. Claims that rest only on a page title are cited as such; everything more specific is [UNVERIFIED].

## 1. Quantum exposure inventory

| Channel | Public-key use | Quantum risk | Priority |
|---|---|---|---|
| CommServe to MediaAgent to client (CVD/firewall tunnels) | TLS key exchange, component certificates | Harvest-now-decrypt-later (HNDL) of backup streams and control traffic | Urgent |
| Auxiliary copies / replication to DR site or cloud library | TLS | HNDL of full data sets kept for years | Urgent |
| Cloud libraries (S3, Azure Blob, GCS) and Metallic / Commvault Cloud SaaS | HTTPS to provider or SaaS edge | HNDL of archived data | Urgent for long retention |
| Data encryption | AES-256 in the MediaAgent or client; keys in the CommServe database or an external KMS | AES-256 fine; KMS channel and any RSA wrapping are the exposure | High |
| Web console, Command Center, REST API | TLS server certificates, tokens | HNDL on admin sessions; forgery later | Medium |
| Cleanroom Recovery / Cloud Rewind cloud provisioning | Cloud API TLS (SDK) | HNDL of credentials and config | Medium |

## 2. Vendor PQC status

- Commvault published "Future-Proofing Your Data: Post-Quantum Cryptography and Beyond" (blog) and a "post quantum cryptography" explainer page (located via search, not read).
- On 2025-06-09 Commvault announced new post-quantum cryptography capabilities, which press coverage describes as adding support for the HQC algorithm (Commvault press release on Nasdaq; SiliconANGLE "Commvault expands post-quantum cryptography support HQC algorithm") (located via search, not read).
- Earlier 2025 releases reportedly added NIST PQC algorithms (CRYSTALS-Kyber/ML-KEM, CRYSTALS-Dilithium/ML-DSA, SPHINCS+/SLH-DSA, FALCON) for data in transit between Commvault components, as an opt-in setting [UNVERIFIED: release number, algorithm list, defaults, which channels].
- HQC is a NIST-selected backup KEM (March 2025) but has no final FIPS standard yet, so it cannot be FIPS-validated; treat it as defense in depth, not a compliance control [UNVERIFIED as of 2026-12 standard status].
- FIPS 140-3 validation covering Commvault's PQC algorithms: no statement found [UNVERIFIED].

## 3. Configuration

1. Read the Commvault documentation page for the PQC setting in your Commvault Cloud / Platform Release before enabling; the setting name is [UNVERIFIED] and is not reproduced here.
2. Enable PQC on the channels that carry backup data first (client to MediaAgent, MediaAgent to library, aux copy), then CommServe control traffic.
3. Prefer ML-KEM (FIPS 203) for compliance reporting; use HQC only as an additional layer if Commvault offers it in combination [UNVERIFIED].
4. Cloud libraries: PQC on the object-storage leg needs both the MediaAgent's TLS client and the provider endpoint; prefer private connectivity.
5. KMS: use an external KMS with AES-256 master keys and an API endpoint that supports hybrid ML-KEM (AWS KMS does); see the `vault` skill and cloud KMS skills.

## 4. Verification

```bash
# Web console / Command Center / REST API (OpenSSL 3.5+ client).
openssl s_client -connect commserve.example.com:443 -groups X25519MLKEM768 -brief </dev/null

# Component traffic: Commvault's own PQC may not use standard TLS group codepoints,
# so confirm in Commvault job/communication logs as documented by Commvault [UNVERIFIED].
# For standard TLS legs (cloud libraries), capture ClientHellos and look for codepoint 0x11ec:
tshark -i eth0 -Y 'tls.handshake.type == 1' -T fields -e ip.dst -e tls.handshake.extensions_supported_group
```

## 5. Interim hardening

- Keep AES-256 encryption with keys outside the CommServe where possible (external KMS).
- Use network topologies/firewall tunnels over segmented networks; avoid internet-routed aux copies without a tunnel.
- Keep WORM/immutable storage and Cleanroom isolation; they preserve recoverability, not confidentiality.
- Rank storage policies and plans by longest retention in your crypto inventory; archive copies past 2030 go first.

## 6. Gaps and roadmap

- Exact release, setting name, default state and scope of Commvault PQC [UNVERIFIED].
- PQC on Metallic / Commvault Cloud SaaS endpoints [UNVERIFIED].
- ML-DSA component certificates [UNVERIFIED].

## 7. Sources

- https://www.commvault.com/blogs/future-proofing-your-data-post-quantum-cryptography-and-beyond (located via search 2026-12-04, not fetched)
- https://www.commvault.com/explore/post-quantum-cryptography (located via search 2026-12-04, not fetched)
- https://www.nasdaq.com/press-release/commvault-unveils-new-post-quantum-cryptography-capabilities-help-customers-protect (vendor press release, located via search 2026-12-04, not fetched)
- https://siliconangle.com/2025/06/09/commvault-expands-post-quantum-cryptography-support-hqc-algorithm (secondary, located via search 2026-12-04, not fetched)
- https://thequantuminsider.com/2025/06/09/commvault-unveils-new-post-quantum-cryptography-capabilities/ (secondary, located via search 2026-12-04, not fetched)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (verified by another agent in this project, 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (standards; see the `overview` skill's PQC reference)

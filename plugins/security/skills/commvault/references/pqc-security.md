# Commvault: Post-Quantum Cryptography Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note (2026-12-05): the Commvault documentation page "Enabling Post Quantum Cryptography" (v11 / 11.46) and the 2025-06-09 press release were read.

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

- Commvault published "Future-Proofing Your Data: Post-Quantum Cryptography and Beyond" (blog) and a "post quantum cryptography" explainer page (located via search, not fetched).
- On 2025-06-09 Commvault announced support for HQC (Hamming Quasi-Cyclic), adding to "CRYSTALS-Kyber, CRYSTALS-Dilithium, SPHINCS+, and FALCON" supported since August 2024 under its crypto-agility framework, "immediately available to all Commvault Cloud customers running software version CPR 2024 (11.36) and later", configured "often using a checkbox configuration", and described as helping "fortify network tunnels" (press release, fetched 2026-12-05).
- The "Enabling Post Quantum Cryptography" doc (fetched 2026-12-05) covers the CommServe, Web Server, MediaAgent and client computers (Windows and Linux) in a CommCell. It documents only `kyber1024` (KEM) and `dilithium3` (certificates); it does not mention ML-KEM, SPHINCS+, FALCON or HQC settings, and it does not state the default (treat it as off until the settings are added). PQC "is supported only for fresh CommCell installations."
- Algorithm naming: `kyber1024` and `dilithium3` are the pre-standard CRYSTALS names. Whether Commvault's implementation matches final FIPS 203 ML-KEM-1024 / FIPS 204 ML-DSA-65 is not stated, and whether the KEM is used pure or hybrid with a classical exchange is not stated [UNVERIFIED].
- HQC is a NIST-selected backup KEM (March 2025) with no final FIPS standard as of this writing, so it cannot be FIPS-validated; treat it as defense in depth, not a compliance control [UNVERIFIED: NIST HQC draft standard status as of 2026-12].
- FIPS 140-3 validation covering Commvault's PQC algorithms: no FIPS statement on the "Enabling Post Quantum Cryptography" page or in the HQC press release as of 2026-12-05.

## 3. Configuration

1. PQC is a build-time decision: per the doc, it is "supported only for fresh CommCell installations". Install the CommServe first and "ensure that no clients are installed and communicating with the CommCell yet."
2. On Windows machines that will host the CommServe, Web Server or Command Center, add DWORD `MaxRequestBytes` = 30720 and `MaxFieldLength` = 30720 under `HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\HTTP\Parameters` and reboot (larger PQC certificates/headers).
3. On the CommServe, add additional settings (category Session, type String): `sPostQuantumKEM` = `kyber1024` and `sPostQuantumCerts` = `dilithium3`. Restart CommServe services so the CA is renewed and new certificates are generated; then install clients, which come up in PQC mode only after the CommServe has it.
4. For compliance reporting, record the algorithms exactly as configured (`kyber1024`, `dilithium3`); do not relabel them as ML-KEM/ML-DSA without vendor confirmation. Treat HQC as an additional layer only; no HQC setting is shown on the doc page [UNVERIFIED how HQC is enabled].
5. Cloud libraries: PQC on the object-storage leg needs both the MediaAgent's TLS client and the provider endpoint; prefer private connectivity.
6. KMS: use an external KMS with AES-256 master keys and an API endpoint that supports hybrid ML-KEM (AWS KMS does); see the `vault` skill and cloud KMS skills.

## 4. Verification

```bash
# Web console / Command Center / REST API (OpenSSL 3.5+ client).
openssl s_client -connect commserve.example.com:443 -groups X25519MLKEM768 -brief </dev/null

# Component certificates: the doc's check is to decode the certificates and confirm the
# signature algorithm. Default folder Base/certificates; Linux clients 11.44+:
#   /var/opt/commvault/Instance00X/appdata/certificates
# (Decoding Dilithium certificates needs a tool that knows the OID, e.g. OpenSSL with the OQS provider.)
# Component KEM traffic: no log-based check is documented; Commvault's PQC may not use
# standard TLS group codepoints [UNVERIFIED].
# For standard TLS legs (cloud libraries), capture ClientHellos and look for codepoint 0x11ec:
tshark -i eth0 -Y 'tls.handshake.type == 1' -T fields -e ip.dst -e tls.handshake.extensions_supported_group
```

## 5. Interim hardening

- Keep AES-256 encryption with keys outside the CommServe where possible (external KMS).
- Use network topologies/firewall tunnels over segmented networks; avoid internet-routed aux copies without a tunnel.
- Keep WORM/immutable storage and Cleanroom isolation; they preserve recoverability, not confidentiality.
- Rank storage policies and plans by longest retention in your crypto inventory; archive copies past 2030 go first.

## 6. Gaps and roadmap

- No documented upgrade path for existing CommCells (fresh installs only), and no documented default state (2026-12-05 doc).
- No log-based verification of the negotiated KEM is documented.
- PQC on Metallic / Commvault Cloud SaaS endpoints: not addressed in the press release or doc page [UNVERIFIED].
- Component certificates use `dilithium3` per the doc; equivalence to final FIPS 204 ML-DSA is not stated [UNVERIFIED].

## 7. Sources

- https://documentation.commvault.com/v11/software/enabling_post_quantum_cryptography.html ("Enabling Post Quantum Cryptography", fetched 2026-12-05)
- https://www.prnewswire.com/news-releases/commvault-unveils-new-post-quantum-cryptography-capabilities-to-help-customers-protect-data-from-a-new-generation-of-security-threats-302476029.html (vendor press release, fetched 2026-12-05)
- https://www.commvault.com/blogs/future-proofing-your-data-post-quantum-cryptography-and-beyond (located via search 2026-12-04, not fetched)
- https://www.commvault.com/explore/post-quantum-cryptography (located via search 2026-12-04, not fetched)
- https://www.nasdaq.com/press-release/commvault-unveils-new-post-quantum-cryptography-capabilities-help-customers-protect (vendor press release mirror, same text as PR Newswire)
- https://siliconangle.com/2025/06/09/commvault-expands-post-quantum-cryptography-support-hqc-algorithm (secondary, located via search 2026-12-04, not fetched)
- https://thequantuminsider.com/2025/06/09/commvault-unveils-new-post-quantum-cryptography-capabilities/ (secondary, located via search 2026-12-04, not fetched)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (verified by another agent in this project, 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (standards; see the `overview` skill's PQC reference)

# Pure Storage FlashArray / FlashBlade Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Note: purestorage.com and blog.purestorage.com URLs now redirect to everpuredata.com domains.

## Storage encryption

- **FlashArray D@RE: AES-256**, described as invisible to the customer and requiring zero management (no customer switch is documented in the white paper read).
- Key hierarchy (three layers): **Data Encryption Key** wrapped ("armored") by the **Array Key** using AES-256 key wrap; **SSD Access Key** per drive; the Array Key (KEK) is distributed across SSDs with a secret-sharing algorithm, rotated every 24 hours and on configuration change. Recreating access keys needs half the drives plus two; no single SSD holds a full key; keys never appear on any array interface. Keys also sit in DRAM and are lost at power-off.
- **All wrapping is symmetric (AES-256 key wrap); no RSA key wrap is described.**
- Optional **external KMIP key server**: revoking the remote key and powering off locks the array.
- Validation: FIPS 140-2 certified (NIST cert #2467), NIAP/Common Criteria validated (white paper, © 2018).
- FlashBlade at-rest details were not read [UNVERIFIED: same scheme assumed].

## Transport encryption

- Management GUI/REST (HTTPS) and CLI (SSH): TLS versions and suites are not stated in the white paper read. Pure's CSR blog lists TLS 1.2+ for Pure products.
- **Replication:** the white paper does not cover it. Pure documents encrypted replication from FlashArray to Pure Cloud Block Store (blog, located via search, not fetched); native encryption on array-to-array async/ActiveDR/ActiveCluster links is [UNVERIFIED]. Encrypt the link (IPsec/MACsec) until confirmed.
- Pure1 phone-home: outbound HTTPS 443 to `pure1.purestorage.com`.
- FlashBlade data protocols: S3 over TLS, NFS Kerberos, SMB 3 encryption.
- KMIP: mTLS to the key server.

## Post-quantum status

- No Pure Storage PQC statement found. D@RE and key wraps are AES-256 (symmetric, not Shor-exposed). FIPS 140-2 cert #2467 predates FIPS 203/204, so it covers classical algorithms only. Exposure is replication, KMIP, management TLS/SSH, Pure1 and FlashBlade S3. Details: `pqc-security.md`.

## Actions

1. Encrypt or isolate every replication link; do not assume native encryption.
2. If using an external KMIP server, isolate it and keep its certificates short-lived; confirm it offers hybrid ML-KEM when the array does.
3. Restrict management to TLS 1.2+ (1.3 where Purity allows) and test with `openssl s_client -groups X25519MLKEM768`.
4. Ask Pure for the current FIPS 140-3 status and PQC roadmap; record it in the crypto inventory.

## Verification gaps

- Management/replication TLS settings, FlashBlade at-rest design, and current (post-2018) validation certificates were not read; Purity docs on support.purestorage.com sit behind a login (2026-12-05).

## Sources

- Pure Storage, FlashArray Data Security and Compliance white paper: https://www.everpuredata.com/content/dam/pdf/en/white-papers/wp-flasharray-data-security-and-compliance.pdf (fetched 2026-12-05; redirected from https://www.purestorage.com/content/dam/purestorage/pdf/whitepapers/FlashArray-Data-Security-and-Compliance.pdf)
- Pure Storage, FIPS 140-2 Certification and Common Criteria: https://support.purestorage.com/FlashArray/FlashArray_Security/FlashArray_Certifications_and_Compliance/FIPS-140-2_Certification_and_Common_Criteria_Submission_for_Pure_Storage (located via search 2026-12-05, not fetched)
- Pure Storage blog, Encrypted Replication from FlashArray to Pure Cloud Block Store: https://blog.purestorage.com/purely-technical/encrypted-replication-from-flasharray-to-pure-cloud-block-store/ (located via search 2026-12-05, not fetched)
- Pure Storage blog, How to Generate a CSR: https://blog.everpuredata.com/purely-educational/how-to-generate-a-csr/ (fetched 2026-12-05 by the PQC pass)

# Training Datasets: Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the platform and library versions you use. Each claim is sourced from the vendor of that platform only.

## Storage encryption (datasets at rest)

Dataset formats (JSONL, Arrow, Parquet) carry no encryption; protection comes from where the files sit.

- **OpenAI (files left from the shut-down fine-tuning service):** customer data encrypted at rest with AES-256; data submitted for fine-tuning is retained until you delete the files; API data is not used for training by default. No customer-managed key option is stated on the enterprise-privacy page.
- **Hugging Face Hub:** private repositories, access tokens, resource groups (advanced access control), MFA, commit signatures, and malware/pickle/secrets scanning; SOC 2 Type 2 and GDPR. Storage regions (US, EU) are a Team/Enterprise feature; other users' repositories are always stored in the US. No at-rest encryption statement on the security or storage-regions pages.
- **Hugging Face `datasets` local cache:** files are downloaded and cached as Arrow tables on local disk with no stated encryption: rely on disk encryption and file permissions.
- **Google Vertex AI tuning:** Vertex AI documents customer-managed encryption keys (CMEK) for its resources; check the CMEK page for which tuning resources are covered before relying on it. Gemini API (`ai.google.dev`) tuning storage is not described on the pages this skill cites.
- **Unsloth / TRL:** local libraries; datasets stay wherever you put them. No storage of their own.

## Transport encryption (download and upload integrity)

- **OpenAI:** TLS 1.2+ between customers and OpenAI, and between OpenAI and its service providers.
- **Hugging Face `load_dataset()`:** verifies the number of splits, samples per split and the list of downloaded files; SHA256 checksums of downloaded files are verified but **disabled by default**. A mismatch raises an error; `verification_mode="no_checks"` skips all checks. Hub git access also works over SSH.
- **Google:** `*.googleapis.com` endpoints (Vertex AI) offer hybrid ML-KEM TLS (see the PQC section of SKILL.md for the source).
- No platform documents a signed manifest for training files; integrity beyond TLS is yours to record.

## Post-quantum status

- Long-lived training corpora are a harvest-now-decrypt-later target. Google states `*.googleapis.com` offers hybrid ML-KEM; for other clouds' KMS endpoints see the `cloud-platforms` skills. OpenAI and Hugging Face publish no PQ TLS statement on the pages read.
- Client side: upload from runtimes on OpenSSL 3.5+ (offers `X25519MLKEM768` by default); Python inherits the linked OpenSSL.
- ML-DSA dataset-signing tooling is not confirmed for any covered platform [UNVERIFIED]; Hub commit signing is documented, but its algorithms were not checked.

## Actions

1. Keep raw and prepared datasets in private, access-controlled storage (private Hub repos with scoped access tokens and resource groups; bucket IAM; CMEK where offered).
2. Record a SHA-256 manifest for every dataset version you train on; when loading from the Hub, turn on checksum verification instead of relying on the default.
3. Delete leftover OpenAI training files; they are retained until you delete them.
4. Pick the Hub storage region (Team/Enterprise) to match data-residency rules before the first upload.
5. Run upload/download clients on OpenSSL 3.5+ and don't pin classical TLS groups.

## Verification gaps

- Exact `verification_mode` enum values and default name not shown on the conceptual page (see the `load_dataset` reference).
- At-rest encryption of Hugging Face Hub storage; OpenAI customer-managed keys; Gemini API tuning-data storage; Vertex AI CMEK coverage of tuning jobs (CMEK page located, not fetched).

## Sources

- https://openai.com/enterprise-privacy/ (OpenAI; fetched 2026-12-05)
- https://huggingface.co/docs/hub/security (Hugging Face Hub; fetched 2026-12-05)
- https://huggingface.co/docs/hub/storage-regions (Hugging Face Hub; fetched 2026-12-05)
- https://huggingface.co/docs/datasets/en/about_dataset_load (Hugging Face `datasets`; fetched 2026-12-05)
- https://huggingface.co/docs/datasets/en/package_reference/loading_methods (located via search 2026-12-05, not fetched)
- https://docs.cloud.google.com/vertex-ai/docs/general/cmek (Google; located via search 2026-12-05, not fetched)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (Google; fetched 2026-12-04 by an earlier agent)

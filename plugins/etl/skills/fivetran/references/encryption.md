# Fivetran Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your plan and deployment model. Fivetran is SaaS; "storage" here means the credentials and temporary sync data Fivetran holds.

## Storage encryption

- **Credentials** (dashboard form or REST API payload) are encrypted with Fivetran KMS on GCP and stored in the Fivetran production database; with a customer-managed key (CMK) they are first encrypted by your external KMS. The Secure Credentials Service decrypts them per sync.
- **Temporary sync data**: each sync job generates a data key and encrypts source data during extract. The data key is encrypted by the Secure Credentials Service with Fivetran KMS (and by your CMK first, if enabled); the encrypted data and wrapped key are written to a storage bucket.
- **CMK**: Business Critical plan only. Supported KMS: AWS KMS, Azure Key Vault, Google Cloud KMS. It controls "the master key we use to encrypt your credentials and temporary data". Disabling the key halts syncs (re-enabling resumes them); deleting it breaks connections whose credentials it wrapped. On suspected compromise, revert to Fivetran-managed encryption first, then create a new key; do not delete the old one.
- Algorithm, key length and rotation are **not stated** on the encryption page. The skill's architecture reference says AES-256 [UNVERIFIED: not on the pages fetched 2026-12-05].
- Destination data at rest is the destination's own encryption (warehouse, lake), not Fivetran's.
- **Hybrid Deployment**: the agent runs in your environment and data goes straight to the destination; agent-side staging and secrets follow your host's disk and secret controls.

## Transport encryption

- Legs: source to Fivetran (or to the Hybrid Deployment agent), Fivetran to destination, agent to Fivetran control plane, dashboard/REST API (`api.fivetran.com`).
- Connection options per connector: direct TLS, SSH tunnel through your bastion, private networking. TLS versions and SSH algorithms Fivetran offers are not stated on the pages read.
- Fivetran's side of each TLS handshake is Fivetran-operated; you control only the endpoints (databases, bastions, agent hosts).

## Post-quantum status

- No Fivetran PQC statement on the pages read (fetched 2026-12-05).
- Bulk replicated data on source and destination legs is the harvest-now-decrypt-later exposure. Endpoints you run can offer hybrid groups (OpenSSL 3.5+ default includes `X25519MLKEM768`; OpenSSH 10 default KEX `mlkem768x25519-sha256`), but the result depends on what Fivetran's clients offer [UNVERIFIED].
- CMK wrapping uses your cloud KMS key; its key type is not stated by Fivetran. Symmetric KMS keys are not Shor-exposed.

## Actions

1. On Business Critical, enable CMK and document the revert-then-rotate procedure for key compromise.
2. Require TLS on every source and destination you control; prefer private networking or SSH tunnels over public endpoints.
3. Run SSH-tunnel bastions on OpenSSH 10+ and check the negotiated KEX in the bastion's logs.
4. For Hybrid Deployment, encrypt the agent host's disks and keep the agent image current.
5. Ask Fivetran for its TLS client group list and PQC roadmap in vendor reviews.

## Verification gaps

- Cipher, key length and rotation for credential/data keys; temporary data retention; TLS versions and SSH KEX offered by Fivetran clients: not stated on the pages read 2026-12-05 (the page defers to trust.fivetran.com).

## Sources

- https://fivetran.com/docs/core-concepts/data-credential-encryption (fetched 2026-12-05)
- https://fivetran.com/docs/using-fivetran/fivetran-dashboard/account-settings/cmk (fetched 2026-12-05)
- https://www.fivetran.com/security (located via search 2026-12-05, not fetched)
- https://fivetran.com/docs/activations/misc/security-and-privacy/secure-storage-of-customer-credentials (located via search 2026-12-05, not fetched)

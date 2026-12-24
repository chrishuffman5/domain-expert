# MongoDB Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- **Encrypted Storage Engine: Enterprise only** (Community has none; use volume encryption).
- AES256-CBC default; **AES256-GCM on Linux only** (`--encryptionCipherMode AES256-GCM`). Prefer GCM on Linux.
- An external master key (KMIP recommended, or a local keyfile) encrypts per-database keys. A local keyfile on the same host is the weakest option; use KMIP in production.
- Audit log encryption requires KMIP (6.0+).
- Client-side: CSFLE and Queryable Encryption (7.0+) keep plaintext off the server entirely. Their data keys are wrapped by a customer master key in a KMS (AWS, Azure, GCP, KMIP).
- Atlas: storage encrypted by default; customer key management available.

## Transport encryption

- TLS 1.0 and 1.1 are disabled where TLS 1.2+ is available; TLS 1.3 is not mentioned on the pages read.
- TLS stack follows the OS: OpenSSL (Linux), Schannel (Windows), Secure Transport (macOS). 128-bit minimum ciphers.
- Set `net.tls.mode: requireTLS` and `net.tls.disabledProtocols: TLS1_0,TLS1_1`. Use x.509 for internal membership auth.

## Post-quantum status

- No vendor statement found. On Linux, hybrid key exchange depends on an OpenSSL 3.5+ build; Windows and macOS follow their OS TLS stacks.

## Actions

1. Run `requireTLS` on every member and mongos.
2. Enterprise on Linux: use AES256-GCM with a KMIP master key.
3. Inventory CSFLE/Queryable Encryption customer master keys and their KMS key types.

## Verification gaps

- TLS 1.3 support not stated on the pages read. Docs read are 9.0 current; this skill's version files cover 6.0 to 8.0.

## Sources

- https://www.mongodb.com/docs/manual/core/security-encryption-at-rest/
- https://www.mongodb.com/docs/manual/core/security-transport-encryption/
- https://www.mongodb.com/docs/manual/tutorial/configure-ssl/

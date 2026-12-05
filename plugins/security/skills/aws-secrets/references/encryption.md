# AWS Secrets Manager and KMS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Always on, envelope encryption:** Secrets Manager calls KMS `GenerateDataKey` for a 256-bit AES data key and encrypts the secret value outside KMS. It stores only the encrypted data key in the secret's metadata, and no API returns the ciphertext or the encrypted data key. The data-encryption page does not name the cipher mode.
- **Default key:** `aws/secretsmanager`, created on first use.
  - Its key policy cannot be changed, and it is usable only through Secrets Manager (`kms:ViaService`).
  - It cannot be used cross-account.
  - You can deny it with IAM policy to force customer managed keys.
- **Customer managed keys:**
  - Any symmetric KMS key in the same account and Region. Asymmetric keys are not supported.
  - External key store (XKS) keys work but are slower and less reliable.
- **Changing the key:** `AWSCURRENT`, `AWSPENDING` and `AWSPREVIOUS` are re-encrypted only if you have `kms:Decrypt` on the old key. Create a new version to be certain.
- **Encryption context:** `SecretARN` and `SecretVersionId` are bound to every operation. They appear in CloudTrail and work as policy conditions.
- **Replication:** a replica is decrypted in the primary Region and re-encrypted under a KMS key in the replica Region. A cross-account replica needs a customer managed key whose policy allows the primary account `kms:Encrypt`.
- **KMS** key hierarchy, multi-Region keys and grants: see `architecture.md`.

## Transport encryption

- All Secrets Manager and KMS APIs use TLS. Clients see secrets in plaintext, so the TLS to the endpoint protects them.
- Secrets Manager API endpoints accept hybrid post-quantum TLS in all Regions except China. Java needs the AWS CRT client with `postQuantumTlsEnabled(true)`. Other SDKs and versions are listed in `pqc-security.md`.
- **Rotation Lambdas:** the connection to the database depends on the DB engine and the Lambda runtime's TLS library. Require TLS on the database (see the `database` plugin skills).

## Post-quantum status

- Secrets Manager, KMS and ACM endpoints accept hybrid `X25519MLKEM768`, and KMS offers ML-DSA signing and ML-KEM keys. Protection depends on the client version.
- Stored secrets use 256-bit AES under symmetric KMS keys, which is not Shor-exposed.
- Read `pqc-security.md` for the SDK matrix, KMS ML-DSA/ML-KEM CLI, CloudTrail verification and gaps.

## Actions

1. Use customer managed symmetric KMS keys for sensitive secrets, and deny `aws/secretsmanager` where cross-account access or audit separation matters.
2. Upgrade every client that calls `GetSecretValue` (SDKs, CSI provider, Lambda extension, Workload Credentials Provider) to its PQ TLS version. Verify with CloudTrail `tlsDetails`.
3. Constrain key use with `kms:EncryptionContext:SecretARN` conditions.
4. Require TLS from rotation Lambdas to databases.

## Verification gaps

- The cipher mode for secret values is not named on the encryption page (2026-12-05). `pqc-security.md` says AES-256-GCM.
- FIPS endpoint scope of Secrets Manager PQ TLS is not stated on the PQ TLS page (2026-12-05).

## Sources

- https://docs.aws.amazon.com/secretsmanager/latest/userguide/security-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/secretsmanager/latest/userguide/pqtls.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/secretsmanager/latest/userguide/data-protection.html (located via search 2026-12-05, not fetched)
- https://docs.aws.amazon.com/kms/latest/developerguide/pqtls.html (fetched 2026-12-04)

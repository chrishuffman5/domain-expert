# SOPS: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

SOPS encrypts each value with AES-256-GCM under one random data key, then stores one wrapped copy of that data key per master key (age, PGP, AWS KMS, GCP KMS, Azure Key Vault, HashiCorp Vault Transit, HuaweiCloud KMS) in the file's `sops:` metadata. Any single wrapped copy decrypts the whole file. **The file is only as quantum-safe as its weakest master key.** Encrypted SOPS files usually live in Git forever, so this is a pure harvest-now-decrypt-later (HNDL) problem.

## Quantum exposure inventory

| Surface | Crypto | Quantum risk | Priority |
|---|---|---|---|
| Value encryption (`ENC[AES256_GCM,...]`) and MAC | AES-256-GCM, SHA-512 MAC | Not quantum-vulnerable at 256 bits | None |
| age recipient, classical (`age1...`, X25519) | X25519 key agreement, stored in the file | HNDL: anyone with the Git history can decrypt once a CRQC exists | Urgent |
| age recipient, post-quantum (`age1pq1...`, ML-KEM-768 + X25519) | Hybrid KEM | Quantum-resistant | Target state |
| age SSH recipients (`ssh-ed25519`, `ssh-rsa`) | Classical | HNDL; age docs say SSH keys are "not post-quantum" | Urgent |
| PGP recipients | RSA/ECDH OpenPGP | HNDL | Urgent |
| Azure Key Vault backend (`azure_kv`) | Data key wrapped with **RSA-OAEP-256** by the Key Vault key; ciphertext stored in the file | HNDL: the stored RSA ciphertext is breakable later even though the private key never left Key Vault | Urgent |
| AWS KMS backend (`kms`), GCP KMS (`gcp_kms`) | KMS `Encrypt` with a symmetric key; only an opaque symmetric ciphertext is stored | Not quantum-vulnerable at rest | Low |
| Vault Transit backend (`hc_vault_transit_uri`) | Whatever Transit key type you choose (default `aes256-gcm96`) | Safe with AES; HNDL with `rsa-*` Transit keys | Check |
| TLS from the `sops` binary to KMS/Key Vault/Vault APIs | Go `crypto/tls` (SOPS main builds with Go 1.25) | Data key plaintext crosses this link on decrypt; Go 1.24+ offers `X25519MLKEM768` by default, so protection depends on the server | High |

## Vendor PQC status

- **SOPS 3.12.0:** "Age: support hybrid post-quantum identities" (PR #2033). SOPS parses `age1pq1...` recipients (`age.ParseHybridRecipient`) and `AGE-SECRET-KEY-PQ-1...` identities (`age.ParseHybridIdentity`). Current release line: 3.13.x (3.13.3 latest in the changelog). SOPS main depends on `filippo.io/age` v1.3.1.
- **age v1.3.0:** built-in post-quantum hybrid ML-KEM-768 + X25519 keys via `age-keygen -pq` ("In the future, this might become the default"). Recipient type in the file header: `mlkem768x25519`. For older age implementations that support plugins, the `age-plugin-pq` binary adds the same recipients.
- **age v1.4.0:** `age-keygen` generates PQ hybrid keys by default (`-pq=false` for classical X25519). age warns on any use of legacy non-PQ keys, and "Future versions of age will block encrypting with legacy non-PQ keys." age adds `age-inspect` to show recipient types and whether a file "uses post-quantum encryption".
- **age library:** recipients carry labels. Encrypting to a mix of `postquantum` and non-PQ recipients in one age operation returns an incompatible-labels error. SOPS wraps the data key separately per master key, so it does not stop you from mixing PQ age recipients with classical age, PGP, or Azure keys in one file. Mixing is still the weakest-link problem above.
- **Azure Key Vault backend:** hardcoded `RSA-OAEP-256`, and Azure Key Vault offers no PQC key types as of 2026-12-04 (see the `azure-key-vault` skill). No PQ path exists for this backend.
- **PGP backend:** no PQC OpenPGP (ML-KEM composite) support found in SOPS docs or changelog [UNVERIFIED].
- **KMS transport:** AWS KMS accepts hybrid `X25519MLKEM768` on all endpoints including FIPS (AWS docs). SOPS uses the AWS Go SDK v2 on Go 1.24+, so it offers the hybrid group by default.

## Configuration

**Generate PQ age keys:**

```bash
age --version                      # need v1.3.0+ (v1.4.0+ defaults to PQ)
age-keygen -o age.key              # age v1.4.0+: AGE-SECRET-KEY-PQ-1..., public key age1pq1...
age-keygen -pq -o age.key          # age v1.3.x
age-keygen -y age.key              # print the age1pq1... recipient
sops --version                     # need 3.12.0+ to use age1pq1 recipients
```

PQ public keys are long (about 2,000 characters). Keep them in `.sops.yaml` or `SOPS_AGE_RECIPIENTS`, not on the command line.

**`.sops.yaml` with PQ age plus a symmetric cloud KMS (no classical asymmetric recipients):**

```yaml
creation_rules:
  - path_regex: secrets/.*\.yaml$
    encrypted_regex: '^(data|stringData)$'
    age: >-
      age1pq1...ops-team...,
      age1pq1...flux-cluster...
    kms: arn:aws:kms:us-east-1:111122223333:alias/sops
```

**Migrate existing files:** after changing `.sops.yaml`, run `sops updatekeys secrets/app.yaml` to add new recipients and drop removed ones. Then run `sops rotate -i secrets/app.yaml` so the data key itself changes. Old Git history still holds copies wrapped to the old classical keys. Treat every value in those commits as exposed and rotate the underlying credentials.

**Flux / Argo CD:** the in-cluster decryptor needs an age build with PQ support and a SOPS 3.12.0+ library. Store the `AGE-SECRET-KEY-PQ-1...` identity in the `sops-age` Secret. Check your Flux / ksops / helm-secrets version bundles SOPS 3.12+ before switching recipients [UNVERIFIED: per-tool minimum versions not checked].

## Verification

```bash
# Which master keys can decrypt this file? Every entry must be PQ or symmetric-KMS.
yq '.sops' secrets/app.yaml        # inspect age / pgp / azure_kv / kms / gcp_kms / hc_vault entries

# Flag classical age recipients (age1 but not age1pq1)
grep -rhoE 'recipient: age1[a-z0-9]+' secrets/ | grep -v 'age1pq1' && echo "CLASSICAL AGE RECIPIENTS FOUND"

# For plain age files
age-inspect secrets.age            # age v1.4.0+: "This file uses post-quantum encryption."

# TLS group to AWS KMS from the CI host (OpenSSL 3.5+)
openssl s_client -connect kms.us-east-1.amazonaws.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

CloudTrail `tlsDetails.keyExchange` on the KMS `Decrypt` events from your CI role should read `X25519MLKEM768`.

## Interim hardening

- Always prefer symmetric cloud KMS (AWS KMS, GCP KMS) plus PQ age for break-glass. Never rely on PGP, SSH, or classical age recipients for files that must stay secret past about 2030.
- Never add an `azure_kv` master key to files with long-lived secrets until Azure Key Vault offers a PQ or symmetric wrap path for SOPS. If you are on Azure, use PQ age with the identity stored in Key Vault as a secret instead.
- Always rotate the underlying credentials, not just the recipients, when you move off classical keys. Git history keeps the old wrapped data keys.
- Keep files small and scoped (`encrypted_regex`, per-environment rules) so the blast radius of any one key is small.
- Build or pin `sops` with a current Go toolchain (1.24+) so KMS calls offer hybrid TLS.

## Gaps and roadmap

- SOPS has no option to refuse classical recipients or enforce "PQ only". Enforce it in CI with the grep check above [UNVERIFIED: no such SOPS flag found].
- The Azure Key Vault backend is RSA-only by design.
- PGP PQC (OpenPGP ML-KEM) is not available in SOPS [UNVERIFIED].
- age plans to block encryption to legacy keys in a future release. Expect SOPS's age integration to follow the library [UNVERIFIED].

## Sources

- https://github.com/getsops/sops/blob/main/CHANGELOG.md (3.12.0 "Age: support hybrid post-quantum identities"; fetched 2026-12-04)
- https://github.com/getsops/sops/blob/v3.12.0/age/keysource.go (age1pq1 / AGE-SECRET-KEY-PQ-1 parsing; fetched 2026-12-04)
- https://github.com/getsops/sops/blob/main/azkv/keysource.go (`EncryptionAlgorithmRSAOAEP256`; fetched 2026-12-04)
- https://github.com/getsops/sops/blob/main/go.mod (Go 1.25, filippo.io/age v1.3.1; fetched 2026-12-04)
- https://github.com/FiloSottile/age/blob/main/README.md (Post-quantum keys, legacy-key warning, age-inspect; fetched 2026-12-04)
- https://github.com/FiloSottile/age/blob/v1.3.0/doc/age-keygen.1.ronn and https://github.com/FiloSottile/age/blob/v1.4.0/doc/age-keygen.1.ronn (fetched 2026-12-04)
- https://github.com/FiloSottile/age/blob/v1.3.1/age.go (recipient labels / postquantum mixing rule; fetched 2026-12-04)
- https://age-encryption.org/pq-warning (referenced by the age README)
- https://docs.aws.amazon.com/kms/latest/developerguide/pqtls.html (fetched 2026-12-04)
- https://go.dev/doc/godebug (fetched 2026-12-04)
- https://csrc.nist.gov/pubs/fips/203/final (ML-KEM)

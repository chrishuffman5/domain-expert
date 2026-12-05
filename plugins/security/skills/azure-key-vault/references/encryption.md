# Azure Key Vault Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Key Vault is itself the key store; there is no customer switch for its at-rest encryption. Protection depends on tier:
  - **Standard:** software-protected RSA/EC keys, FIPS 140-2 Level 1.
  - **Premium:** adds HSM-protected RSA-HSM, EC-HSM and **oct-HSM** (AES; Premium only for vaults). HSM Platform 1 keys are FIPS 140-2 Level 2; HSM Platform 2 (FIPS 140-3 Level 3) protects all new keys and key versions. Check a key's `hsmPlatform` attribute.
  - **Managed HSM:** single-tenant, customer-controlled, FIPS 140-3 Level 3 HSMs; RSA-HSM, EC-HSM, oct-HSM.
- HSM-created or imported keys are non-exportable and never visible in plaintext to Microsoft unless the customer sets otherwise. BYOK key material never leaves an HSM in plaintext.
- **Managed HSM security domain:** an encrypted blob (HSM backup, credentials, signing key, the HSM's data encryption key) protected by at least three customer RSA key pairs. Microsoft cannot recover it. Store it offline.
- Soft-deleted objects stay encrypted until purged. Key Vault is not a data store: keep customer content in Storage with a CMK wrapped by the vault.

## Transport encryption

- Vaults (`*.vault.azure.net`) support TLS 1.2 and 1.3. The front end is multitenant (shared IPs), so clients take part in negotiation: pin clients to TLS 1.2 or 1.3 and monitor client TLS versions with Key Vault logs.
- Managed HSM: all traffic uses TLS 1.2 or 1.3, terminated **inside the Intel SGX enclave**, not on the host.
- Private Endpoints and the vault firewall reduce who can reach the endpoint; they do not change the TLS crypto.
- Client side inherits the SDK runtime's TLS stack (.NET/SChannel, OpenSSL, Go, JDK).

## Post-quantum status

- No ML-KEM, ML-DSA or SLH-DSA key types in Key Vault or Managed HSM. Microsoft states 256-bit oct-HSM AES keys in Premium and Managed HSM are quantum-resistant.
- No hybrid PQ TLS statement for vault or Managed HSM endpoints as of 2026-12-05.
- See `pqc-security.md` for the exposure inventory, roadmap and verification probe.

## Actions

1. Wrap DEKs with oct-HSM AES-256 (Premium or Managed HSM) wherever the integration allows; record RSA-only CMK integrations as accepted HNDL risk.
2. Confirm production keys sit on HSM Platform 2 (`hsmPlatform`) if FIPS 140-3 Level 3 is required; rotate older versions.
3. Store Managed HSM security-domain files and quorum keys offline and split custody.
4. Disable public network access and use Private Endpoints; pin clients to TLS 1.2+ and alert on older versions in logs.
5. Keep client runtimes on PQ-capable TLS stacks and never pin classical-only groups.

## Verification gaps

- Vault-side minimum TLS setting, cipher suites and named groups: not stated on the Key Vault security features page as of 2026-12-05.
- Algorithm and key hierarchy Microsoft uses to protect Standard-tier vault storage: not stated in the pages read.

## Sources

- https://learn.microsoft.com/en-us/azure/key-vault/keys/about-keys (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/key-vault/general/security-features (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/key-vault/managed-hsm/mhsm-control-data (fetched 2026-12-05)
- https://learn.microsoft.com/azure/key-vault/managed-hsm/about-keys (fetched 2026-12-04)

# Azure Key Vault / Managed HSM: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Client to `*.vault.azure.net` / `*.managedhsm.azure.net` data plane (secret get, wrap/unwrap, decrypt) | TLS key exchange | Harvest-now-decrypt-later (HNDL): secrets and unwrapped DEKs travel inside TLS | Urgent |
| Private Endpoint traffic | Same TLS session (Private Link changes routing, not crypto) | HNDL | Urgent |
| RSA keys used to wrap DEKs (TDE, Storage/Disk CMK, SOPS `azure_kv`, app envelope encryption with RSA-OAEP / RSA-OAEP-256) | RSA-OAEP | HNDL: wrapped DEKs stored next to the data become decryptable once the RSA public key can be inverted | Urgent for long-lived data |
| EC keys used for ECDH | ECDH | HNDL | High |
| oct-HSM keys (AES-KW, AES-GCM, AES-CBC) | Symmetric | Not quantum-vulnerable at 256 bits | None |
| RSA/EC signing keys (PS/RS/ES*), code signing, JWT/token signing | Classical signatures | Forgery later; long-lived roots and firmware signatures matter | Medium |
| Key Vault certificates (self-signed or DigiCert/GlobalSign-issued) | RSA/EC certificate keys | Forgery later; HNDL only if the cert key does RSA key transport | Medium |
| BYOK import (Key Exchange Key, RSA-HSM 2048/3072/4096) | RSA-OAEP wrapping of the transfer blob | HNDL on the BYOK blob if captured | Medium |
| Managed HSM security domain download (RSA wrapping keys, quorum) | RSA | HNDL on a captured security-domain file | High (store offline) |

## Vendor PQC status

- **Key types.** Managed HSM supports RSA-HSM (2048/3072/4096), EC-HSM (P-256, P-256K, P-384, P-521), and oct-HSM (AES 128/192/256). There are no ML-KEM, ML-DSA, SLH-DSA, LMS, or XMSS key types in Key Vault or Managed HSM documentation as of 2026-12-04 (Managed HSM "About keys", last updated 2026-05-22). Key Vault Premium vaults also offer oct-HSM symmetric keys (HSM-backed only, Premium only; Key Vault "About keys", fetched 2026-12-05).
- **Microsoft's stated position.** The Managed HSM key docs say: "oct-HSM 256-bit keys used with the AES algorithms offered by Managed HSM are quantum-resistant", citing NSA CNSA 2.0. The Key Vault "About keys" page extends the same statement to oct-HSM keys in Key Vault Premium (fetched 2026-12-05).
- **TLS to the Key Vault endpoint.** The Key Vault security features page states TLS 1.2 and 1.3 support, and the Managed HSM page states TLS 1.2/1.3 terminated inside the SGX enclave; neither mentions hybrid ML-KEM key exchange (fetched 2026-12-05). Assume classical ECDHE until Microsoft publishes otherwise, and verify with the probe below.
- **Roadmap (Microsoft Quantum Safe Program, Aug 2025).** Microsoft plans early quantum-safe capabilities by 2029 and full transition of its services by 2033. "Key and secret management" is named in phase 2 ("core infrastructure services"), after foundational components such as SymCrypt. SymCrypt-OpenSSL 1.9.0 added TLS hybrid key exchange, with Windows TLS (SChannel) support "coming soon" at that time. No Key Vault-specific date is published.
- **FIPS.** Managed HSM is FIPS 140-3 Level 3. In Key Vault Premium, HSM Platform 2 keys (all new keys and key versions) are FIPS 140-3 Level 3, while older HSM Platform 1 keys are FIPS 140-2 Level 2; check the key's `hsmPlatform` attribute. No PQC algorithm validation is mentioned in the Key Vault or Managed HSM key pages as of 2026-12-05.

## Configuration

There is no PQC setting on the vault itself. What you control:

- **Prefer symmetric wrapping.** Where the consuming service supports it (Managed HSM, or Key Vault Premium oct-HSM), wrap DEKs with `oct-HSM` 256-bit keys instead of RSA:

```bash
az keyvault key create --hsm-name MyHSM --name dek-wrap --kty oct-HSM --size 256 --ops wrapKey unwrapKey
```

  Many Azure CMK integrations (Storage, SQL TDE, Disk Encryption Sets) accept only RSA keys. For those, RSA-3072/4096 does not fix quantum risk. Track the Azure roadmap and record them as known HNDL exposure.
- **Client TLS stack (inherited).** PQ key exchange can only happen if both sides offer it, and the client side is decided by the SDK runtime:
  - .NET: OS TLS stack. Hybrid TLS is expected with .NET 10 on Windows 11 SChannel and with OpenSSL 3.5+ on Linux [UNVERIFIED: no Microsoft source fetched; see the `windows-server` skill for SChannel status].
  - Go (`azkeys`, `azsecrets`): Go 1.24+ offers `X25519MLKEM768` by default.
  - Python, Node, Java: OpenSSL 3.5+, Node 22.20+/24.9+, or a JDK with hybrid TLS.
  - Keep these current so you benefit as soon as the service side turns hybrid on.
- **Never pin client TLS groups** to classical-only lists (custom `CurvePreferences`, OpenSSL `Groups`). Pinning prevents automatic PQ negotiation later.

## Verification

```bash
# What does the endpoint negotiate? (OpenSSL 3.5+ client)
openssl s_client -connect myvault.vault.azure.net:443 -tls1_3 -groups X25519MLKEM768:X25519 </dev/null 2>&1 \
  | grep -E 'Negotiated TLS1.3 group|Server Temp Key|Protocol'
# X25519MLKEM768 = hybrid PQ; X25519 / ECDH = classical

# Inventory asymmetric keys that wrap data (HNDL candidates)
az keyvault key list --vault-name MyVault --query "[].{name:name, kty:kty}" -o table
az keyvault key show --vault-name MyVault --name my-key --query "{kty:key.kty, ops:key.keyOps}"
```

Use Azure Monitor `AzureDiagnostics` (`OperationName in ("KeyWrap","KeyUnwrap","KeyEncrypt","KeyDecrypt")`) to find which callers use RSA wrap/decrypt and need a migration plan.

## Interim hardening

- Always use oct-HSM AES-256 for key wrapping where the integration allows it. It is Microsoft's own quantum-resistant option.
- Never use RSA-OAEP keys to protect data with a confidentiality life past about 2030 if you have a symmetric alternative. Inventory the integrations that force RSA (CMK for Storage, SQL TDE, Disk Encryption Sets) as accepted risk.
- Always restrict access with Private Endpoints and firewall rules. This narrows who can capture traffic; it does not change the crypto.
- Rotate secrets on a short cadence so a later-decrypted capture holds stale values.
- Store Managed HSM security-domain files and BYOK blobs offline. They are RSA-protected and a prime HNDL target.
- Keep certificate validity short (Key Vault certificate policy `validityInMonths`) and automate renewal so a future ML-DSA certificate rollout is a policy change.
- If clients must cross untrusted networks today, terminate them on a PQ-capable proxy or gateway in Azure close to the vault (Private Link from there). Never assume this protects the final hop.

## Gaps and roadmap

- No PQC key types (ML-KEM, ML-DSA, SLH-DSA) in Key Vault or Managed HSM. No preview announced in vendor documentation found as of 2026-12-04.
- Hybrid PQ TLS on Key Vault and Managed HSM endpoints: no statement on the Key Vault security features or Managed HSM control-data pages as of 2026-12-05.
- Azure CMK integrations are RSA-only. Their PQ path depends on each service's roadmap.
- Microsoft's program targets early adoption by 2029 and completion by 2033. Key and secret management is in phase 2 with no published date.

## Sources

- https://learn.microsoft.com/azure/key-vault/managed-hsm/about-keys ("Quantum-resistant cryptography" section; fetched 2026-12-04)
- https://learn.microsoft.com/azure/key-vault/managed-hsm/about-keys-details (algorithms per key type; referenced, not fetched)
- https://www.microsoft.com/en-us/security/blog/2025/08/20/quantum-safe-security-progress-towards-next-generation-cryptography/ (fetched 2026-12-04)
- https://learn.microsoft.com/en-us/azure/key-vault/keys/about-keys (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/key-vault/general/security-features (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/key-vault/managed-hsm/mhsm-control-data (fetched 2026-12-05)
- https://go.dev/doc/godebug (Go 1.24 X25519MLKEM768 default; fetched 2026-12-04)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0 FAQ, cited by Microsoft)
- https://csrc.nist.gov/pubs/ir/8547/ipd (NIST IR 8547 transition timeline)

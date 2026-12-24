# AD CS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running CA (`certutil -getreg`, `certutil -cainfo`).

AD CS is a signing service more than an encryption service: its crown jewels are CA private keys. Windows TLS (SChannel) detail lives in the `ad-ds` skill's encryption reference; standards detail in the `pki` skill.

## Storage encryption

- **CA private key**: held by the key storage provider chosen at install. Microsoft's ML-DSA guides use `Microsoft Software Key Storage Provider` (software key on the CA's disk, protected by Windows). An HSM vendor's KSP moves the key into the HSM; HSM support for ML-DSA CA keys is not stated by Microsoft (see gaps). Always use an HSM or an offline root for production.
- **CA database** (issued/pending/revoked requests, `CertLog`): AD CS does not document its own database encryption. Protect the volume with BitLocker (Microsoft's recommendation for domain controllers; apply it to tier-0 CAs too) and restrict backups.
- **Key archival (KRA)**: archived subject private keys sit in the CA database encrypted to Key Recovery Agent certificates (classical RSA key transport) [UNVERIFIED in this pass]. These are harvest-now-decrypt-later targets.
- **CA backups** (`certutil -backup`) can include the CA private key; store them offline and encrypted.
- Templates, CA objects, and NTAuth live in the AD configuration partition (see the `ad-ds` skill for DC storage).

## Transport encryption

- **RPC/DCOM enrollment (MS-ICPR/MS-WCCE)**: require packet privacy with `IF_ENFORCEENCRYPTICERTREQUEST` in `CA\InterfaceFlags`; leaving it off enables ESC11 relay (see `references/vulnerabilities.md`).
- **Web enrollment (certsrv), CES/CEP**: IIS over SChannel. HTTP endpoints plus missing Extended Protection for Authentication enable ESC8. Always HTTPS only with EPA.
- **NDES/SCEP**: HTTP-based by protocol design; front with HTTPS.
- **CRL/AIA distribution**: plain HTTP/LDAP by design (objects are signed, not encrypted); this is normal.
- TLS versions and groups are SChannel's: TLS 1.3 on Windows Server 2022+, hybrid ML-KEM groups on 2025 off by default (see `ad-ds`).

## Post-quantum status

- Pure ML-DSA-44/65/87 CAs and certificates on Windows Server 2025 with KB5087539 (2026-05)+; clients need Windows 11 24H2/25H2 with KB5067036. New CAs only; no NDES; signature-only templates; no ML-KEM or composite certificates.
- Install example: `Install-AdcsCertificationAuthority -CAType StandaloneRootCA -KeyLength 20736 -HashAlgorithm NoHash -CryptoProviderName "ML-DSA:87#Microsoft Software Key Storage Provider"`.
- Full detail, verification, and gaps: `references/pqc-security.md`.

## Actions

1. Remediate ESC1 to ESC16 first, especially ESC8 (HTTPS + EPA) and ESC11 (`IF_ENFORCEENCRYPTICERTREQUEST`).
2. Keep CA keys in an HSM (or an offline standalone root); never leave an online root with a software key.
3. Minimize key archival; treat KRA-protected archives and CA database backups as HNDL-exposed secrets.
4. Encrypt CA server volumes and backups; restrict CA backup operators to tier 0.
5. Build a parallel ML-DSA hierarchy in a lab (root first) on Windows Server 2025 + KB5087539.

## Verification gaps

- CA database encryption at rest, KRA algorithm choices for ML-DSA-era CAs, and HSM support for ML-DSA keys: not stated in the ML-DSA CA or template docs as of 2026-12-05.

## Sources

- https://learn.microsoft.com/en-us/Windows-server/identity/ad-cs/configure-ml-dsa-certification-authority (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/Windows-server/identity/ad-cs/configure-ml-dsa-certificate-templates (fetched 2026-12-05)
- https://learn.microsoft.com/windows-server/identity/ad-cs/ml-dsa-overview (fetched 2026-12-04)
- https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/securing-domain-controllers-against-attack (BitLocker for tier-0 servers; fetched 2026-12-05)

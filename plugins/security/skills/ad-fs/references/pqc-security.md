# AD FS: Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Standards primer lives in the `pki` and `overview` security skills; Windows TLS detail in the AD DS skill's `references/pqc-security.md` and the OS plugin's windows-server skill.

## Quantum exposure inventory

| Surface | Crypto | Quantum threat | Priority |
|---|---|---|---|
| AD FS service endpoint (443) and WAP front end | SChannel TLS via HTTP.sys | Harvest-now-decrypt-later (HNDL): recorded sign-ins expose credentials (forms auth), tokens, and claims | Urgent |
| Certificate authentication endpoint (49443 or TLS client auth on 443) | mTLS with user/device certificates | HNDL on session; client cert signatures forgery-later | High |
| Token-signing certificate | RSA signatures on SAML assertions (rsa-sha256 / rsa-sha1) and JWTs (RS256) | Forgery later: a quantum attacker with the public key could mint tokens for every relying party (RP) that trusts the key | High (long-lived trust) |
| Token-decryption / RP encryption certificates | RSA key transport (XML Encryption) | HNDL: encrypted assertions captured today can be decrypted later | High |
| Federation metadata (`/FederationMetadata/2007-06/FederationMetadata.xml`) | Signed with token-signing key; published over TLS | Forgery later (metadata poisoning) | Medium |
| WAP to AD FS trust (proxy trust certificate) | mTLS | HNDL on proxied traffic | High |
| AD FS to AD DS (LDAP/Kerberos) and SQL/WID config DB | Kerberos (symmetric) / SQL TLS | See AD DS skill | Medium |
| Device registration, PRT/Workplace Join keys | RSA keys in TPM | Forgery later | Medium |

## Vendor PQC status (Microsoft, as of 2026-12-05)

- **AD FS itself**: no Microsoft documentation found for ML-DSA token-signing certificates, ML-DSA SAML signature algorithms, or RFC 9964 ML-DSA JWTs in AD FS: no statement in the Windows TLS/PQC FAQ or Microsoft's 2026-10-08 PQ authentication blog (which does not mention AD FS) as of 2026-12-05. AD FS token signing remains RSA.
- **TLS (inherited from SChannel)**: Windows Server 2025 with the July 14, 2026 update (KB5099536) supports hybrid `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` in TLS 1.3, **disabled by default**. AD FS and WAP use HTTP.sys/SChannel, so enabling the groups system-wide applies to them [UNVERIFIED: no AD FS-specific statement]. AD FS on Windows Server 2016/2019 has no TLS 1.3, so no hybrid key exchange.
- **AD CS** can issue ML-DSA certificates (Windows Server 2025 + KB5087539, Phase 1), but that does not mean AD FS can use an ML-DSA token-signing certificate; do not try it in production [UNVERIFIED that AD FS rejects it].
- **Direction of travel**: Microsoft recommends migrating AD FS applications to Entra ID. Microsoft's PQC program (goal: products and services transitioned by 2029) is reported for Windows and cloud services; no AD FS roadmap item found.

## Configuration

Enable hybrid groups on every AD FS and WAP server (Windows Server 2025, patched):

```powershell
Get-TlsEccCurve
Enable-TlsEccCurve -Name "X25519_MLKEM768" -Position 0   # spelling as Get-TlsEccCurve shows
Enable-TlsEccCurve -Name "SecP256r1_MLKEM768" -Position 1
```

- If a load balancer or reverse proxy terminates TLS in front of WAP/AD FS, PQC on the client leg is decided there (F5, NetScaler, Azure Front Door, AWS ALB `-PQ-` policies). Configure hybrids on that device and on the re-encrypted back-end leg.
- Keep classical groups after the hybrids for older RPs and clients.

Token-signing agility (classical today, prepares for an algorithm swap):

```powershell
Get-AdfsCertificate -CertificateType Token-Signing | Select Thumbprint, NotAfter, IsPrimary
Get-AdfsProperties | Select AutoCertificateRollover, CertificateGenerationThreshold, CertificatePromotionThreshold
Get-AdfsRelyingPartyTrust | Select Name, SignatureAlgorithm, EncryptionCertificate, MonitoringEnabled
Set-AdfsRelyingPartyTrust -TargetName "App" -SignatureAlgorithm "http://www.w3.org/2001/04/xmldsig-more#rsa-sha256"
```

- Ensure RPs consume federation metadata automatically (`MonitoringEnabled`/`AutoUpdateEnabled`, or the RP's metadata URL polling). A future algorithm change is a certificate rollover; RPs pinned to a thumbprint will break.

## Verification

```bash
openssl s_client -connect sts.example.com:443 -servername sts.example.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
# Expect "Negotiated TLS1.3 group: X25519MLKEM768" when the terminating hop has hybrids enabled.
curl -s https://sts.example.com/adfs/discovery/keys | jq '.keys[] | {kid, kty, alg}'   # expect kty RSA, alg RS256
curl -s https://sts.example.com/adfs/.well-known/openid-configuration | jq .id_token_signing_alg_values_supported
```

## Interim hardening

- Replace SHA-1 signatures with rsa-sha256 on every RP trust; use RSA 3072+ for new token-signing keys where all RPs accept it [UNVERIFIED that every AD FS version accepts 3072/4096-bit token-signing keys in auto-rollover; verify on a lab farm].
- Prefer signed-but-not-encrypted assertions only over TLS 1.3; where assertions are encrypted for RPs, remember RSA key transport is HNDL-exposed.
- TLS 1.3 everywhere: move farm and WAP to Windows Server 2025, then enable hybrid groups.
- Shorten token lifetimes and SSO session lifetimes; enable auto-rollover so signing keys rotate.
- Inventory every RP that pins a token-signing thumbprint; move them to metadata-based trust.
- Plan the migration to Entra ID: PQC for the cloud IdP is Microsoft's responsibility and lands without a farm upgrade (see the `entra-id` skill).

## Gaps and roadmap

- No ML-DSA token signing, no ML-DSA SAML/XML-DSig algorithm URI support, no RFC 9964 JWS support in AD FS: no Microsoft statement found as of 2026-12-05.
- XML Signature/Encryption have no W3C-standardized ML-DSA/ML-KEM algorithm URIs as of 2026-12-04 [UNVERIFIED].
- SChannel hybrid groups are off by default; no date for default-on.

## Sources

- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (KB5099536 confirmed; no AD FS statement; fetched 2026-12-05)
- https://learn.microsoft.com/windows-server/identity/ad-cs/ml-dsa-overview (fetched 2026-12-04, wave-1 research)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04, wave-1 research)
- https://microsoft.com/en-us/security/blog/2026/10/08/post-quantum-authentication-why-organizations-should-start-testing-certificate-ecosystems-now (fetched 2026-12-05; no AD FS mention)
- https://support.microsoft.com/help/5121391 (DKM container ACL hardening, CVE-2026-56155; fetched 2026-12-05)
- https://www.rfc-editor.org/rfc/rfc9964 (ML-DSA for JOSE and COSE; confirmed by wave-1 research, not re-fetched)
- https://csrc.nist.gov/pubs/fips/204/final (NIST ML-DSA; not re-fetched)

# AD CS Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Standards background (FIPS 204, RFC 9881, CA/B Forum, hierarchy strategy) is in the `pki` skill's PQC reference. This file covers Microsoft AD CS specifics.

## 1. Quantum exposure inventory

| AD CS function | Crypto | Quantum risk |
|---|---|---|
| Root / issuing CA keys | RSA/ECDSA signatures over certs, CRLs | Forgery-later; roots live 10 to 20 years: **highest signature priority** |
| Leaf certs (Web Server, Computer, User, Kerberos/PKINIT, smart card, code signing) | Signature + subject key | Forgery-later; code-signing and smart-card certs are long-lived |
| Online Responder (OCSP) | Response signing | Forgery-later |
| Key archival / KRA | RSA key transport of archived private keys | **Harvest-now-decrypt-later**: archived keys stored encrypted under KRA RSA keys |
| Enrollment (RPC/DCOM, CES/CEP over HTTPS, NDES/SCEP) | TLS/RPC key exchange | HNDL on enrollment traffic; inherited from Windows SChannel/RPC |
| EFS / S/MIME certs | Key encipherment (RSA) | HNDL on encrypted files/mail |

## 2. Vendor PQC status

- **ML-DSA CAs and certificates (pure mode)**: supported on **Windows Server 2025 with the 2026-05 security update (KB5087539) or later**; clients need **Windows 11 24H2/25H2 with KB5067036 (2025-10 non-security update) or later**. Parameter sets ML-DSA-44, ML-DSA-65, ML-DSA-87. (Microsoft Learn, ML-DSA overview, updated 2026-05-20.)
- **CA types**: root, subordinate, enterprise and standalone CAs.
- **Leaf scenarios**: code signing, TLS server (Web Server template), user and computer authentication (User/Computer templates), and OCSP response signing via Online Responders.
- **No in-place migration**: "You must newly install ML-DSA CAs." Existing RSA/ECDSA CAs cannot be re-keyed to ML-DSA.
- **Enrollment**: Certificates MMC snap-in and `certreq.exe` supported; **NDES enrollment is not currently available** for ML-DSA.
- **Key storage**: CNG Key Storage Provider only; legacy CSPs unsupported. Microsoft's guides use `Microsoft Software Key Storage Provider`; HSM support for ML-DSA CA keys is not stated in the ML-DSA CA guide as of 2026-12-05 (ask your HSM vendor whether its KSP supports ML-DSA).
- **ML-KEM / encryption certs**: ML-DSA is signature-only; templates must not include Key Encipherment, Key Agreement, EFS or Secure E-mail. No ML-KEM certificate support documented.
- **Composite / hybrid certificates**: not documented; Microsoft describes pure mode only.
- **Autoenrollment**: the template guide only says to grant Enroll and Autoenroll permissions on the code-signing template; no explicit autoenrollment support statement as of 2026-12-05.
- Platform crypto: Windows CNG exposes ML-KEM and ML-DSA APIs, generally available since 2025-11 [UNVERIFIED]. SChannel hybrid ML-KEM TLS groups ship in Windows Server 2025 KB5099536 (2026-07-14), off by default (Windows TLS 1.3 and PQC FAQ); this affects CES/CEP/IIS enrollment transport, not certificates.

## 3. Configuration

Microsoft's guides: "Configure an ML-DSA certification authority", "Configure ML-DSA certificate templates", and the Online Responder guide (links below).

- Install a **new** CA (root first, then subordinate) on a Windows Server 2025 host patched with KB5087539+, choosing a CNG KSP and an ML-DSA key algorithm in the AD CS configuration wizard or PowerShell, per Microsoft's guide:
  `Install-AdcsCertificationAuthority -CAType StandaloneRootCA -CACommonName "<name>" -KeyLength 20736 -HashAlgorithm NoHash -CryptoProviderName "ML-DSA:87#Microsoft Software Key Storage Provider"`.
  Provider strings are `ML-DSA:44|65|87#Microsoft Software Key Storage Provider`; `-KeyLength` is the public key size in bits (15616 for ML-DSA-65, 20736 for ML-DSA-87); `-HashAlgorithm NoHash` because ML-DSA hashes internally. Microsoft recommends an offline Standalone Root for production. No subordinate-CA PowerShell example is published.
- Templates: duplicate a template, set Compatibility to Windows Server 2008+ for both CA and recipient, Cryptography provider category **Key Storage Provider**, algorithm ML-DSA, Request Handling purpose **Signature**, exclude EFS/Secure E-mail EKUs and the "Allow key exchange only with key encryption" key usage (Web Server: Server Authentication EKU only). `certreq` INF: `KeyAlgorithm = "ML-DSA:44"`, `ProviderName = "Microsoft Software Key Storage Provider"`, `HashAlgorithm = NoHash`, `Keyspec = AT_SIGNATURE`.
- Publish the ML-DSA template only on the ML-DSA issuing CA.
- Keep the classical hierarchy running in parallel; distribute the new ML-DSA root via GPO (Trusted Root Certification Authorities) and the issuing CA to NTAuth only if it will issue logon certs and DCs/clients support it; smart-card logon with ML-DSA is not documented in the ML-DSA overview, CA, or template guides as of 2026-12-05.

## 4. Verification

```powershell
certutil -dump .\mldsa-root.cer             # Public Key Algorithm / Signature Algorithm show ML-DSA OID 2.16.840.1.101.3.4.3.17/.18/.19
certutil -verify -urlfetch .\leaf.cer       # chain builds on a patched client
certutil -getreg ca\CSP                     # on the CA: provider and algorithm in use
certreq -new mldsa.inf mldsa.req            # request against ML-DSA template
```

Test relying parties (IIS, Linux OpenSSL 3.5+, Java, appliances) explicitly: Microsoft warns "not all third-party applications, devices, or services recognize ML-DSA certificates".

## 5. Interim hardening

- Always fix ESC1 to ESC16 first; a quantum-safe CA with ESC misconfigurations is still trivially abusable (see `references/vulnerabilities.md`).
- Do not renew existing classical roots with a fresh 20-year validity; plan for ML-DSA replacement before 2030 (NIST IR 8547).
- Use RSA-3072+/ECDSA P-384 and SHA-384 for any classical CA you must stand up now, and keep CA keys in FIPS 140-3 HSMs. Never ECDSA_P256: Chrome intends to stop trusting P-256 CA keys from 2027-03-15 (Google, 2026-12-03); check existing CAs with `certutil -cainfo` / `certutil -dump`. Whether enterprise-installed roots are in scope is [UNVERIFIED].
- Shorten leaf validity in templates and rely on autoenrollment so re-issuance is routine.
- Treat KRA-archived keys as HNDL-exposed: minimize archival, restrict CA database backups.
- Enable TLS 1.3 on CES/CEP and IIS fronting enrollment.

## 6. Gaps and roadmap

- No NDES/SCEP, no documented autoenrollment, no composite, no ML-KEM certificates.
- Requires Windows Server 2025; older CA OS versions have no ML-DSA path.
- Kerberos PKINIT, smart-card logon, and Intune PKCS/SCEP connector support for ML-DSA: no statement in the AD CS ML-DSA guides or Microsoft's 2026-10-08 PQ authentication blog as of 2026-12-05.

## Sources

- https://learn.microsoft.com/windows-server/identity/ad-cs/ml-dsa-overview (fetched 2026-12-04)
- https://learn.microsoft.com/en-us/Windows-server/identity/ad-cs/configure-ml-dsa-certification-authority (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/Windows-server/identity/ad-cs/configure-ml-dsa-certificate-templates (fetched 2026-12-05)
- https://learn.microsoft.com/en-in/WINDOWS-SERVER/identity/ad-cs/post-quantum-cryptography-overview (located 2026-12-04 via search; not fetched)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-05)
- https://microsoft.com/en-us/security/blog/2026/10/08/post-quantum-authentication-why-organizations-should-start-testing-certificate-ecosystems-now (fetched 2026-12-05)
- https://www.rfc-editor.org/info/rfc9881 (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)

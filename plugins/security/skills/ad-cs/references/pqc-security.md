# AD CS Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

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
- **Key storage**: CNG Key Storage Provider only; legacy CSPs unsupported. HSM support for ML-DSA CA keys is not stated; depends on the HSM vendor's KSP [UNVERIFIED].
- **ML-KEM / encryption certs**: ML-DSA is signature-only; templates must not include Key Encipherment, Key Agreement, EFS or Secure E-mail. No ML-KEM certificate support documented.
- **Composite / hybrid certificates**: not documented; Microsoft describes pure mode only.
- **Autoenrollment**: not documented for ML-DSA templates [UNVERIFIED].
- Platform crypto: Windows CNG exposes ML-KEM and ML-DSA APIs (Microsoft Security blog, "PQC APIs now generally available", 2025-11) [UNVERIFIED: GA scope and SChannel hybrid TLS status not confirmed in this pass].
- Drift note: Smallstep's April 2025 blog predicted Microsoft was unlikely to add PQC to AD CS; that is now outdated.

## 3. Configuration

Microsoft's guides: "Configure an ML-DSA certification authority", "Configure ML-DSA certificate templates", and the Online Responder guide (links below).

- Install a **new** CA (root first, then subordinate) on a Windows Server 2025 host patched with KB5087539+, choosing a CNG KSP and an ML-DSA key algorithm in the AD CS configuration wizard (or `Install-AdcsCertificationAuthority` with the corresponding `-CryptoProviderName`/`-KeyLength` values from Microsoft's guide; never guess the provider string).
- Templates: duplicate a template, set Compatibility to Windows Server 2008+ for both CA and recipient, Cryptography provider category **Key Storage Provider**, algorithm ML-DSA, Request Handling purpose **Signature**, remove Key Encipherment/Key Agreement and EFS/Secure E-mail EKUs.
- Publish the ML-DSA template only on the ML-DSA issuing CA.
- Keep the classical hierarchy running in parallel; distribute the new ML-DSA root via GPO (Trusted Root Certification Authorities) and the issuing CA to NTAuth only if it will issue logon certs and DCs/clients support it [UNVERIFIED for smart-card logon with ML-DSA].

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
- Use RSA-3072+/ECDSA P-384 and SHA-384 for any classical CA you must stand up now, and keep CA keys in FIPS 140-3 HSMs.
- Shorten leaf validity in templates and rely on autoenrollment so re-issuance is routine.
- Treat KRA-archived keys as HNDL-exposed: minimize archival, restrict CA database backups.
- Enable TLS 1.3 on CES/CEP and IIS fronting enrollment.

## 6. Gaps and roadmap

- No NDES/SCEP, no documented autoenrollment, no composite, no ML-KEM certificates.
- Requires Windows Server 2025; older CA OS versions have no ML-DSA path.
- Kerberos PKINIT, smart-card logon, and Intune PKCS/SCEP connector support for ML-DSA are not documented [UNVERIFIED].

## Sources

- https://learn.microsoft.com/windows-server/identity/ad-cs/ml-dsa-overview (fetched 2026-12-04)
- https://learn.microsoft.com/en-us/Windows-server/identity/ad-cs/configure-ml-dsa-certification-authority (located 2026-12-04 via search; not fetched, fetch budget exhausted)
- https://learn.microsoft.com/en-us/Windows-server/identity/ad-cs/configure-ml-dsa-certificate-templates (located 2026-12-04 via search; not fetched)
- https://learn.microsoft.com/en-in/WINDOWS-SERVER/identity/ad-cs/post-quantum-cryptography-overview (located 2026-12-04 via search; not fetched)
- https://techcommunity.microsoft.com/t5/microsoft-security-community/post-quantum-cryptography-apis-now-generally-available-on/ba-p/4469093 (located 2026-12-04 via search; not fetched)
- https://smallstep.com/blog/post-quantum-cryptography-at-smallstep/ (fetched 2026-12-04; outdated AD CS prediction)
- https://www.rfc-editor.org/info/rfc9881 (fetched 2026-12-04)

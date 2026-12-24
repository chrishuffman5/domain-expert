# AD DS: Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Standards primer (FIPS 203/204/205, NIST IR 8547, CNSA 2.0, PKI migration order) lives in the `pki` and `overview` security skills. This file covers what is specific to Active Directory Domain Services.

## Quantum exposure inventory

| Surface | Crypto | Quantum threat | Priority |
|---|---|---|---|
| Kerberos AS/TGS exchanges with password-derived keys | Symmetric (AES-128/256 etypes; RC4 if still allowed) | Not Shor-exposed. Grover halves effective strength, so AES-256 stays adequate; RC4/DES are already broken | Medium (remove RC4/DES) |
| Kerberos PKINIT (smart cards, Windows Hello for Business certificate trust / key trust, virtual smart cards) | RSA or ECC signatures + DH/ECDH key agreement in the AS exchange | Key agreement is harvest-now-decrypt-later (HNDL): recorded AS-REPs could reveal the TGT session key later; signatures are forgery-later | High |
| KDC certificates (DC authentication / Kerberos Authentication templates) | RSA/ECDSA issued by AD CS or a third-party CA | Forgery later; long-lived enterprise roots in NTAuth are the real exposure | Medium |
| LDAPS (636/3269) and LDAP StartTLS | SChannel TLS 1.2/1.3 | HNDL on directory reads/writes (password resets, attribute data) | High |
| LDAP signing / channel binding over 389 with SASL (Kerberos/NTLM) | Session keys from Kerberos (symmetric) | Inherits Kerberos exposure | Low |
| AD replication (DRSR over RPC) | Kerberos-authenticated RPC with packet privacy (symmetric session keys) | Inherits Kerberos; no direct public-key exposure | Low |
| Trusts (inter-realm keys) | Symmetric trust keys (AES) | Not Shor-exposed | Low |
| NTLM | MD4/HMAC-MD5 based | Classically weak already; quantum irrelevant | Remove (NTLM deprecation in 2025) |
| DC-hosted services: ADWS (9389, TLS), RDP to DCs, WinRM HTTPS | SChannel TLS | HNDL on admin sessions | Medium |
| gMSA/LAPS secrets (encrypted attributes) | Retrieved over Kerberos-protected LDAP; LAPS encryption uses DPAPI-NG | Inherits transport | Medium |

Takeaway: AD's core protocol is symmetric after the initial key establishment. The public-key exposure is PKINIT, the PKI behind it, and the TLS that protects LDAP and admin channels.

## Vendor PQC status (Microsoft, as of 2026-12-05)

- **SChannel TLS 1.3 hybrid ML-KEM**: groups `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` (plus pure `mlkem512/768/1024`) are supported on Windows Server 2025 from the July 14, 2026 update (KB5099536, OS build 26100.33158). They are TLS 1.3 only, not available in legacy FIPS mode, and **disabled by default**. LDAPS on a 2025 DC therefore negotiates classical groups until you enable them. (Microsoft Learn TLS supported groups; Windows TLS 1.3 and PQC FAQ.)
- **Older DCs (2016/2019/2022)**: no PQC groups listed for these releases in the Learn supported-groups page or the Windows TLS/PQC FAQ as of 2026-12-05 (both name only Windows 11 and Windows Server 2025). Windows Server 2016/2019 SChannel has no TLS 1.3 at all, so LDAPS on those DCs cannot use hybrid groups.
- **CNG**: ML-KEM and ML-DSA APIs are generally available (Nov 2025) [UNVERIFIED]. These are primitives; they do not change Kerberos or LDAP on their own.
- **AD CS**: ML-DSA CAs and certificates are available (Phase 1) on Windows Server 2025 with KB5087539 (2026-05) or later; clients need Windows 11 24H2/25H2 with KB5067036 or later; CNG KSPs required. Planned Phase 2 (no date): ML-KEM certificates, composite ML-DSA, full CEP/CES/NDES/OCSP.
- **Kerberos PKINIT / smart-card logon / Windows Hello for Business**: no Microsoft statement found that the KDC or Windows clients accept ML-DSA KDC/user certificates or a PQ key agreement in PKINIT. Treat PKINIT as classical-only (no statement in the AD CS ML-DSA guides, the TLS/PQC FAQ, or the 2026-10-08 PQ authentication blog as of 2026-12-05).
- **Roadmap**: Microsoft Quantum Safe Program goal is to transition products and services to PQC by 2029 (June 30, 2026 update). Microsoft's 2026-10-08 post-quantum authentication blog says ML-DSA certificates "can also be used with Secure Channel (Schannel) in supported scenarios" on Windows 11 from the July 2026 updates (KB5101681 for 26H1, KB5101684 for 25H2), as a non-production pilot, alongside a PQC TLS Pilot Program for public CAs (launched 2026-08-27). It does not mention AD DS, PKINIT, or smart-card logon.

## Configuration

Enable hybrid groups on Windows Server 2025 DCs (patched to KB5099536 or later). System-wide; affects every SChannel consumer on the DC (LDAPS, ADWS, RDP, WinRM HTTPS):

```powershell
Get-TlsEccCurve                                          # current order and spelling on this build
Enable-TlsEccCurve -Name "X25519_MLKEM768" -Position 0   # use the spelling Get-TlsEccCurve shows
Enable-TlsEccCurve -Name "SecP256r1_MLKEM768" -Position 1
```

- Or set Group Policy **Computer Configuration > Administrative Templates > Network > SSL Configuration Settings > ECC Curve Order** in a DC-scoped GPO. GPO overrides the cmdlets; never mix the two.
- Keep `curve25519`, `nistP256`, `nistP384` after the hybrids so LDAP clients on Java, OpenSSL < 3.5, or older Windows still connect.
- Ensure TLS 1.3 is enabled (default on 2022+); hybrids are TLS 1.3 only.
- Non-Windows LDAP clients bring their own TLS stack: OpenSSL 3.5+ (Linux sssd/OpenLDAP), JDK 27+ or 25.0.5+ (JEP 527) for Java apps, Go 1.24+ for Go tools. They negotiate a hybrid only if both sides offer it.

Kerberos hardening that matters for the quantum era (all classical, all available now):

```powershell
# Domain-wide: AES only (GPO: Network security: Configure encryption types allowed for Kerberos)
#   select AES128_HMAC_SHA1, AES256_HMAC_SHA1, Future encryption types; clear DES and RC4
Get-ADUser -Filter * -Properties msDS-SupportedEncryptionTypes |
  Where-Object { $_.'msDS-SupportedEncryptionTypes' -band 4 }   # accounts still allowing RC4
```

## Verification

```bash
# From an OpenSSL 3.5+ client against a 2025 DC with hybrids enabled
openssl s_client -connect dc01.corp.example.com:636 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
# Expect: "Negotiated TLS1.3 group: X25519MLKEM768". A handshake failure means hybrids are not enabled on the DC.
```

```powershell
Get-TlsEccCurve                       # on the DC: hybrids present and first
klist                                 # on a client: ticket etypes should be AES256-CTS-HMAC-SHA1-96
# Event 4768/4769 on DCs: Ticket Encryption Type 0x12 = AES256; 0x17 = RC4 (remove)
```

Packet capture: Wireshark filter `tls.handshake.extensions_supported_group == 0x11ec` finds X25519MLKEM768 offers on port 636.

## Interim hardening

- Enforce AES-256 Kerberos etypes; remove RC4 and DES everywhere (including trusts and service accounts). Symmetric Kerberos is the quantum-resistant part of AD; keep it strong.
- Require LDAPS or LDAP signing + channel binding; disable simple binds over cleartext 389. Prefer TLS 1.3 (2022+ DCs).
- Move DCs to Windows Server 2025 to get SChannel hybrid groups; 2016/2019 DCs cannot offer TLS 1.3.
- Shorten KDC and smart-card certificate lifetimes and automate renewal through autoenrollment, so the algorithm swap becomes a template change.
- Inventory NTAuth store contents and every CA that can issue logon certificates (`certutil -viewstore -enterprise NTAuth`). Plan a parallel ML-DSA AD CS hierarchy (see the `pki` skill) but do not publish it to NTAuth until Microsoft documents PQC PKINIT support.
- Keep TGT lifetime at default 10 hours or shorter; long-lived tickets enlarge the HNDL window for PKINIT-derived sessions.
- Finish NTLM removal; it is weak today regardless of quantum.

## Gaps and roadmap

- PQC PKINIT (ML-DSA certificates for KDC/user, ML-KEM key agreement) is not documented by Microsoft as of 2026-12-05; IETF standardization status not checked in a vendor source [UNVERIFIED].
- SChannel ML-DSA certificates are a Windows 11 pilot only ("should not be relied upon for production use", 2026-10-08 blog); no Windows Server 2025 DC/LDAPS support statement. Keep RSA/ECDSA DC certificates.
- Hybrid groups default-on for SChannel: no date announced.
- Microsoft target: products and services transitioned to PQC by 2029.

## Sources

- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05; lists groups/defaults, not KB numbers)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (KB5099536, build 26100.33158; fetched 2026-12-05)
- https://learn.microsoft.com/windows-server/identity/ad-cs/ml-dsa-overview (fetched 2026-12-04, wave-1 research)
- https://learn.microsoft.com/windows-server/identity/ad-cs/post-quantum-cryptography-overview (fetched 2026-12-04, wave-1 research)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04, wave-1 research)
- https://microsoft.com/en-us/security/blog/2026/10/08/post-quantum-authentication-why-organizations-should-start-testing-certificate-ecosystems-now (fetched 2026-12-05)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
- https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (NIST standards; not re-fetched)

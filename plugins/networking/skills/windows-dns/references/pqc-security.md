# Windows DNS Server Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Windows DNS Server does not ship its own TLS or signature code. Encrypted DNS (server-side DoH preview on Server 2025, the Windows DNS **client** DoH on Server 2022+/Windows 11) runs over the Windows TLS stack, **SChannel**, and DNSSEC keys use **CNG**. PQC therefore depends on the Windows build and the SChannel group order, not on any DNS Server setting.

## Quantum exposure inventory

| Use of crypto | Where | Quantum risk | Urgency |
|---|---|---|---|
| Server-side DoH (Server 2025, public preview via KB5075899) | DoH endpoint on TCP/443, server TLS certificate | Harvest-now-decrypt-later (HNDL) of client queries | **Urgent** once used beyond lab; preview only today |
| Client-side DoH (Server 2022+, Windows 11) | DNS Client to DoH resolvers (`Add-DnsClientDohServerAddress`) | HNDL of the endpoint's lookups | Urgent for roaming/off-network clients |
| Forwarder / recursion upstream | Port 53 (no DoH upstream yet per the 2025 version notes) | Plaintext: no PQC question, already readable | Encrypt via a DoT/DoH forwarder appliance if needed |
| DNSSEC signing (Key Master) | `Invoke-DnsServerZoneSign`, signing key descriptors | Signature forgery later | Lower; planning item |
| DNSSEC validation | Recursive validation, trust anchors (`Get-DnsServerTrustAnchor`) | Forged answers after a CRQC | Lower |
| Secure dynamic update | GSS-TSIG over Kerberos (AD-integrated zones) | Kerberos tickets use symmetric AES; PKINIT (if used) is classical public-key | Low |
| AD-integrated zone replication | AD replication (RPC with Kerberos) | Inherits AD DS; see the `ad-ds` skill | Low-medium |
| DNSSEC key storage | CNG KSP / AD-replicated keys | Key wrapping classical | Low |

## Vendor PQC status

- **No Windows DNS Server-specific PQC documentation found as of 2026-12-04.** PQC arrives through the platform:
- **SChannel TLS 1.3 hybrid groups** (SChannel names `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`, plus TLS 1.3-only `mlkem512`/`mlkem768`/`mlkem1024`) are **disabled by default**; defaults are `curve25519`, `nistP256`, `nistP384`. Microsoft Learn lists minimum builds (Windows 11 24H2/25H2: 26100.8514) and no default-on date (fetched 2026-12-05); Windows Server 2025 support per Microsoft's FAQ from the July 14, 2026 update (KB5099536); Windows 11 24H2/25H2 from KB5089573. Hybrid groups are TLS 1.3 only and unavailable in legacy FIPS mode. (Facts reused from the `windows-server` skill's PQC reference.)
- **CNG ML-KEM / ML-DSA**: KB5068861 (2025-11-11, OS build 26100.7171, Windows Server 2025) "adds API support for NIST post-quantum cryptography algorithms ML-KEM and ML-DSA" via CNG and .NET (support.microsoft.com, fetched 2026-12-05; the KB itself does not use the word GA); AD CS can issue ML-DSA certificates from KB5087539 (2026-05). Public CAs do not issue ML-DSA TLS certificates.
- **DoH server and client use SChannel**, so they follow the system group order [UNVERIFIED: Microsoft does not state this for the DNS DoH components specifically].
- **DNSSEC**: Windows DNS supports RSA (SHA-1/256/512) and ECDSA P-256/P-384 (recommended: ECDSAP256SHA256 with NSEC3). No PQC DNSSEC algorithm is supported or announced; none is standardized in an RFC. No PQC DNSSEC algorithm number is assigned in an RFC as of 2026-12-05; Windows validators would treat zones signed only with an unsupported algorithm as insecure (RFC 4035/6840).
- **Microsoft Quantum Safe Program** goal: transition products and services to PQC by 2029.

### DNSSEC size problem

ML-DSA-44 signatures are 2420 bytes, public keys 1312 bytes (FIPS 204); SLH-DSA-128s signatures 7856 bytes (FIPS 205). These exceed the 1232-byte EDNS buffer, forcing TCP for signed answers, and would bloat AD-replicated DNSKEY data.

## Configuration

Enable hybrid ML-KEM in SChannel on the DNS server (for DoH preview) and on DoH clients, keeping classical groups as fallback:

```powershell
Get-TlsEccCurve                                         # current order
Enable-TlsEccCurve -Name "x25519_mlkem768" -Position 0
Enable-TlsEccCurve -Name "secp256r1_mlkem768" -Position 1
# Keep curve25519, nistP256, nistP384 after the hybrids
```

- Group Policy alternative: Computer Configuration > Administrative Templates > Network > SSL Configuration Settings > **ECC Curve Order**. GPO overrides the cmdlets; never mix both on one machine.
- The order is **system-wide**: it also changes IIS, RDP, WinHTTP and LDAPS on that host. Test on a pilot DNS server first.
- Client DoH: point clients only at DoH resolvers that support ML-KEM (confirm with the resolver operator's own documentation) and set the policy to require encryption where appropriate (`Add-DnsClientDohServerAddress ... -AllowFallbackToUdp $false`).
- DNSSEC: keep ECDSAP256SHA256; rehearse an algorithm change on a lab zone (`Invoke-DnsServerZoneUnsign` / re-sign with new key descriptors) so a future PQC rollover is understood.

## Verification

```powershell
Get-TlsEccCurve                                   # hybrids at the top?
Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 5
Get-DnsClientDohServerAddress                     # which DoH resolvers the client uses
Get-DnsServerSigningKey -ZoneName contoso.com     # DNSSEC algorithms in use
```

```bash
# From a Linux host with OpenSSL 3.5+, against the DoH preview endpoint
openssl s_client -connect dns01.contoso.com:443 -tls1_3 -groups X25519MLKEM768 -brief </dev/null
# expect: Negotiated TLS1.3 group: X25519MLKEM768
```

Wireshark: `tls.handshake.extensions_key_share_group` on the DoH session.

## Interim hardening

- Do not put server-side DoH into production while it is preview; front DoH with a PQC-capable proxy if you need encrypted DNS now.
- Patch to the 2026 SChannel updates before relying on DoH for confidentiality.
- Keep DNSSEC on ECDSA P-256 with NSEC3 and regular ZSK rollovers; publish DS updates promptly.
- Restrict zone transfers to named secondaries; use IPsec on transfer paths if confidentiality is required (see the `ipsec` skill for PQC IKEv2 options).

## Gaps and roadmap

- No DNS-Server-specific PQC statement; DoH server still preview; no DoH to upstream forwarders yet.
- SChannel hybrid groups are opt-in; the Microsoft Learn supported-groups page states no default-on date (fetched 2026-12-05).
- No PQC DNSSEC algorithm in Windows.

## Sources

- Microsoft Learn, TLS supported groups in Windows 11 24H2 and later: https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05; replaces the old .../tls-supported-groups URL, 404 on 2026-12-05)
- Microsoft Support, KB5068861 (CNG ML-KEM/ML-DSA): https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (fetched 2026-12-05)
- Microsoft, Windows TLS 1.3 and post-quantum crypto FAQ: https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-04 by a sibling agent; reused)
- Microsoft, AD CS PQC overview: https://learn.microsoft.com/windows-server/identity/ad-cs/post-quantum-cryptography-overview (fetched 2026-12-04 by a sibling agent; reused)
- Microsoft Security blog, quantum-safe timeline (2029 goal): https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04 by a sibling agent; reused)
- NIST FIPS 203/204/205: https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final , https://csrc.nist.gov/pubs/fips/205/final (fetched 2026-12-04 by a sibling agent; reused)

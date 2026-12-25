# Windows DNS Server Encryption and Post-Quantum Status

> Baseline from Microsoft documentation fetched 2026-12-05 (plus this skill's existing references). Documentation baseline, not a runtime audit: verify against the running build. Detailed PQC inventory: `pqc-security.md`. SChannel and BitLocker depth: see the `windows-server` skill (os plugin).

## Storage encryption

- **Zone data**: file-backed zones are plain text under `%SystemRoot%\System32\dns`; AD-integrated zones live in the AD database (ntds.dit). Neither is encrypted by the DNS role; rely on volume encryption (BitLocker) on DNS servers and domain controllers.
- **DNSSEC signing keys**: stored via CNG key storage providers; for AD-integrated zones the Key Master replicates keys through AD. Key wrapping is classical.
- **Backups**: zone files and System State backups inherit whatever encryption the backup target provides.

## Transport encryption

- **Client to server (port 53 UDP/TCP)**: cleartext. Server-side DoH is available on Windows Server 2025 with KB5094125 (2026-06) or later, on TCP/443 with a server TLS certificate (https://learn.microsoft.com/en-us/windows-server/networking/dns/enable-dns-over-https-server).
- **Client DoH (Server 2022+, Windows 11)**: `Add-DnsClientDohServerAddress`; set `-AllowFallbackToUdp $false` to require encryption.
- **Forwarders / recursion upstream**: plaintext port 53; no DoH/DoT upstream in the role.
- **Zone transfers**: plaintext; restrict to named secondaries, protect paths with IPsec if confidentiality is needed.
- **Dynamic updates**: GSS-TSIG (Kerberos, symmetric AES tickets) authenticates, does not encrypt.
- **AD-integrated replication**: AD RPC replication with Kerberos (see the `ad-ds` skill).
- **TLS stack**: SChannel. Default supported groups on Windows 11 24H2+/Server 2025 are `curve25519`, `nistP256`, `nistP384`; set the order with the ECC Curve Order GPO or the TLS cmdlets.

## Post-quantum status

- No DNS-specific PQC feature. DoH inherits SChannel, whose hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) and pure ML-KEM groups are **off by default** with no stated default-on date.
- CNG ML-KEM/ML-DSA APIs arrived with KB5068861 (2025-11-11) on Windows Server 2025.
- DNSSEC supports RSA and ECDSA only; no PQC algorithm. Details and verification: `pqc-security.md`.

## Actions

1. Enable BitLocker on every DNS server and DC holding AD-integrated zones.
2. Where DoH is used, put `x25519_mlkem768` first in the ECC Curve Order (pilot first: the order is system-wide) and disable UDP fallback on clients that must stay encrypted.
3. Restrict zone transfers and protect transfer and forwarder paths with IPsec or an encrypting forwarder.
4. Keep DNSSEC on ECDSAP256SHA256 with NSEC3; rehearse an algorithm rollover on a lab zone.

## Verification gaps

- Microsoft does not state that the DNS DoH components use the system SChannel group order (assumed).
- Microsoft's DoH server article states certificate requirements but no minimum TLS version.

## Sources

- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (fetched 2026-12-05)
- https://techcommunity.microsoft.com/blog/microsoft-security-blog/post-quantum-cryptography-apis-now-generally-available-on-microsoft-platforms/4469093 (located via search 2026-12-05, body not retrieved)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-04 by a sibling agent; reused)

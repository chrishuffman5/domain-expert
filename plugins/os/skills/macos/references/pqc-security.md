# macOS: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

macOS is a crypto provider: apps using URLSession, Network.framework, the built-in VPN client, CryptoKit, and the bundled `ssh` inherit Apple's PQC choices. Apps that ship their own TLS (OpenSSL, BoringSSL in Chrome, NSS in Firefox, Go, Java) do not.

## Quantum exposure inventory

| Surface | Crypto | Exposure | Priority |
|---|---|---|---|
| URLSession / Network.framework TLS (Safari, system services, most native apps) | TLS 1.3 key exchange | Harvest-now-decrypt-later (HNDL) | Urgent: handled by macOS 26 default |
| Built-in VPN client (IKEv2), NEVPNManager apps | IKEv2 DH | HNDL | High |
| `ssh` / Remote Login (`sshd`) | SSH KEX + host keys | HNDL on KEX | High |
| iMessage, FaceTime, iCloud services | Apple protocols | HNDL | Apple-managed (iMessage PQ3) |
| MDM mTLS, SCEP/ACME device identity, APNs | TLS + RSA/ECC device keys (Secure Enclave) | HNDL on TLS; forgery later on identity | Medium |
| FileVault | XTS-AES-128 with 256-bit key, Secure Enclave-wrapped | Symmetric, not Shor-exposed | Low |
| Code signing, notarization, Secure Boot | Apple RSA/ECDSA signatures | Forgery later; Apple-controlled | Track Apple |
| App-level crypto (CryptoKit, Security.framework `SecKey`) | Developer choice | Depends on app | Per app |

## Vendor PQC status

- **TLS (macOS Tahoe 26, also iOS/iPadOS/visionOS/tvOS/watchOS 26)**: URLSession and Network.framework advertise hybrid `X25519MLKEM768` in TLS 1.3 by default (in `supported_groups` plus a key share), for system services and apps using these APIs. Servers that do not support it negotiate a classical group, so connections still succeed.
- **VPN**: quantum-secure encryption in the native VPN client and the developer IKEv2 APIs in OS 26; third-party VPN apps can enable it. Apple does not name the IKEv2 group in the security guide [UNVERIFIED for exact transform].
- **SSH**: macOS 26 adds a quantum-secure key exchange for Remote Login and file transfer. Apple does not name the algorithm; with OpenSSH it is expected to be `mlkem768x25519-sha256` and/or `sntrup761x25519-sha512` [UNVERIFIED]; check with `ssh -Q kex`.
- **iMessage PQ3**: deployed in macOS 14.4 / iOS 17.4 / iPadOS 17.4 / watchOS 10.4.
- **CryptoKit (OS 26)**: ML-KEM-768, ML-KEM-1024 (encapsulation) and ML-DSA-65, ML-DSA-87 (signatures). Apple advises using them only inside well-analysed protocols (e.g. hybrid HPKE) rather than ad hoc. Secure Enclave-backed PQC keys and X-Wing/HPKE type names were not confirmed in this pass [UNVERIFIED].
- **Certificates**: no ML-DSA certificate support in the macOS trust store or Keychain is documented; Secure Enclave keys remain P-256 [UNVERIFIED as an explicit Apple statement].
- **macOS 14 Sonoma (14.4+) and 15 Sequoia**: no hybrid TLS documented; iMessage PQ3 only.

## Configuration

- Nothing to enable for TLS on macOS 26; there is no documented MDM payload or `defaults` key to turn hybrid key exchange on or off.
- Fleet action is server-side: make the servers Macs talk to (MDM, IdP, proxies, internal web apps) accept `X25519MLKEM768` and handle large ClientHello messages (TLS ClientHello split across packets; see tldr.fail).
- TLS-inspecting proxies must either support ML-KEM or fall back cleanly; otherwise Macs fall back to classical groups silently or connections fail on buggy middleboxes.
- SSH: if you pin `KexAlgorithms` in `/etc/ssh/sshd_config.d/*.conf` or `~/.ssh/config`, include the PQ hybrid first, or drop the pin to inherit macOS defaults.

## Verification

```bash
# macOS 26+: probe a server as URLSession would
nscurl --tls-diagnostics https://server.example
# Supporting servers report TLS 0x0304, group X25519MLKEM768, cipher 0x1302

ssh -Q kex | grep -i -E 'mlkem|sntrup'        # PQ KEX compiled in
ssh -v user@host 2>&1 | grep 'kex: algorithm'  # negotiated KEX
sw_vers                                         # confirm 26.x
```

- Packet capture: `tcpdump -i en0 -w tls.pcap port 443`, then Wireshark filter `tls.handshake.extensions_key_share_group`.
- Homebrew `openssl@3` (3.5+): `openssl s_client -connect host:443 -groups X25519MLKEM768 -brief`.

## Interim hardening

- Upgrade the fleet to macOS 26; earlier releases get no hybrid TLS. Note macOS 26 is the last Intel release.
- Require TLS 1.3 on internal services; legacy TLS 1.2 endpoints cannot negotiate ML-KEM.
- Ensure third-party browsers/agents are current (they use their own stacks).
- Keep FileVault on; prefer AES-256 in app-level encryption.
- Shorten device identity certificate lifetimes (ACME/SCEP) to stay agile.

## Gaps and roadmap

- No ML-DSA certificates, PQC code signing, or PQC Secure Enclave keys documented.
- No admin control to require (rather than offer) ML-KEM.
- Apple has not published a dated PQC roadmap beyond the OS 26 features.

## Sources

- https://support.apple.com/guide/security/secc7c82e533/web (Apple Platform Security, "Quantum-secure cryptography in Apple devices", fetched 2026-12-04)
- https://support.apple.com/en-gb/122756 ("Prepare your network for quantum-secure encryption in TLS", fetched 2026-12-04)
- https://developer.apple.com/videos/play/wwdc2025/314/ (WWDC25 "Get ahead with quantum-secure cryptography"; located, not fetched)
- https://tldr.fail (large ClientHello server bug; secondary, linked by Apple)
- https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (NIST standards; not re-fetched)

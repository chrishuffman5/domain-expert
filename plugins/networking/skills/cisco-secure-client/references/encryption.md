# Cisco Secure Client Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Secure Client is an endpoint agent. Locally it holds XML profiles, the preferences files, certificates and logs (DART bundles).
- **Certificates and keys** live in the OS store: the Windows certificate store, macOS Keychain, or the Linux NSS/PEM store.
- Profiles are not secrets, but they reveal headend names and policy. DART bundles can contain hostnames and user details, so treat them as sensitive when sharing with support.
- Profile and package integrity rely on Cisco code signing and headend web-deploy. Local at-rest encryption of profiles or logs is not stated in vendor docs read [UNVERIFIED].

## Transport encryption

- **SSL VPN:** a TLS control channel plus a DTLS 1.2 data channel to ASA, FTD, IOS XE or Cisco Secure Access. The headend picks versions and ciphers; the client never decides alone.
- **TLS 1.3** for remote access needs ASA 9.19(1)+ and **Secure Client 5.0.01242 or later**. 9.19(1) also added a configurable maximum TLS version.
- **IKEv2 (IPsec) remote access:** algorithms come from the headend IKEv2 policy. Use AES-GCM-256, PRF SHA-384 and group 20/21.
- **SAML/SSO:** TLS to the IdP through the embedded or external browser. Assertions are signed by the IdP.
- **Modules** (Umbrella, ISE Posture, NVM, ZTA): TLS to Cisco cloud or ISE.

## Post-quantum status

- No PQC key exchange exists in Secure Client TLS, DTLS or IKEv2 as of 2026-12-05.
- Cisco's Secure Firewall roadmap (re-fetched 2026-12-05) puts remote-access TLS/DTLS with ML-KEM and ML-DSA in **ASA/FTD 11.0** (2H CY2027), pending IETF drafts. DTLS PQC is gated on DTLS 1.3 in OpenSSL, with no timeline. The roadmap does not name Secure Client.
- See `references/pqc-security.md`.

## Actions

1. Keep clients at 5.0.01242+ (current 5.1.x) and headends at ASA 9.19(1)+ / current FTD, so TLS 1.3 is negotiated.
2. On the headend, set TLS 1.2 as the minimum (1.3 preferred) with AES-GCM suites only. Disable 3DES/RC4 and legacy TLS.
3. Use short-lived ECDSA P-384 or RSA-3072 server certificates and certificate + SAML/MFA authentication.
4. Treat RA VPN sessions as harvest-now-decrypt-later exposed. Route the highest-value data over application TLS that already negotiates hybrid ML-KEM.
5. Handle DART bundles and exported profiles as sensitive.

## Verification gaps

- The TLS 1.3 cipher list and DTLS cipher behaviour in 5.1 were not read in the release notes this pass.
- No Secure Client release note on IKEv2 RA PPK or RFC 9370 [UNVERIFIED].

## Sources

- https://www.cisco.com/c/en/us/td/docs/security/asa/roadmap/asa_new_features.html (TLS 1.3 RA VPN needs Secure Client 5.0.01242; fetched 2026-12-05)
- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-05; post dated 2026-04-13)
- https://www.cisco.com/c/en/us/td/docs/security/vpn_client/anyconnect/Cisco-Secure-Client-5/release/notes/release-notes-cisco-secure-client-5-1.html (located via search 2026-12-05, not fetched)

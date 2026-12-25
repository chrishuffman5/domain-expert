# macOS Platform SSO: Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the macOS version and IdP extension in use.

Read this for: where PSSO keys and tokens live, how the IdP protects tokens for the device, FileVault interaction, and the TLS/PQC posture of IdP traffic.

## Storage encryption

- **Device keys:** after MDM deploys the PSSO configuration, macOS generates two Secure Enclave-backed device keys (Microsoft Entra documents them as the device signing key and the device encryption key). Private keys stay on the Mac and are not exported to apps or the IdP.
- **User authentication methods** (Apple): password (synced with the IdP), Secure Enclave-backed user key (passwordless), or smart card registered with the IdP.
- **Tokens:** Entra returns the PSSO Primary Refresh Token (PRT) protected for the registered Mac (encrypted to the device encryption key); macOS decrypts, validates and saves it "using operating-system protections". Apple does not state the storage location or algorithms on the pages fetched.
- The local account and its data are protected by FileVault (Secure Enclave-held keys; see `macos-mdm-deployment` `references/encryption.md`).

## Transport encryption

- All IdP traffic (registration, token requests, password sync) uses URLSession TLS to the IdP endpoints (Entra `login.microsoftonline.com`, Okta org URLs); web-based authentication is restricted to defined URLs.
- Pre-FileVault-unlock flows (web authentication, Authenticated Guest Mode, login policies) must reach the IdP without VPN, network relay or 802.1X; passkeys are unavailable at FileVault unlock.
- Device registration can include Apple device attestation; shared device keys keep a trusted IdP connection independent of the user.

## Post-quantum status

- No PQC option in PSSO: device, user and shared device keys are classical Secure Enclave keys, and Kerberos tickets are issued by the IdP with classical cryptography.
- On macOS 26, URLSession advertises hybrid `X25519MLKEM768`; whether IdP traffic is PQ-protected depends on the IdP front end.
- See the `macos` skill's `pqc-security.md` for Apple-wide status.

## Actions

1. Prefer the Secure Enclave key method over password sync; it keeps no reusable secret on the wire.
2. Require FileVault and ensure the IdP is reachable pre-unlock without VPN before enabling PSSO login policies.
3. Verify IdP endpoints with `nscurl --tls-diagnostics https://<idp-host>` from macOS 26 to see if hybrid TLS is negotiated.
4. Treat PSSO tokens and Kerberos tickets as classical; track IdP vendor PQC announcements.

## Verification gaps

- Key algorithms (curve) and token encryption format (e.g. JWE) are not stated on the Apple or Entra pages fetched on 2026-12-05.
- Okta Desktop PSSO documentation was not fetched this pass; Okta-side token protection is unstated here.
- Whether Microsoft Entra or Okta sign-in endpoints negotiate ML-KEM: not stated by the IdPs in pages fetched.

## Sources

- https://support.apple.com/guide/deployment/platform-sso-for-mac-dep7bbb05313/web (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/entra/identity/devices/macos-platform-sso-architecture (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/entra/identity/devices/macos-psso (located via search 2026-12-05, not fetched)
- https://support.apple.com/guide/security/volume-encryption-with-filevault-sec4c6dc1b6e/web (fetched 2026-12-05)
- https://support.apple.com/guide/security/secc7c82e533/web (fetched 2026-12-04 for the `macos` skill)

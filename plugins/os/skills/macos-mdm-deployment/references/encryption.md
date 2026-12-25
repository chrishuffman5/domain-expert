# macOS MDM Deployment: Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the macOS version and MDM product in use.

Read this for: enforcing FileVault, recovery-key escrow, what the MDM server ends up holding, and the TLS/identity posture of MDM, APNs and SCEP/ACME channels.

## Storage encryption

- **Internal storage is always encrypted** on Apple silicon and T2 Macs: every APFS volume gets a volume encryption key (VEK) wrapped by a key encryption key (KEK); with FileVault off the KEK is protected only by the Secure Enclave hardware UID, so a stolen running-or-booted Mac is not protected.
- **FileVault** (AES-XTS) binds the KEK to the user password plus hardware UID; all key handling happens in the Secure Enclave. Turning it on is immediate because data is already encrypted, and an anti-replay mechanism retires the UID-only key.
- **Recovery key:** a 24-character FileVault recovery key; on managed Macs the MDM service can optionally escrow it. The MDM database therefore holds disk-unlock secrets: protect it like a key vault (access control, encryption at rest, audit) per your MDM vendor's documentation.
- macOS 26+ on Apple silicon: FileVault can be unlocked over SSH after restart when Remote Login is on; treat that as a new remote unlock path to govern.
- Device identity keys (SCEP/ACME, Secure Enclave-backed where supported) live in the System keychain; they are classical (ECC/RSA).

## Transport encryption

- MDM check-in and command channels run over TLS with a device identity certificate (mTLS); APNs carries wake-ups only. Enrollment (ADE, profiles) and SCEP/ACME issuance also use TLS.
- On OS 26 these Apple-stack connections advertise hybrid `X25519MLKEM768` automatically (see the `macos` skill's `pqc-security.md`); the MDM server and any TLS-inspecting proxy decide whether it is used.
- Platform SSO configurations must reach the IdP before FileVault unlock without VPN, relay or 802.1X; plan network access accordingly (see `macos-platform-sso`).

## Post-quantum status

- Apple documents no MDM payload or DDM declaration for PQC; hybrid TLS is automatic on OS 26 for MDM, APNs and enrollment traffic.
- Device identity certificates and FileVault escrow remain classical; FileVault itself is symmetric (AES-XTS) and not Shor-exposed.
- Built-in IKEv2 VPN gains quantum-secure key exchange on OS 26.

## Actions

1. Enforce FileVault through MDM at enrollment and escrow recovery keys; restrict and audit who can read them.
2. Make the MDM server, SCEP/ACME endpoints and inspecting proxies accept `X25519MLKEM768` and large ClientHellos; test with `nscurl --tls-diagnostics`.
3. Keep device identity certificates short-lived (ACME renewal) so re-keying to PQC is a re-issue.
4. Decide policy for FileVault unlock over SSH on macOS 26 (Remote Login off unless needed).

## Verification gaps

- FileVault key size, FileVault MDM payload keys, and how escrowed keys are encrypted to the MDM were not stated in the pages fetched on 2026-12-05 (they are in Apple's FileVault payload reference, not fetched).
- Whether MDM vendors store escrowed keys encrypted at rest is vendor-specific and not covered by Apple.

## Sources

- https://support.apple.com/guide/security/volume-encryption-with-filevault-sec4c6dc1b6e/web (fetched 2026-12-05)
- https://support.apple.com/guide/deployment/intro-to-filevault-dep82064ec40/web (fetched 2026-12-05)
- https://support.apple.com/guide/deployment/platform-sso-for-mac-dep7bbb05313/web (fetched 2026-12-05)
- https://support.apple.com/guide/security/secc7c82e533/web (fetched 2026-12-04 for the `macos` skill)
- https://support.apple.com/en-gb/122756 (fetched 2026-12-04 for the `macos` skill)

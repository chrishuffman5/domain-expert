# macOS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: FileVault and the default hardware encryption on Apple silicon/T2 Macs, recovery-key escrow, system TLS behavior, and the macOS 26 hybrid ML-KEM rollout.

## Storage encryption

- **Apple silicon and T2 Macs: internal storage is always encrypted.** With FileVault off, "the volume is still encrypted but the volume encryption key is protected only by the hardware UID in the Secure Enclave." Turning FileVault on is immediate: the key encryption key becomes protected by the user's password combined with the hardware UID, and credentials are required at boot.
- Algorithm: AES-XTS. Key hierarchy: volume encryption key (VEK) wrapped by a key encryption key (KEK); all VEKs also wrapped by a media key for fast secure erase. Key handling happens in the Secure Enclave; keys are never exposed to the CPU.
- Data written and deleted before FileVault was enabled may remain forensically recoverable.
- Recovery key: 24-character key generated at enablement, stored in the keychain; organizations' device management services "can optionally escrow the key" (see `macos-mdm-deployment`).
- Intel Macs without T2: FileVault is the only full-volume protection; default state not stated in the fetched page.
- Removable/external APFS volumes are encrypted only if you choose an encrypted format.

## Transport encryption

- System TLS: URLSession and Network.framework (Apple's stack, not OpenSSL). Apps with their own stacks (Chrome/BoringSSL, Firefox/NSS, Homebrew OpenSSL, Go, Java) do not follow system behavior.
- macOS 26: TLS 1.3 connections advertise hybrid `X25519MLKEM768` by default; servers that do not support it pick another offered group. Legacy servers that cannot read large ClientHello messages may fail.
- SSH: bundled OpenSSH; macOS 26 adds a quantum-secure SSH key exchange (algorithm not named by Apple).
- VPN: built-in IKEv2 client and developer IKEv2 APIs gained quantum-secure encryption in OS 26.
- Verify with `nscurl --tls-diagnostics https://host` (macOS 26+).

## Post-quantum status

- macOS 26: hybrid ML-KEM TLS by default in URLSession/Network.framework "for all systems services and apps that use them"; PQ IKEv2 and SSH key exchange; CryptoKit ML-KEM-768/1024 and ML-DSA-65/87. iMessage PQ3 since macOS 14.4.
- No ML-DSA certificates, PQ code signing, or admin toggle documented. FileVault is symmetric (not Shor-exposed).
- Full inventory and verification: `references/pqc-security.md`.

## Actions

1. Upgrade the fleet to macOS 26 and test every server Macs depend on with `nscurl --tls-diagnostics`; fix servers or middleboxes that choke on large ClientHellos.
2. Enforce FileVault through MDM with recovery-key escrow; on Apple silicon/T2 the disk is encrypted anyway, but without FileVault the key is not bound to a user secret.
3. Make internal TLS endpoints accept `X25519MLKEM768` (TLS 1.3); TLS 1.2-only endpoints stay classical.
4. Keep third-party browsers and agents current; they negotiate PQC on their own schedules.

## Verification gaps

- The FileVault page does not state the XTS-AES key size or the Intel (non-T2) default as of 2026-12-05.
- Apple does not name the IKEv2 or SSH PQ algorithms.

## Sources

- https://support.apple.com/guide/security/volume-encryption-with-filevault-sec4c6dc1b6e/web (fetched 2026-12-05)
- https://support.apple.com/guide/security/secc7c82e533/web (Apple Platform Security, quantum-secure cryptography; fetched 2026-12-05)
- https://support.apple.com/en-gb/122756 (Prepare your network for quantum-secure encryption in TLS; fetched 2026-12-05)
- https://developer.apple.com/videos/play/wwdc2025/314/ (WWDC25 quantum-secure cryptography; located, not fetched)

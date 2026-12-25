# WSL Encryption and Post-Quantum Status

> Baseline compiled 2026-12-05 from Microsoft and distro vendor documentation fetched for the sibling `windows-client` and `ubuntu` skills. No WSL-specific page was fetched in this pass. Documentation baseline, not a runtime audit.

Read this for: where WSL data sits at rest, which TLS/SSH stack a command uses (Windows or distro), and PQC inside WSL.

## Storage encryption

- WSL adds no encryption layer of its own. WSL2 distro filesystems are `ext4.vhdx` files under `%LOCALAPPDATA%\wsl\` or `%LOCALAPPDATA%\Packages\<distro>\LocalState\` (or wherever `--import` placed them), so they are protected only by the **host volume's BitLocker** (see `windows-client`). The VHDX is not encrypted when copied off the host or exported with `wsl --export`.
- WSL1 distro files live directly on NTFS and are likewise covered only by host BitLocker.
- Secrets inside a distro (SSH keys, tokens, `~/.aws`) can be read by any process in that distro and by Windows through `\\wsl.localhost\`. Use a credential manager or agent rather than plain files.
- LUKS inside a WSL2 distro is not a documented Microsoft scenario [UNVERIFIED]. Rely on host BitLocker.

## Transport encryption

- **Two independent stacks**: Linux tools in the distro use the distro's OpenSSL/GnuTLS/OpenSSH (see `ubuntu` for versions and defaults). Windows tools (`curl.exe`, `winget`, PowerShell, `ssh.exe`) use Schannel or their own stacks (see `windows-client`).
- **Host to distro**: the 9P file server (`\\wsl.localhost`), localhost forwarding and the WSLg channels are local VM-boundary links. Microsoft does not document them as encrypted [UNVERIFIED], so treat them as local IPC, not a network trust boundary.
- **Networking**: NAT mode isolates the VM behind the host. Mirrored mode exposes WSL listeners on the host's interfaces, so any service bound to 0.0.0.0 needs its own TLS/auth.

## Post-quantum status

- No WSL PQC setting. Distro TLS/SSH get hybrid ML-KEM from OpenSSL 3.5+ / OpenSSH 10+ (for example Ubuntu 26.04: OpenSSL 3.5.5, OpenSSH 10.2p1). Older LTS images negotiate classical KEX (or NTRU Prime hybrid SSH on 24.04).
- Windows-side Schannel hybrid groups (`x25519_mlkem768` etc.) are off by default and have no effect on Linux tools in WSL, and the distro's settings do not affect Windows tools.

## Actions

1. Require BitLocker on hosts that run WSL with sensitive data; WSL's VHDX has no other at-rest protection.
2. Encrypt or vault `wsl --export` archives and copied VHDX files.
3. Check PQC in the distro (`openssl version`, `ssh -Q kex | grep mlkem`), not in Windows.
4. In mirrored mode, bind dev services to localhost or front them with TLS.

## Verification gaps

- No Microsoft Learn WSL page was fetched in this pass. Encryption of 9P/WSLg/localhost-forwarding channels and support for LUKS in WSL2 are unconfirmed.

## Sources

- https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/ (fetched 2026-12-05, via `windows-client`)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://ubuntu.com/security/notices/USN-8414-1 (fetched 2026-12-05; Ubuntu openssl versions)
- https://documentation.ubuntu.com/release-notes/26.04/summary-for-lts-users/ (fetched 2026-12-05; OpenSSH 10.2p1)

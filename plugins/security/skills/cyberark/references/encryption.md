# CyberArk PAM and Conjur Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04 and 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. docs.cyberark.com could not be fetched from this environment on 2026-12-05, so PAM-side facts below come from this skill's existing material, CyberArk's GitHub sources, and page titles located via search.

## Storage encryption

- **Digital Vault (PAM Self-Hosted):** always on. Every stored object (passwords, files, PSM recordings) is encrypted individually with AES-256 under a Safe key, which is wrapped by the Server key, which is protected by the Master/Operator key kept offline (Master CD/USB) with a separate Recovery key. See `architecture.md` for the chain.
- **Where the Server key lives:** CyberArk documents HSM key management for the Vault, including Distributed Vaults (located via search 2026-12-05, not fetched). Use an HSM in production so the key that unlocks the whole Vault never sits on disk.
- **Vault hardening:** the Vault server is a dedicated, hardened Windows host; CyberArk publishes Digital Vault security standards (located via search, not fetched).
- **Conjur / Secrets Manager Self-Hosted:** secret values are encrypted with Slosilo symmetric AES-256-GCM (v2.0+) under the Conjur data key. CyberArk documents server key encryption methods (HSM or other key protection) and a Cryptography page (located via search 2026-12-05, not fetched).
- **Conjur Leader/Follower database:** PostgreSQL inside the appliance; secrets stay AES-256-GCM encrypted inside the replicated database.
- **Privilege Cloud, Conjur Cloud, Secrets Hub (SaaS):** CyberArk-operated storage; no at-rest algorithm or customer-managed key statement was read for this baseline.
- **Credential files on components** (CreateCredFile output for CPM/PSM/PVWA/CP): CyberArk documents the CreateCredFile utility for these files (located via search, not fetched). Protect the hosts as Tier 0.

## Transport encryption

- **Components to Vault (port 1858):** CyberArk's own Vault protocol. CyberArk documents a "Configure TLS protocol for the Vault" procedure (located via search 2026-12-05, not fetched); TLS versions, defaults and key exchange are not stated in pages read.
- **PVWA, CCP (IIS on Windows):** TLS from Windows SChannel. Configure versions and suites at the OS level; see the `windows-server` skill (os plugin) for SChannel registry/policy settings.
- **PSM (RDP):** RDP TLS/CredSSP via SChannel on the PSM server.
- **PSM for SSH (PSMP, Linux):** the host's OpenSSH decides KEX, ciphers and host keys.
- **CPM to targets:** whatever the target protocol uses (WinRM/RPC, SSH, database TLS, REST). Enforce TLS on the target side.
- **Conjur:** NGINX with OpenSSL in the `cyberark/ubuntu-ruby-fips` based image; clients connect over HTTPS with the Conjur CA certificate. Access tokens are signed with RSA-2048 Slosilo keys.
- **Secrets Hub to clouds:** cloud API TLS (AWS, Azure, GCP endpoints decide the groups).

## Post-quantum status

- No CyberArk PQC product statement or roadmap for PAM, Privilege Cloud, Conjur or Secrets Hub found as of 2026-12-05.
- Vault and Conjur storage (AES-256) is quantum-resistant; exposure is in transport (HNDL on retrieved credentials) and RSA-2048 token signing.
- Windows SChannel ML-KEM groups are off by default and need Server 2025 build 29550+ (Learn, fetched 2026-12-05), so PVWA/CCP/PSM are classical today. PSMP follows OpenSSH (10.0 defaults to `mlkem768x25519-sha256`).
- Full inventory, verification commands and interim hardening: `pqc-security.md`.

## Actions

1. Move the Vault Server key into an HSM and keep the Master/Recovery keys offline under split custody.
2. Keep port 1858 on segmented component subnets; configure the Vault TLS protocol per CyberArk's procedure and record the version in your crypto inventory.
3. Front internet- or WAN-facing PVWA, CCP and Conjur with a proxy offering `X25519MLKEM768`; require TLS 1.2+ (1.3 preferred) in SChannel on PVWA/CCP/PSM.
4. Run PSMP on an OS whose OpenSSH offers a PQ KEX; never strip it with `KexAlgorithms`.
5. Rotate privileged credentials with CPM so captured traffic ages out quickly.

## Verification gaps

- Vault protocol TLS versions, defaults and key exchange: not read (docs.cyberark.com unreachable 2026-12-05).
- Privilege Cloud / Conjur Cloud / Secrets Hub at-rest algorithm and BYOK options: not stated in pages read as of 2026-12-05.
- Server key storage without an HSM and the supported HSM list: not read.

## Sources

- https://docs.cyberark.com/pam-self-hosted/latest/en/content/pas%20inst/tls-configure-vault.htm (located via search 2026-12-05, not fetched)
- https://docs.cyberark.com/pam-self-hosted/latest/en/content/pas%20inst/configuring-hsm-key-management-for-the-dv-vault.htm (located via search 2026-12-05, not fetched)
- https://docs.cyberark.com/pam-self-hosted/latest/en/content/security/cyberark-dv-server-security-standards-requirements.htm (located via search 2026-12-05, not fetched)
- https://docs.cyberark.com/secrets-manager-sh/latest/en/content/conjur/cryptography.html (located via search 2026-12-05, not fetched)
- https://docs.cyberark.com/secrets-manager-sh/12.7/en/content/deployment/masterkeyencryption/serverkeyencryptionmethods.htm (located via search 2026-12-05, not fetched)
- https://docs.cyberark.com/pam-self-hosted/latest/en/content/pasimp/createcredfile-utility.htm (located via search 2026-12-05, not fetched)
- https://github.com/cyberark/slosilo/blob/master/README.md (fetched 2026-12-04)
- https://github.com/cyberark/slosilo/blob/master/lib/slosilo/key.rb (fetched 2026-12-04)
- https://github.com/cyberark/conjur/blob/master/Dockerfile (fetched 2026-12-04)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)

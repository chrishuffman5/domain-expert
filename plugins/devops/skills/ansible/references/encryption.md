# Ansible Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Ansible Vault** encrypts variables and whole files; nothing else Ansible keeps on disk is encrypted by default (inventories, `group_vars`, facts caches, retry files, logs).
- Format: header `$ANSIBLE_VAULT;1.1;AES256` (1.2 adds a vault ID label). `AES256` is the only supported cipher: AES in CTR mode, padding per RFC 5652 6.3.
- Key derivation: PBKDF2 with SHA256, 10000 iterations, per-file salt; output split into a 32-byte cipher key, a 32-byte HMAC key and a 16-byte IV. Ciphertext is authenticated with HMAC (encrypt-then-MAC).
- The key is the vault password: there is no KMS integration in core. Supply it from a secret manager through a `--vault-id` client script, never a plaintext file in the repo.
- Vault leaks outside the cipher: your editor (swap/backup files) and secrets typed on the command line (shell history). Decrypted values also appear in task output unless `no_log: true`.
- AAP: Controller stores credentials in its database; its at-rest scheme is documented in the AAP docs, not checked here (see Verification gaps).

## Transport encryption

- **Linux/Unix targets**: the `ssh` connection plugin runs the control node's (or execution environment's) OpenSSH client; KEX, ciphers and host keys come from that client and the target `sshd`.
- **paramiko** plugin (ansible-core 2.20 and older; removed in 2.21): Python SSH library; KEX list depends on the Paramiko release.
- **Windows targets**: WinRM/PSRP over HTTPS (5986) using Python TLS (control node OpenSSL) to the target's SChannel. Never use HTTP/5985 with Basic auth.
- **Modules and lookups** calling APIs (`uri`, cloud collections, `hashi_vault`): Python `ssl` on the control node's OpenSSL; keep `validate_certs: true`.
- **AAP**: Controller UI/API and Automation Hub over HTTPS; Receptor mesh links use mutual TLS. TLS versions for these are not stated on the pages read.

## Post-quantum status

- SSH: OpenSSH 10 defaults to hybrid `mlkem768x25519-sha256`; Paramiko 5.1.0 (2026-10-17) adds it when the installed `cryptography` exposes ML-KEM. Both ends must support it or the session falls back to classical.
- TLS (WinRM, APIs): hybrid `X25519MLKEM768` needs OpenSSL 3.5+ on the control node; Windows SChannel hybrid groups are off by default (see the `os` plugin's `windows-server` skill).
- Vault AES-256 is not a quantum priority; host/user keys and collection GPG signatures stay classical.
- Details, pinning and rollout playbook: `pqc-security.md`.

## Actions

1. Build control nodes and EEs on OpenSSH 10+ / OpenSSL 3.5+; check `ssh -Q kex | grep mlkem` and `-vvvv` for `kex: algorithm`.
2. Use the `ssh` connection plugin; if `paramiko` is still required (2.20 and older), pin 5.1.0+ with an ML-KEM-capable `cryptography`.
3. Feed vault passwords from a secret manager via `--vault-id` scripts; mark secret-handling tasks `no_log: true`.
4. Keep WinRM on HTTPS with certificate validation; enable SChannel hybrid groups on Windows targets when patch levels allow.
5. Push PQ crypto policy fleet-wide with Ansible (`DEFAULT:PQ` on RHEL 9.7, default on RHEL 10.1+).

## Verification gaps

- AAP Controller credential encryption at rest and Receptor TLS versions/Go toolchain: not checked in this pass.
- `ansible-pylibssh` (libssh) PQ KEX support: not stated in vendor docs as of 2026-12-05.
- Minimum `cryptography` version that exposes ML-KEM to Paramiko: not stated in the changelog entry.

## Sources

- https://docs.ansible.com/projects/ansible/latest/vault_guide/vault_using_encrypted_content.html (fetched 2026-12-05)
- https://docs.ansible.com/ansible/latest/vault_guide/vault_encrypting_content.html (fetched 2026-12-05)
- https://www.paramiko.org/changelog.html (fetched 2026-12-05)
- https://www.openssh.com/releasenotes.html (fetched 2026-12-04 by an earlier agent)
- https://access.redhat.com/security/pqc/rhel (fetched 2026-12-04 by an earlier agent)

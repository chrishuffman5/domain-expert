# Ansible Network Automation Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the controller's installed ansible-core, `ansible.netcommon`, ansible-pylibssh/libssh and Paramiko versions.

## Storage encryption

Ansible is agentless: what it stores lives on the controller (or AWX/AAP), not on the devices.
- **Credentials**: inventory/group_vars secrets are plaintext unless encrypted with Ansible Vault (symmetric AES-256) or pulled from an external secrets backend at runtime. Vault protection is only as strong as the vault password and where it is kept.
- **Config backups** (`backup: yes` on `*_config` modules) are written as plaintext files under `dir_path`. They contain device secrets (type-7/type-9 hashes, SNMP communities, keys), so put that directory on encrypted storage with tight permissions, and never push it to Git unencrypted.
- **known_hosts**: `host_key_auto_add` defaults to `true`, so unknown device host keys are written to the user's known_hosts when the connection closes (trust on first use).
- Device-side secret storage (type-6/7/8/9 passwords, key stores) is decided by each network OS; see the device skills.

## Transport encryption

- **network_cli** (SSH): `ssh_type` choices `libssh`, `paramiko`, `auto` (default). `auto` uses ansible-pylibssh if installed, otherwise Paramiko. The `paramiko` choice is deprecated "and will be removed in a release after 2028-02-01". Set with `ansible_network_cli_ssh_type`, `ANSIBLE_NETWORK_CLI_SSH_TYPE` or `[persistent_connection] ssh_type`. The page exposes no KEX/cipher options: the SSH library's defaults and the device's offer decide.
- **Host key checking**: `host_key_checking` defaults to `true`. Never set it to false outside a lab.
- **netconf**: SSH (port 830) through ncclient, which uses Paramiko by default; `ansible_netconf_libssh: true` selects libssh.
- **httpapi**: HTTPS when `ansible_httpapi_use_ssl: true`; otherwise plaintext HTTP. Keep `ansible_httpapi_validate_certs` true in production; TLS is negotiated by the controller's Python/OpenSSL build.
- AWX/AAP controller-to-node and API channels are covered by the `ansible` skill (devops plugin).

## Post-quantum status

- Ansible has no PQC setting; the SSH/TLS library on the controller and the device negotiate.
- **Paramiko 5.1.0 (2026-10-17) added `mlkem768x25519-sha256`**, enabled automatically when the installed `cryptography` exposes ML-KEM and preferred over classical methods.
- libssh 0.12 ML-KEM support [UNVERIFIED this pass]. httpapi needs Python linked to OpenSSL 3.5+ for `X25519MLKEM768`.
- Most network OSes do not yet offer PQ SSH, so the session is classical until the device side changes.

## Actions

1. Encrypt every credential with Ansible Vault or an external secrets backend; never leave plaintext passwords in inventory.
2. Store `backup:` output on encrypted, access-controlled storage; treat it as secret material.
3. Keep `host_key_checking: true` and pre-seed known_hosts for devices instead of relying on auto-add.
4. Pin `ansible_network_cli_ssh_type: libssh` (Paramiko is deprecated for network_cli), and keep Paramiko 5.1+ with a current `cryptography` for netconf so ML-KEM is used wherever devices offer it.
5. Run `httpapi` with `use_ssl: true` and certificate validation on, from a controller Python linked to OpenSSL 3.5+.

## Verification gaps

- ansible-pylibssh's bundled libssh version and its default KEX list were not checked this pass.
- The Ansible Vault cipher/KDF details were not re-fetched this pass.
- ncclient's Paramiko KEX selection (whether it inherits Paramiko 5.1 defaults unchanged) not stated in pages read.

## Sources

- https://docs.ansible.com/projects/ansible/latest/collections/ansible/netcommon/network_cli_connection.html (fetched 2026-12-05; ansible.netcommon 8.8.0)
- https://www.paramiko.org/changelog.html (fetched 2026-12-05; Paramiko 5.1.0 ML-KEM entry)

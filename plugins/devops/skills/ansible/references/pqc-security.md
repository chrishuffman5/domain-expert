# Ansible: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Ansible has no cryptographic transport of its own. Linux targets are reached through the **OpenSSH client on the control node** (or, on ansible-core 2.20 and older, paramiko), Windows targets through WinRM/PSRP over HTTPS from Python, and lookups/modules call APIs through Python's `ssl` module (the control node's OpenSSL). PQC is therefore decided by the control node's OpenSSH and OpenSSL, the managed node's `sshd`, and the remote API endpoints. Ansible is also the tool you use to roll PQ settings out across the fleet.

No Ansible- or Red Hat AAP-specific PQC statement was found in vendor documentation as of 2026-12-04 (no web fetch was made in this pass; see Sources for inherited facts).

## Quantum exposure inventory

| Channel | Crypto | Quantum risk | Priority |
|---|---|---|---|
| Control node -> Linux/Unix hosts (`ansible_connection: ssh`) | OpenSSH KEX + host/user key signatures | Harvest-now-decrypt-later (HNDL) of everything pushed: modules, templated configs, `no_log` secrets, `become` passwords | **Urgent**: key exchange |
| `paramiko` connection plugin (removed in ansible-core 2.21) | Python SSH library KEX | HNDL; Paramiko 5.1.0+ adds `mlkem768x25519-sha256` (only when the installed `cryptography` exposes ML-KEM); older releases are classical | Urgent: check version before use |
| WinRM/PSRP over HTTPS (5986) | Python `ssl` (control node OpenSSL) to Windows SChannel | HNDL of credentials and payloads | Urgent; Windows side is off by default (below) |
| Lookups and modules hitting APIs (`hashi_vault`, `amazon.aws`, `azure.azcollection`, `uri`) | Python TLS via OpenSSL / SDK | HNDL of retrieved secrets | Urgent |
| AAP Controller UI/API, Automation Hub, Receptor mesh (port 27199, mutual TLS) | TLS / mTLS | HNDL of job output, credentials, inventory | Urgent |
| SSH host keys and user keys (`ssh-ed25519`, `ssh-rsa`, `ecdsa-sha2-*`) | Classical signatures | Forgery/impersonation once a CRQC exists; not HNDL | Medium |
| Ansible Vault (`$ANSIBLE_VAULT;1.2;AES256;...`) | Symmetric AES-256, password-derived key | Not materially weakened by quantum computers at 256 bits; password strength is the real limit | Low |
| Collection/EE signatures (GPG) and Galaxy downloads | OpenPGP signatures; TLS | Forgery later (long-lived signing keys) | Medium |

## Vendor PQC status (inherited)

- **OpenSSH (control node client and target `sshd`)**: OpenSSH 9.0 made the hybrid `sntrup761x25519-sha512` the default KEX; OpenSSH 10.0 made `mlkem768x25519-sha256` (ML-KEM-768 + X25519) the default. Both ends must support the algorithm or the session silently negotiates classical `curve25519-sha256`. Source: OpenSSH release notes.
- **OpenSSH signatures**: no post-quantum host or user key type is offered by OpenSSH [UNVERIFIED against the newest release notes]. Host keys and `authorized_keys` stay Ed25519/ECDSA/RSA.
- **Distros**: RHEL 10.1+ puts PQ algorithms in the DEFAULT crypto policy, and RHEL 9.7 offers them opt-in with `DEFAULT:PQ`; Debian 13 and Ubuntu 26.04 [UNVERIFIED for Ubuntu] ship OpenSSL 3.5 (see the `os` plugin's `debian` and `ubuntu` skills). Source: Red Hat PQC page.
- **OpenSSL 3.5** (control-node Python, `pywinrm`, SDKs) adds ML-KEM and makes `X25519MLKEM768` a default key share [source located via search by an earlier agent].
- **Paramiko**: 5.1.0 (2026-10-17) added `mlkem768x25519-sha256`, enabled automatically when the installed `cryptography` library exposes ML-KEM. Source: Paramiko changelog.
- **Windows targets**: SChannel hybrid groups are **off by default**; see the `os` plugin's `windows-server` / `windows-client` skills for the group names, patch levels, and Microsoft sources.
- **AAP**: Receptor is a Go program [UNVERIFIED Go version per AAP release]; Go 1.24+ offers `X25519MLKEM768` by default only when the main module's `go.mod` `go` line is >= 1.24. Controller/Hub TLS is terminated by the platform's web front end on RHEL, so it follows the RHEL crypto policy [UNVERIFIED].

## Configuration

**1. Upgrade the control node / execution environment first.** The SSH client lives in the EE image when you run under AAP or `ansible-navigator`, so rebuild EEs on a base with OpenSSH 10+ and OpenSSL 3.5+ (for example a RHEL 10.1+, Debian 13, or Ubuntu 26.04 base).

**2. Use the `ssh` connection plugin.** The `paramiko` plugin was removed in ansible-core 2.21; if you still use it on 2.20 or older, require Paramiko 5.1.0+ with an ML-KEM-capable `cryptography`.

**3. Optionally pin PQ KEX in `ansible.cfg`** (only after every target supports it; an unknown name in the client list is a hard error):

```ini
[ssh_connection]
ssh_args = -o ControlMaster=auto -o ControlPersist=60s -o KexAlgorithms=mlkem768x25519-sha256,sntrup761x25519-sha512
```

For a mixed fleet, scope it per group in inventory instead:

```yaml
# group_vars/pq_ready.yml
ansible_ssh_extra_args: "-o KexAlgorithms=mlkem768x25519-sha256,sntrup761x25519-sha512"
```

**4. Use Ansible to push PQ settings to the fleet.**

```yaml
- name: Read current crypto policy (RHEL 9.7+)
  ansible.builtin.command: update-crypto-policies --show
  register: cp
  changed_when: false
  when: ansible_facts['distribution'] == 'RedHat' and ansible_facts['distribution_major_version'] == '9' and ansible_facts['distribution_version'] is version('9.7', '>=')

- name: Enable PQ algorithms system-wide (RHEL 9.7 opt-in policy)
  ansible.builtin.command: update-crypto-policies --set DEFAULT:PQ
  when: cp is not skipped and cp.stdout != 'DEFAULT:PQ'

- name: Prefer PQ KEX in sshd (OpenSSH 9.9+/10 targets only)
  ansible.builtin.copy:
    dest: /etc/ssh/sshd_config.d/10-pq-kex.conf
    content: "KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512,curve25519-sha256\n"
    validate: /usr/sbin/sshd -t -f %s
  notify: restart sshd
```

On RHEL, prefer the crypto policy over a hand-written `KexAlgorithms` line, because the policy also covers OpenSSL and GnuTLS consumers. The `validate` check catches OpenSSH builds that do not know `mlkem768x25519-sha256` [the exact first OpenSSH release with this algorithm, before 10.0, is UNVERIFIED].

**5. Windows/WinRM**: keep WinRM on HTTPS, and enable SChannel hybrid groups on targets (see the `os` plugin's `windows-server` skill) when the patch level allows. Until then, WinRM key exchange is classical.

## Verification

```bash
# Control node (or inside the EE image)
ssh -V
ssh -Q kex | grep -E 'mlkem|sntrup'
python3 -c 'import ssl; print(ssl.OPENSSL_VERSION)'      # OpenSSL used by modules/lookups/pywinrm

# What a real Ansible connection negotiated (-vvvv passes -vvv to ssh)
ansible web1 -m ansible.builtin.ping -vvvv 2>&1 | grep -i 'kex: algorithm'
# Expect: debug1: kex: algorithm: mlkem768x25519-sha256

# Target sshd effective config, fleet-wide
ansible all -b -m ansible.builtin.command -a 'sshd -T' 2>/dev/null | grep -iE ' \| |^kexalgorithms'
ansible all -m ansible.builtin.command -a 'ssh -V'

# TLS endpoints (AAP controller, Vault, WinRM listener), OpenSSL 3.5+ client
openssl s_client -connect controller.example.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
```

A handshake failure with `-groups X25519MLKEM768` alone means the endpoint has no ML-KEM support.

## Interim hardening

- Inventory OpenSSH versions on the control node, EEs, and every target (`ssh -V` ad-hoc run above); hosts below 9.0 have no hybrid KEX at all.
- Treat everything Ansible pushes as HNDL-exposed: keep secrets out of templated files where possible and fetch them on the target at runtime, or use short-lived credentials.
- Use strong Ansible Vault passwords from a secret manager (`--vault-id` with a script), and rotate them; AES-256 itself is fine.
- Keep host keys Ed25519 and use SSH certificates with short validity where possible, so a future move to PQ signatures is a CA change rather than a key-by-key rollout.
- Do not use `paramiko` for production hosts unless it is 5.1.0+ and `-vvvv` shows `mlkem768x25519-sha256` negotiated.

## Gaps and roadmap

- No PQ SSH signature keys; host and user authentication remains classical [UNVERIFIED].
- `ansible-pylibssh` (libssh) PQ KEX support [UNVERIFIED]; paramiko confirmed from 5.1.0.
- AAP/Receptor PQC status and Go toolchain per release [UNVERIFIED]; no Red Hat AAP PQC roadmap found in this pass.
- Windows targets need SChannel hybrid groups enabled manually.

## Sources

- OpenSSH release notes (9.0 `sntrup761x25519-sha512` default; 10.0 `mlkem768x25519-sha256` default): https://www.openssh.com/releasenotes.html (fetched 2026-12-04 by an earlier agent)
- Red Hat, PQC in RHEL: https://access.redhat.com/security/pqc/rhel (fetched 2026-12-04 by an earlier agent)
- Paramiko changelog (5.1.0 adds `mlkem768x25519-sha256`): https://www.paramiko.org/changelog.html (fetched 2026-12-05)
- Go GODEBUG history (`tlsmlkem`, go.mod `go` line rule): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
- OpenSSL 3.5 release notes: https://openssl-library.org/news/openssl-3.5-notes (located via search 2026-12-04 by an earlier agent, not fetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard)
- NIST IR 8547 (transition timeline): https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04 by an earlier agent)

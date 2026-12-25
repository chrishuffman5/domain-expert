# Bash Encryption and Post-Quantum Status

> Baseline from vendor documentation, 2026-12-05. Documentation baseline, not a runtime audit: verify the tools installed on the host.

## Storage encryption

- Bash itself encrypts nothing. Its on-disk state is plaintext: `~/.bash_history`, rc files, and any secrets scripts write to files or environment dumps.
- Keep secrets out of history: read them with `read -rs`, pass via files with `umask 077` / `chmod 600`, or fetch from a secret manager at runtime. Use `HISTCONTROL=ignorespace` and never put tokens on the command line (`ps` and history expose them).
- File encryption in scripts comes from external tools: `openssl enc` (always with `-aes-256-*` and `-pbkdf2`), `gpg`, or `age`.

## Transport encryption

- Bash has no TLS stack. Network security comes from the tools a script calls:
  - `curl` / `wget`: TLS from the library they were built against (`curl -V` shows it; commonly OpenSSL on Linux). Never use `-k` / `--insecure` in scripts.
  - `openssl s_client`: OpenSSL's own TLS.
  - `ssh`, `scp`, `rsync -e ssh`: OpenSSH transport.
- `/dev/tcp/host/port` redirection is plaintext TCP; never send secrets over it.

## Post-quantum status

- Inherited entirely from the tools: OpenSSL 3.5+ includes `X25519MLKEM768` in its default groups, so `curl`/`openssl` built on it negotiate hybrid TLS when the server supports it.
- OpenSSH 10.0+ uses `mlkem768x25519-sha256` as the default key exchange. OpenSSH 10.1+ also warns when a connection has no post-quantum key exchange (`WarnWeakCrypto` in `ssh_config`); treat the warning as a server to upgrade, not as noise to disable.
- Scripts that pin classical-only `KexAlgorithms` or `--curves` remove the hybrid.

## Actions

1. Audit hosts with `openssl version`, `curl -V`, and `ssh -V`; target OpenSSL 3.5+ and OpenSSH 10+.
2. Remove `-k`, `--insecure`, `StrictHostKeyChecking=no`, and classical-only KEX/curve pins from scripts.
3. Keep secrets out of argv, history, and world-readable files.
4. Encrypt long-lived files with AES-256 (`openssl enc -pbkdf2`), `age`, or GPG; avoid RSA key transport for archives.

## Verification gaps

- Which TLS backend a given distro's `curl` uses varies by build; check `curl -V` per host.
- No sources were re-fetched for this file in the 2026-12-05 round (fetch budget); the OpenSSL 3.5 and OpenSSH 10 defaults are repo-wide verified facts.

## Sources

- https://www.gnu.org/software/bash/manual/ (Bash reference manual; no crypto features; not fetched 2026-12-05)
- https://openssl-library.org/news/openssl-3.5-notes (verified in earlier rounds, not re-fetched 2026-12-05)
- https://www.openssh.com/releasenotes.html (verified in earlier rounds, not re-fetched 2026-12-05)
- https://curl.se/docs/ (curl documentation; not fetched 2026-12-05)

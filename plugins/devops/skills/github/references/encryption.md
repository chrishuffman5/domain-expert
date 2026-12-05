# GitHub Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (github.com, GHE.com data residency, or GitHub Enterprise Server).

Read this for: what GitHub encrypts, Git over SSH/HTTPS transport, post-quantum SSH key exchange on github.com, GHES cipher configuration.

## Storage encryption

- Repository data, issues and PR content live on GitHub's infrastructure; a GitHub at-rest algorithm and customer-managed key options were not checked in this pass (see Verification gaps). Treat private repository contents as readable by anyone who gets the Git history.
- Secrets for Actions, Dependabot and Codespaces are encrypted client-side with libsodium sealed boxes before they reach GitHub (see the `github-actions` skill's `references/encryption.md`).
- Never commit secrets, even encrypted to classical keys: Git history is permanent and forks/clones copy it out of your control.

## Transport encryption

- **Git over SSH** (port 22, `ssh.github.com:443` fallback): server-side OpenSSH-compatible KEX list run by GitHub. Pin GitHub's published host keys in `known_hosts`; they are also published through the API (`/meta`).
- **Git over HTTPS / REST / GraphQL / web UI**: TLS terminated by GitHub; no GitHub statement on HTTPS key-exchange groups was found in this pass.
- **GitHub Enterprise Server**: admins set TLS 1.2/1.3 cipher suites and SSH KEX/cipher/MAC lists with `ghe-crypto` / `ghe-config github-ssl.*` (`ssh-kex-algorithms`, `tlsv13-ciphersuites`); an empty value means GitHub's secure defaults. The docs do not name TLS groups or PQ algorithms; run `ghe-crypto list ssh-kex-algorithms` to see what your release offers.
- **Webhooks**: outbound HTTPS from GitHub to your endpoint, authenticated with an HMAC (`X-Hub-Signature-256`). Your receiver's TLS stack decides PQ for that leg.

## Post-quantum status

- **SSH**: GitHub enabled the hybrid `sntrup761x25519-sha512` (and `@openssh.com` alias) KEX on github.com and GHE.com data residency regions (not the US region) on 2025-09-17; GHES 3.19 includes it. Clients need OpenSSH 9.0+; older clients fall back to classical silently. The post names no ML-KEM KEX, so OpenSSH 10 (default `mlkem768x25519-sha256`) still lands on sntrup761 against github.com unless GitHub adds ML-KEM later.
- **HTTPS**: GitHub's post states the change "doesn't impact HTTPS access at all"; HTTPS PQ status is undocumented.
- **Signatures**: commit/tag signing (GPG, SSH, Sigstore/gitsign) and SSH auth keys are classical.

## Actions

1. Prefer Git over SSH from OpenSSH 9.0+ clients for private repositories and confirm with `ssh -v -T git@github.com 2>&1 | grep 'kex: algorithm'` (expect `sntrup761x25519-sha512`).
2. On GHES, upgrade to 3.19+ and never pin `github-ssl.ssh-kex-algorithms` to a classical-only list copied from old hardening guides.
3. Prefer short-lived credentials (GitHub Apps, fine-grained tokens with expiry) over long-lived PATs, so harvested HTTPS traffic yields only expired tokens.
4. Keep release signing on KMS-backed or keyless (Sigstore) flows so it can move to ML-DSA later.

## Verification gaps

- github.com at-rest encryption algorithm and enterprise customer-managed key options: not checked as of 2026-12-05.
- PQ key exchange on HTTPS endpoints (git, API, web): not stated by GitHub as of 2026-12-05.
- ML-KEM (`mlkem768x25519-sha256`) on github.com SSH: not stated in the 2025-09 post.

## Sources

- GitHub Blog, "Post-quantum security for SSH access on GitHub" (2025-09-15): https://blog.github.com/engineering/platform-security/post-quantum-security-for-ssh-access-on-github/ (fetched 2026-12-05)
- GHES 3.21, Configuring TLS and SSH ciphers: https://docs.github.com/en/enterprise-server@3.21/admin/configuring-settings/hardening-security-for-your-enterprise/configuring-tls-and-ssh-ciphers (fetched 2026-12-05)
- GitHub Docs, Secrets (libsodium sealed boxes): https://docs.github.com/en/actions/concepts/security/secrets (fetched 2026-12-05)
- GitHub Changelog, SSH host keys published in the API: https://github.blog/changelog/2022-01-18-githubs-ssh-host-keys-are-now-published-in-the-api/ (located via search 2026-12-05, not fetched)

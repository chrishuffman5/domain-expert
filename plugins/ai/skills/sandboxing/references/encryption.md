# Agent Sandboxing: Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running versions. Each claim is sourced from the vendor of that product only (Anthropic for Claude Code/`srt`, OpenAI for Codex).

## Storage encryption (secrets exposure inside the boundary)

Sandboxes add no at-rest encryption; the question is which secrets the sandboxed process can read.

- **Claude Code Bash sandbox:** commands inherit Claude Code's environment, "including any secrets in its environment", and can read most of the computer. From v2.1.341 common credential locations (SSH, AWS, gcloud, Azure, Okta, Vault, Terraform, GnuPG, Claude tokens) are hidden by default; npm, GitHub CLI, Git, Docker and Kubernetes credentials and environment variables are not. `sandbox.credentials` restricts what you add; `deny` unsets variables and blocks file reads.
- **Credential masking (`mask`):** the command sees a per-session sentinel and the proxy substitutes the real value only for allowed `injectHosts`. On Linux/WSL2 commands read a sentinel copy of the file; on macOS they can't read it at all. Masking falls back to `deny` for directories, globs, files over 8 MiB or non-UTF-8 files. `mask`, `tlsTerminate` and related keys are honored only from user, managed or `--settings` files, never from a repository's `.claude/settings*.json`.
- **Scope:** `sandbox.credentials` covers sandboxed Bash only; set `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` to strip credentials from all subprocesses.
- **Containers/VMs:** keep credentials outside the boundary and inject them through a host-side proxy (Anthropic secure-deployment guidance; see `egress-and-secrets.md` for the mount exclusion list).
- **Claude Code on the web:** a separate proxy holds the GitHub token outside the VM sandbox and issues scoped credentials inside it.
- **OpenAI Codex (cloud, legacy environments):** secrets configured for cloud environments are available only during setup and removed before the agent phase. Local CLI credential storage is not described on the pages read.

## Transport encryption (egress proxies and TLS interception)

- **Claude Code built-in proxy:** runs on the host outside the sandbox; commands reach it via `HTTP_PROXY`/`HTTPS_PROXY`/`ALL_PROXY`. It allows by requested hostname and by default does **not** terminate or inspect TLS, so TLS stays end-to-end and the agent runtime negotiates the groups. Non-TCP traffic (UDP, QUIC/HTTP/3, ICMP) cannot leave.
- **`network.tlsTerminate` (experimental):** the proxy terminates TLS itself, required for `mask` substitution; it adds no content filtering. In `srt`, a MITM CA signs intercepted certificates and `excludeDomains` bypasses termination for mTLS and certificate-pinning clients.
- **Upstream corporate proxy:** allowed connections are tunnelled through it (`http://` or `https://` proxy URL). With `httpProxyPort`/`socksProxyPort` your proxy owns all filtering; with a MITM proxy and custom CA on macOS, set `enableWeakerNetworkIsolation`.
- **Known gap:** hostname-only allow decisions permit domain fronting; for stronger guarantees use a TLS-terminating custom proxy and install its CA inside the sandbox.
- **Trust store / mTLS for Claude Code:** `CLAUDE_CODE_CERT_STORE`, `NODE_EXTRA_CA_CERTS`, `CLAUDE_CODE_CLIENT_CERT` (see `egress-and-secrets.md`). Claude API traffic is TLS 1.2+ (see the `claude-api` skill).
- **OpenAI Codex:** local CLI/IDE runs with network off by default; sandboxed networking honors an upstream proxy (`allow_upstream_proxy`, default `true`); proxy listeners stay on loopback (`dangerously_allow_non_loopback_proxy`, default `false`); its DNS-rebinding check "reduces" but does not eliminate risk. TLS handling is not described.

## Post-quantum status

- Sandboxes add no crypto. A CONNECT-only proxy leaves hybrid `X25519MLKEM768` negotiation to the agent runtime (OpenSSL 3.5+; Node.js per the `cli-scripting:nodejs` skill; Go 1.24+ with `go.mod` `go` >= 1.24).
- A terminating proxy (`tlsTerminate`, mitmproxy/Envoy/Squid bump) re-terminates both legs, so its own TLS library chooses the groups; an older build downgrades every agent to classical key exchange. No vendor states which groups the `srt`/Claude Code terminating proxy offers.
- The interception CA is a long-lived signing key; no PQ CA option is documented.

## Actions

1. Keep TLS end-to-end (default CONNECT) unless you need `mask`; enable `tlsTerminate` only with `excludeDomains` for mTLS/pinned clients.
2. List every credential file and variable the default hiding does not cover in `sandbox.credentials` (`deny` or `mask`); environment variables are never covered by default.
3. Treat any interception CA as a high-value key: short lifetime, scoped trust, rotation plan; never commit it to the repo.
4. Test from inside the sandbox: `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768`; success outside but failure inside means the proxy strips the hybrid group.
5. For Codex cloud, put secrets in environment secrets (setup-only), not plain environment variables.

## Verification gaps

- TLS library and groups of the Claude Code/`srt` terminating proxy, and where its MITM CA key is stored: not stated on the sandboxing page as of 2026-12-05.
- Codex: TLS/CA handling, current (non-legacy) cloud secret handling and local `auth.json`/keyring storage not stated on the pages read.

## Sources

- https://code.claude.com/docs/en/sandboxing (fetched 2026-12-05)
- https://code.claude.com/docs/en/agent-sdk/secure-deployment (fetched 2026-08-05; see `egress-and-secrets.md`)
- https://code.claude.com/docs/en/sandbox-environments (Claude Code on the web; fetched 2026-08-05; see `egress-and-secrets.md`)
- https://code.claude.com/docs/en/network-config (CA/mTLS env vars; fetched 2026-08-05)
- https://github.com/anthropics/sandbox-runtime (fetched 2026-08-05; see `sandbox-runtime.md`)
- https://learn.chatgpt.com/docs/agent-approvals-security (OpenAI Codex; fetched 2026-12-05)
- https://learn.chatgpt.com/docs/sandboxing (OpenAI Codex; fetched 2026-12-05)
- https://go.dev/doc/godebug (Go runtime; fetched 2026-12-04 by an earlier agent)

Re-verified 2026-12-25: https://code.claude.com/docs/en/sandbox-reference.md (default-hidden credentials)

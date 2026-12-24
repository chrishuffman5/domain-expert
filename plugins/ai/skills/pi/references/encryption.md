# pi Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (`pi.dev/docs/latest/*` now redirects to `docs.pi.dev/latest/*`). Documentation baseline, not a runtime audit: verify against the installed `@earendil-works/pi-coding-agent` version.

## Storage encryption

- **Credentials:** `/login` (OAuth subscription logins and API keys) "saves the resulting credential in" `~/.pi/agent/auth.json`. The docs do not say it is encrypted or what file mode it gets; they warn it "can contain API keys and OAuth tokens" and to "Keep it private and do not commit it". Treat it as plaintext.
- **Avoiding disk:** a key can be a `!command` that reads from a secret manager, "without writing the resolved key to disk". `/logout` does not unset env vars, remove keys from `models.json`, or revoke the credential at the provider.
- **`models.json`** can hold `apiKey` values for custom providers: same exposure as `auth.json`.
- **Sessions:** one JSONL file per session under `~/.pi/agent/sessions/` (or `sessionDir` / `PI_CODING_AGENT_SESSION_DIR`). The security page warns they "can contain prompts, tool arguments, command output, file contents, and credentials exposed during the conversation". No encryption is described.
- **Trust decisions:** `~/.pi/agent/trust.json`.
- **Egress of stored data:** `/share` uploads a session as a private (unlisted) GitHub gist. Provider-side retention and encryption are each provider's; see that provider's skill.
- pi itself runs no service that stores your data; there is no vendor at-rest statement to cite.

## Transport encryption

- pi is a Node.js CLI: every provider, OAuth and extension HTTPS call uses Node's TLS. Official Node.js builds v22.20+ bundle OpenSSL 3.5.2 and v24.9 bundles 3.5.3; distro builds linked to a system OpenSSL use that library instead.
- `HTTP_PROXY`/`HTTPS_PROXY` route outbound requests; the providers and security pages describe no TLS, CA or mTLS settings of pi's own. Use Node's standard mechanisms (e.g. `NODE_EXTRA_CA_CERTS`) behind inspecting proxies.
- `baseUrl` in `models.json` can point at `http://` local servers (Ollama, LM Studio, vLLM): unencrypted unless you terminate TLS.
- RPC mode (`--mode rpc`) and JSON mode use stdin/stdout: no network crypto.

## Post-quantum status

- pi has no PQC setting. On Node.js official builds v22.20+/v24.9+ the bundled OpenSSL 3.5 offers hybrid `X25519MLKEM768` by default; whether each provider endpoint accepts it is provider-specific and mostly unverified (see `inference-providers`).
- Extensions that set `ecdhCurve` or a custom agent can drop the hybrid group.

## Actions

1. Keep `auth.json`, `models.json` and `sessions/` on an encrypted volume with user-only permissions; prefer `!command` key resolution over stored keys.
2. Exclude `~/.pi/agent` from unencrypted backups and from container images; scope keys put in the `pi-agent-home` volume.
3. Revoke credentials at the provider after `/logout`; review `/share` usage as data egress.
4. Run pi on Node.js v22.20+ or v24.9+ official builds (check `node -p process.versions.openssl` >= 3.5); never hard-code `ecdhCurve` in extensions.
5. Put TLS in front of any remote `http://` `baseUrl`.

## Verification gaps

- `auth.json` file mode and encryption; telemetry contents (`PI_TELEMETRY`); gist retention: not stated as of 2026-12-05.

## Sources

- https://docs.pi.dev/latest/providers (fetched 2026-12-05)
- https://docs.pi.dev/latest/security (fetched 2026-12-05; redirected from pi.dev/docs/latest/security)
- https://pi.dev/ (fetched 2026-12-05; maker Earendil Inc., repo github.com/earendil-works/pi)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)

# Cloudflare CLI Encryption and Post-Quantum Status

> Baseline from Cloudflare documentation and the `cf` source repository read 2026-12-24, plus `cf` 1.4.0. Documentation baseline, not a runtime audit: verify against the installed `cf --version` and `node --version`.

## Storage encryption

- `cf` stores OAuth credentials, preferences and telemetry state in its configuration directory (on Linux `~/.config/cloudflare`, on macOS `~/Library/Preferences/cloudflare`).
- **OAuth credentials:** encrypted with a key held in the OS keychain when a working keychain is available. `cf auth login` tests the keychain by writing, reading and deleting a random key before it turns this on.
- **Insecure fallback:** without a usable keychain, common on headless Linux and in containers, credentials go into a **plaintext file**, with a warning shown once. Later logins try the keychain again.
- `--use-keyring` and `--no-use-keyring` save a preference for every profile. `CLOUDFLARE_AUTH_USE_KEYRING=true` requires the keychain with no fallback; `false` forces plaintext. Turning the keychain off with `--no-use-keyring` also deletes the saved encrypted credentials, so every profile has to sign in again.
- **API tokens** in `CLOUDFLARE_API_TOKEN` are not stored by `cf`. A token in a `.env` file is plaintext on disk.
- `.dev.vars` and `.env` files used by `cf dev` hold local Worker secrets in plaintext.
- `--local` data lives in `.cloudflare/state/v3` beside the config. The pages read do not describe encryption for it.

## Transport encryption

- API calls go to `https://api.cloudflare.com/client/v4`. TLS comes from the Node.js runtime.
- `CLOUDFLARE_API_BASE_URL` changes the endpoint, and requests to it carry your credentials. Set it only to an endpoint you control or trust.
- `CLOUDFLARE_API_HEADERS` adds headers to every API request. Do not leave it set globally.
- `DEBUG` with `WRANGLER_LOG_SANITIZE=false` writes request and response bodies to the log. Never use that pair in CI.
- `cf tunnels quick-start` publishes a local port on a public `trycloudflare.com` address. Treat it as exposure to the internet, and use `--allowed-mail` to require sign-in.

## Post-quantum status

- Server side: Cloudflare lists its API and dashboard among the endpoints that support hybrid `X25519MLKEM768` over TLS 1.3.
- Client side: Cloudflare's support table lists it as default in Node.js 22.20.0+ and 24.5.0+, through bundled OpenSSL 3.5.
- `cf` 1.4.0 accepts Node.js 22.19.0, so a supported install can still be classical only.
- Signatures: certificates on this path are classical. Cloudflare targets 2027 for full post-quantum coverage.
- For the hop from Cloudflare to your origin, `cf ssl auto-origin-tls-kex` turns automatic key-exchange selection on or off. Requiring post-quantum hybrid is a separate setting, under `cf zones origin-tls-compliance-modes`. Requiring it causes error 525 on TLS 1.3 origins that support only classical groups.

## Actions

1. Run `cf` on Node.js 22.20.0+ or 24.5.0+ everywhere, including CI images.
2. Set `CLOUDFLARE_AUTH_USE_KEYRING=true` on workstations, so that login fails instead of writing plaintext.
3. On servers and in CI, use short-lived, narrowly scoped `CLOUDFLARE_API_TOKEN` values from a secret store. Do not run `cf auth login` there.
4. Keep tokens out of project `.env` files, and confirm `.gitignore` covers `.env*` and `.dev.vars*`.
5. Pass secrets on stdin, not as arguments.

## Verification gaps

- The cipher used for the encrypted credential file is not stated in the pages read.
- File permissions of the plaintext fallback are not stated.
- No Cloudflare page states which key exchange `cf` itself negotiates. The conclusion above combines the Node.js entry and the API entry in Cloudflare's tables [UNVERIFIED by packet capture].

## Sources

- https://github.com/cloudflare/cf/blob/main/packages/cli/README.md (read 2026-12-24)
- https://github.com/cloudflare/cf/blob/main/docs/architecture.md (read 2026-12-24)
- https://github.com/cloudflare/cf/blob/main/packages/cli/CHANGELOG.md (read 2026-12-24)
- https://developers.cloudflare.com/cf/environment-variables/ (read 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (read 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/ (read 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-support/ (read 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/ (read 2026-12-24)

Fetched: 2026-12-24

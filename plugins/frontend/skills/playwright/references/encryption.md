# Playwright Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/auth.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/ci-intro.md , https://raw.githubusercontent.com/microsoft/playwright-mcp/main/README.md

The docs read describe no encryption for anything Playwright writes, and no key management. Treat every file below as plaintext.

| File | Contains |
|---|---|
| `storageState` JSON, `codegen --save-storage` output | Session cookies, localStorage, optionally IndexedDB |
| Persistent profiles (MCP default, CLI `--persistent`) | All logged-in state, until deleted |
| Traces, HTML and blob reports, console logs | Possibly credentials, tokens and source code |
| HAR files | Headers, cookies, response bodies |
| MCP `--secrets` file | Secrets in dotenv form |

Protection is yours to add: disk encryption, an encrypted artifact store, or encrypting files before upload, which the CI docs suggest.

## Transport encryption
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api/params.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/browsers.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/docker.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md , https://raw.githubusercontent.com/microsoft/playwright-mcp/main/README.md

| Channel | Protection |
|---|---|
| Page traffic | TLS by the browser engine |
| API requests, browser downloads | TLS by the Node.js driver |
| `run-server` / `launchServer` | Documented endpoints are `ws://` (plaintext), with no authentication; no TLS option found |
| MCP HTTP transport | Documented as `http://localhost`; no TLS option in the options table |

- `ignoreHTTPSErrors` defaults to `false`. Keep it off outside throwaway environments.
- For a private CA during install, set `NODE_EXTRA_CA_CERTS`.
- Mutual TLS, with key material kept out of the repository:

```ts
use: {
  clientCertificates: [{
    origin: 'https://staging.example.com',
    certPath: process.env.CLIENT_CERT_PATH,
    keyPath: process.env.CLIENT_KEY_PATH,
    passphrase: process.env.CLIENT_KEY_PASSPHRASE,
  }],
},
```

- `response.securityDetails()` returns TLS details; API responses have it since 1.61.

## Post-quantum status
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/docker.md

- None of the Playwright, CLI or MCP pages read mention post-quantum cryptography, ML-KEM or Kyber (text search, 2026-12-24).
- Because TLS comes from the browser build and the driver's Node.js, any hybrid key exchange would come from them. This is an inference, not a vendor statement [UNVERIFIED].
- Results from the bundled browsers may not match branded Chrome, Edge or Firefox, which are separate builds.

## Actions

1. Git-ignore `playwright/.auth`, profiles and report folders, and delete saved logins when the job ends.
2. Upload traces and reports only to a trusted store with short retention, or encrypt them first.
3. Bind `run-server` and MCP HTTP to loopback. For remote use, put an authenticating TLS proxy or tunnel in front.
4. Keep `ignoreHTTPSErrors` off; trust the test CA instead.
5. Load client certificates and passphrases from the CI secret store.
6. Test PQ key exchange on the target's TLS endpoint with a tool that reports the negotiated group.

## Verification gaps

- Whether `run-server` or MCP HTTP can serve TLS directly: not stated in the docs read as of 2026-12-24.
- Whether `securityDetails()` exposes the key-exchange group: not stated in the corpus.
- TLS versions and groups offered by each bundled browser and by the bundled Node.js: not stated.

## Sources

- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/auth.md (fetched 2026-12-24)
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/ci-intro.md (fetched 2026-12-24)
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api/params.md (fetched 2026-12-24)
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/browsers.md (fetched 2026-12-24)
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/docker.md (fetched 2026-12-24)
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md (fetched 2026-12-24)
- https://raw.githubusercontent.com/microsoft/playwright-mcp/main/README.md (fetched 2026-12-24)

Fetched: 2026-12-24

# Cursor Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (plus Cursor pages this skill fetched 2026-08-05). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Vendor-side at-rest algorithm: not stated.** cursor.com/security lists a "Data Encryption and CMEK" document but gives no cipher or key hierarchy on the page itself.
- **CMEK: Enterprise only, set up through "contact our team"**, not self-service (same for data residency and enforced Privacy Mode). Where the KEK lives (which KMS) is not stated on the pages read.
- **Codebase index:** embeddings are built without storing raw source. Filenames are obfuscated, code chunks and file paths are encrypted before transmission, and decryption happens client-side at retrieval. Whether Privacy Mode changes indexing is not stated.
- **Prompts and code at model providers:** Privacy Mode (any plan, admin-enforceable on teams) means "we will not train on your data". Most models then run under Cursor's Zero Data Retention agreements with providers. **Exception: Claude Fable models (5, 5.1, 5.2) require retention** (Anthropic stores inputs/outputs for harm-prevention review) and needs explicit admin approval.
- **Personal-account bypass:** enforce Privacy Mode together with the MDM "Allowed Team IDs" policy, or users can sign into a personal account on a corporate device.
- **Local secrets:** `.cursor/mcp.json` supports `${env:NAME}` interpolation; never put literal tokens in committed config. How the desktop app stores its own session/API keys on disk is not stated.
- **Cloud agents:** secrets live in the dashboard Secrets tab (standard or environment-scoped), not in the repo. Prefer `CURSOR_AWS_ASSUME_IAM_ROLE_ARN` role assumption over long-lived AWS keys. Encryption of those secrets at rest is not stated.

## Transport encryption

- The app calls Cursor backend domains for API, update and marketplace traffic; behind a corporate proxy, allowlist those domains (cursor.com/security). TLS versions and minimums are not stated on the pages read.
- Client TLS is decided by the editor runtime (VS Code-based desktop app: Chromium network stack and Node.js). Which version and default groups ship is not documented [UNVERIFIED].
- MCP: each URL (`http`/SSE) server is its own TLS endpoint chosen by you; stdio servers use no network transport. OAuth for remote servers redirects through a cursor.com callback.
- Cloud agents run on Cursor-managed VMs; TLS termination for them is not documented [UNVERIFIED].

## Post-quantum status

- No Cursor statement on PQC as of 2026-12-05 (cursor.com/security has none).
- Hybrid `X25519MLKEM768` on the editor leg depends on the embedded Chromium/Node TLS stack and on Cursor's backend termination, neither documented. A TLS-inspecting proxy re-terminates the connection and decides PQ on each leg.

## Actions

1. Enforce Privacy Mode team-wide and deploy the "Allowed Team IDs" MDM policy.
2. Block or approve Claude Fable models deliberately: it is the documented retention exception.
3. Enterprise customers with key-custody requirements: request CMEK through Cursor and record which KMS holds the key.
4. Keep MCP and cloud-agent credentials in env interpolation or the Secrets tab; prefer IAM role assumption.
5. Test PQ per endpoint with `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+), including through your proxy.

## Verification gaps

- At-rest cipher, CMEK key location/KMS, and TLS versions are not stated on cursor.com/security or the trust portal metadata read 2026-12-05.
- On 2026-12-05, `cursor.com/docs/enterprise/*` pages (privacy-and-data-governance, network-configuration) returned a 302 to a non-Cursor host; they were not followed or cited. Statements above from those pages date from the 2026-08-05 fetch in `enterprise-and-privacy.md`.

## Sources

- https://cursor.com/security (fetched 2026-12-05)
- https://trust.cursor.com/faq (fetched 2026-12-05; metadata only, confirms Cursor-operated trust portal)
- https://cursor.com/docs/enterprise/privacy-and-data-governance.md (fetched 2026-08-05 via `enterprise-and-privacy.md`; redirected off-domain on 2026-12-05)
- https://cursor.com/privacy (fetched 2026-08-05 via `enterprise-and-privacy.md`)
- Codebase indexing and MCP interpolation statements: see `rules-and-context.md` and `mcp-config.md` sources.

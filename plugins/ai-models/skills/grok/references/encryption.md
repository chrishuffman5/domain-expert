# xAI Grok Encryption and Post-Quantum Status

> Baseline from xAI documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the endpoint and contract in use. On 2026-12-05 `docs.x.ai` pages 302-redirect to `docs.grok.com`; that host's ownership was not confirmed, so it was not followed or cited.

## Storage encryption

- xAI security page: customer archive data stored in S3 is encrypted at rest with SSE-S3 (Amazon S3 managed keys).
- Logs: security logs (application, tooling, access) kept 180 days; data access logs 365 days.
- API prompt/response retention period, zero-data-retention option and customer-managed keys (BYOK): not stated on the page read [UNVERIFIED]. The enterprise terms and Data Protection Addendum may cover them (not fetched).

## Transport encryption

- The web app and enterprise API are "configured to use the TLS encryption protocol"; versions, ciphers and groups are not named.
- xAI documents mTLS authentication and regional endpoints for the API (pages located via search, not fetched).
- Client TLS comes from the SDK runtime: Python's linked OpenSSL, Node's bundled OpenSSL, Go's crypto/tls.
- TLS-inspecting egress proxies re-terminate the session and decide the key exchange themselves.

## Post-quantum status

- No xAI statement on hybrid ML-KEM for the API [UNVERIFIED]; test the host from the SDK base URL.
- The client must also offer the group: Python linked to OpenSSL 3.5+, Node 22.20+/24.9+, Go 1.24+ with go.mod `go 1.24`+.
- Windows/.NET clients use SChannel, whose ML-KEM groups are off by default; see the os `windows-server` and `windows-client` skills.

## Actions

1. Test the endpoint: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
2. Get retention, ZDR and key-management terms in the enterprise agreement/DPA before sending regulated data.
3. Use mTLS and a regional endpoint where your contract offers them.
4. Run SDKs on runtimes that offer the hybrid group; check any egress proxy's groups too.

## Verification gaps

- API data retention, ZDR, BYOK, TLS versions and PQ roadmap not stated on x.ai/security as of 2026-12-05.
- docs.x.ai content (mTLS, regions, API security FAQ) unreadable this round because of the docs.grok.com redirect.

## Sources

- https://x.ai/security (fetched 2026-12-05)
- https://x.ai/legal/terms-of-service-enterprise (located via search 2026-12-05, not fetched)
- https://docs.x.ai/developers/advanced-api-usage/mtls (302 to docs.grok.com on 2026-12-05, not followed)
- https://docs.x.ai/developers/advanced-api-usage/regions (located via search 2026-12-05, not fetched)

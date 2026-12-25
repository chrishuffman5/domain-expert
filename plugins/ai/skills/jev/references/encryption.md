# Jev (System One API) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version and with the Trust Center.

## Storage encryption

- **TypeSafe side:** no fetched TypeSafe page states an at-rest algorithm, key hierarchy or customer-managed key (BYOK/HYOK) option. The privacy policy promises only "reasonable efforts to protect your data" and "no guarantees"; the DPA (Schedule I) defers technical measures to the Trust Center (`trust.typesafe.ai`, JavaScript-rendered, unfetchable). Encryption at rest is [UNVERIFIED].
- **Location:** "The Services are hosted in the United States"; EEA/UK users transfer data to the US (privacy policy). TypeSafe's Jev 1.16 post (https://typesafe.ai/blog/jev-1-16, read 2026-12-25) adds that `api.us.typesafe.ai` guarantees US processing and that `api.typesafe.ai` also processes in the EU and APAC from mid-January 2027, not before 2027-01-16.
- **Retention:** personal data kept "as long as reasonably necessary"; DPA Schedule I says "as long as necessary", with no deletion/return obligation at termination stated. MCA telemetry (logs, hashes, statistics) is kept perpetually (see `limitations-and-security.md`).
- **Zero data retention:** enterprise-only, requested via `https://support.typesafe.ai/forms/support-request`. No training on input.
- **Client side:** `TYPESAFE_API_KEY` is a bearer secret in your environment; the SDKs do not encrypt it. Gated tool-call arguments and `state` are sent to TypeSafe (or the route's provider) whatever the verdict, so keep secrets out of them.
- **Purchase routes:** Cloudflare, Vercel AI Gateway, OpenRouter and others store and log under their own terms; each route is a separate data processor. Their at-rest statements are not covered here.

## Transport encryption

- Direct API: `https://api.typesafe.ai/v1/systemone`. No fetched TypeSafe page states a minimum TLS version or cipher policy [UNVERIFIED].
- The SDK runtime decides the client TLS stack: Python `ssl` (system or bundled OpenSSL), Node.js bundled OpenSSL (official builds of v22.20+ bundle OpenSSL 3.5.2; v24.9 bundles 3.5.3).
- Routed requests have two TLS legs: client to the route (Cloudflare, Vercel, OpenRouter, ...) and route to TypeSafe. The second leg is outside your control and undocumented.

## Post-quantum status

- No PQC statement for `api.typesafe.ai` or any purchase route in a source fetched here [UNVERIFIED].
- Client side: OpenSSL 3.5's default group list includes hybrid `X25519MLKEM768`, so Node.js v22.20+/v24.9+ official builds and Python linked to OpenSSL 3.5+ offer it unless a custom client pins classical curves.
- Whether the server or route accepts the hybrid group is only knowable by testing the exact host.

## Actions

1. Keep `TYPESAFE_API_KEY` (and route keys) in a secret manager; never ship them to browsers.
2. Strip secrets, credentials and personal data from `state` and gated tool arguments before calling jev.
3. If retention matters, request ZDR (enterprise) and get the Trust Center's encryption and subprocessor statements in writing; do not assume a route's ZDR flag applies to TypeSafe's terms.
4. Keep client runtimes on OpenSSL 3.5+ and never pin classical curve lists.
5. Test each endpoint you use: `openssl s_client -connect api.typesafe.ai:443 -tls1_3 -groups X25519MLKEM768`; record the result as an observation, not a vendor guarantee.

## Verification gaps

- At-rest algorithm, key management, minimum TLS version, certifications: not stated on the privacy policy, DPA or legal hub as of 2026-12-05; the Trust Center could not be read.

## Sources

- https://typesafe.ai/legal/privacy-policy (fetched 2026-12-05)
- https://typesafe.ai/legal/data-processing (fetched 2026-12-05)
- https://docs.typesafe.ai/legal (fetched 2026-12-05)
- https://trust.typesafe.ai/ (unfetchable; check directly)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)

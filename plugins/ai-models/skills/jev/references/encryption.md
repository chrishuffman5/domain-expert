# Jev Encryption and Post-Quantum Status

> Baseline from TypeSafe AI documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the organization settings and contract in use.

## Storage encryption

- Jev is not trained on customer inputs or outputs; customers own inputs and outputs (Master Customer Agreement §4.1-4.2).
- No fixed retention period is published for standard usage: data is kept as long as reasonably needed to provide the service; deletion is available on request.
- Telemetry excludes input and output content.
- Zero data retention (ZDR): free for every organization, by request. Open a support request in the "Privacy & data (ZDR, data deletion)" category with your organization ID; confirm it in the console under Settings, Organization. Under ZDR, request content is deleted once the response is returned.
- Processing currently happens in the United States (subprocessor list linked from the help article).
- At-rest algorithm, key hierarchy and customer-managed keys: not stated on the pages read [UNVERIFIED].

## Transport encryption

- Jev is a hosted HTTPS API; TLS versions, ciphers and groups are not stated on the pages read.
- Client TLS comes from the SDK runtime: Python's linked OpenSSL, Node's bundled OpenSSL, Go's crypto/tls.

## Post-quantum status

- No TypeSafe statement on hybrid ML-KEM for the Jev endpoint [UNVERIFIED]; test it.
- The client must offer `X25519MLKEM768`: Python with OpenSSL 3.5+, Node 22.20+/24.9+, Go 1.24+ with go.mod `go 1.24`+.
- Minimize or tokenize application state whose confidentiality must outlast 2030.

## Actions

1. Enable ZDR for every production organization and confirm it in Settings, Organization.
2. Test the endpoint: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
3. Send the minimum state each decision needs; tokenize identifiers.
4. Request encryption, key-management and TLS details from the Trust Center or DPA before regulated use.

## Verification gaps

- trust.typesafe.ai rendered no content to a fetch on 2026-12-05 (client-side app); encryption, TLS and certifications unconfirmed.
- DPA and Master Customer Agreement not fetched.

## Sources

- https://help.typesafe.ai/articles/5974925716-how-is-submitted-data-used-or-retained (fetched 2026-12-05)
- https://help.typesafe.ai/articles/9520184411-do-you-offer-zdr (fetched 2026-12-05)
- https://trust.typesafe.ai (fetched 2026-12-05; no readable content)
- https://typesafe.ai/enterprise (located via search 2026-12-05, not fetched)
- https://docs.typesafe.ai/legal (located via search 2026-12-05, not fetched)

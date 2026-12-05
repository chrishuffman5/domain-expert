# HAProxy Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: where HAProxy keeps keys, TLS on the client and backend legs, which TLS library decides PQ support, hybrid ML-KEM settings.

## Storage encryption

- HAProxy stores no application data at rest. It reads certificates and private keys (`crt`, `crt-list`, PEM bundles), CA files, TLS session ticket keys (`tls-ticket-keys`) and its configuration from disk; stick tables and caches live in memory.
- HAProxy docs read here do not describe encrypting keys or configuration at rest. Protect PEM files with file permissions (readable by the HAProxy user only) and inject secrets from a secrets manager; certificates can be swapped at runtime (`set ssl cert` over the Runtime API) so keys never need to sit in config repositories.
- The Runtime API socket (`stats socket ... level admin`) can change certificates: restrict its file mode and never expose it over TCP without TLS.

## Transport encryption

- TLS comes from the library HAProxy is built with: AWS-LC in HAProxy Enterprise and the HAProxy Community performance packages, otherwise usually the distribution's OpenSSL. Check with `haproxy -vv`.
- Client leg: `bind ... ssl crt ...` with `ssl-default-bind-options ssl-min-ver TLSv1.2` (TLSv1.3 where clients allow), `ssl-default-bind-ciphersuites`, `alpn h2,http/1.1`. mTLS: `verify required ca-file ...` on the `bind` line.
- Backend leg: a separate handshake configured on `server ... ssl`. Always add `verify required ca-file ...` (with SNI/`verifyhost`) so the backend certificate is checked; plain `ssl` without verification is the classic insecure setup. [UNVERIFIED: per-version default for `ssl-server-verify` not re-read 2026-12-05]
- Peers (stick-table sync) and Data Plane API traffic need their own TLS (`peers` with `ssl`) when they cross untrusted links.
- Session tickets: disable (`no-tls-tickets`) or rotate `tls-ticket-keys` often; long-lived ticket keys weaken forward secrecy.

## Post-quantum status

- HAProxy Enterprise 3.2+ and Community 3.3+ (HAProxy Technologies builds with AWS-LC) negotiate `X25519MLKEM768` and `SecP256r1MLKEM768`; `SecP384r1MLKEM1024` (CNSA 2.0) needs Enterprise 3.4r1+ or AWS-LC 4.0+ packages.
- Distribution builds on OpenSSL 3.5+ (whose default groups include `X25519MLKEM768`) should expose the same groups through `curves`; HAProxy's guide does not cover them. [UNVERIFIED]
- Set both `ssl-default-bind-curves` and `ssl-default-server-curves`; no ML-DSA certificates yet. Details: `references/pqc-security.md`.

## Actions

1. Run `haproxy -vv`; move to an AWS-LC build or OpenSSL 3.5+ if the library has no ML-KEM.
2. Put `X25519MLKEM768` first in both bind and server curve lists, classical groups after.
3. Turn on backend certificate verification (`verify required ca-file`) on every `server ... ssl` line.
4. Lock down PEM files and the admin Runtime API socket; rotate or disable session tickets.
5. Set `ssl-min-ver TLSv1.2` (TLSv1.3 where possible) globally.

## Verification gaps

- At-rest protection of keys is not addressed in HAProxy docs read; the configuration manual (docs.haproxy.org) could not be downloaded on 2026-12-05 (proxy refused), so per-bind `curves` and `ssl_fc_curve` remain [UNVERIFIED] in `pqc-security.md`.
- FIPS status of HAProxy Enterprise builds vs AWS-LC-FIPS 3.0 is not stated by HAProxy.

## Sources

- https://cdn.haproxy.com/blog/how-to-enable-post-quantum-cryptography-and-tls-termination-with-haproxy (PQC groups, versions; fetched 2026-12-04, vendor update 2026-12-03)
- https://docs.haproxy.org/3.2/configuration.html (configuration manual; located via search 2026-12-05, not fetched)
- https://www.haproxy.com/documentation/haproxy-configuration-manual/latest/ (Enterprise 3.4r1 manual; located via search 2026-12-05, not fetched)
- https://aws.amazon.com/blogs/security/aws-lc-fips-3-0-first-cryptographic-library-to-include-ml-kem-in-fips-140-3-validation (AWS-LC FIPS ML-KEM; located via search 2026-12-04)

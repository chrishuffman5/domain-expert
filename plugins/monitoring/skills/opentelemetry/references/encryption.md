# OpenTelemetry Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running Collector build and SDK runtimes.

## Storage encryption

- The Collector is a pipeline, not a store. Data rests only in optional persistent queues (`file_storage` extension) and in `file`/`debug` exporter output. Encryption of those paths is not stated in the pages read: use volume encryption on Collector hosts and nodes.
- Secrets (exporter API keys, bearer tokens) live in Collector config. Reference them through environment variables or a secret store, never inline in a ConfigMap.
- Telemetry attributes often carry PII and secrets. Redact in the Collector (`attributes`/`transform` processors) before export; the backend's at-rest encryption is the backend vendor's statement, not OpenTelemetry's.

## Transport encryption

- Library: Go `crypto/tls` (Collector); SDKs use their language runtime TLS stack (JDK, Node/OpenSSL, Python/OpenSSL, .NET/SChannel, Go).
- `configtls` defaults: `min_version` 1.2; `max_version` unset (currently TLS 1.3 via `crypto/tls`). Client side: "By default, TLS is enabled with server certificate verification using the system root CAs." `insecure: true` turns TLS off entirely; `insecure_skip_verify: true` keeps TLS but skips chain verification. Never set either on an export leg.
- Receivers serve TLS only when `cert_file`/`key_file` are configured; a receiver with no `tls` block (the documented `otlp/notls` example) listens in plaintext. Always configure TLS on any OTLP receiver reachable off-host.
- mTLS: `client_ca_file` on a receiver enables `RequireAndVerifyClientCert` (`client_ca_file_reload` optional). Exporters present `cert_file`/`key_file`. `reload_interval` rotates certificates; `tpm.enabled` loads the key from a TPM (TSS2 only).
- `curve_preferences`: the configtls README lists `X25519`, `P521`, `P256`, `P384`, but the code also accepts `X25519MLKEM768` in non-FIPS builds (`curves_nofips.go`, checked 2026-12-24). Setting it without `X25519MLKEM768` removes the hybrid default. FIPS builds allow only the P-curves, so they stay classical.

## Post-quantum status

- No OpenTelemetry PQC statement. Collector core `go.mod` declares `go 1.26.0` (main, 2026-12-05), so official non-FIPS builds offer hybrid `X25519MLKEM768` when `curve_preferences` is unset. Custom/vendor distributions must be checked with `go version -m`.
- SDK legs follow their runtime: Java on JDK 27+ or 25.0.5+ (JEP 527); Node 22.20+/24.9+; Python with OpenSSL 3.5+; .NET via SChannel (ML-KEM groups off by default; see the `os` plugin's Windows skills); Go 1.24+.

## Actions

1. Enable TLS (and mTLS for agent-to-gateway) on every OTLP receiver that is not loopback-only.
2. Never set `insecure`, `insecure_skip_verify` or `curve_preferences` on exporters to backends.
3. Check custom Collector builds: `go version -m otelcol-contrib | grep -E 'go1|tlsmlkem'`.
4. Redact PII/secrets in the Collector before the export leg; encrypt persistent-queue volumes.
5. Test the backend: `openssl s_client -connect <endpoint>:443 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- Persistent queue (`file_storage`) encryption not stated on the pages read (2026-12-05).
- Whether newer configtls releases accept ML-KEM curve IDs (a Collector PR to "support all the TLS curves that the stdlib does" exists, located via search, not fetched).
- contrib distribution `go.mod` not checked.

## Sources

- https://github.com/open-telemetry/opentelemetry-collector/blob/main/config/configtls/README.md (fetched 2026-12-05)
- https://raw.githubusercontent.com/open-telemetry/opentelemetry-collector/main/go.mod (fetched 2026-12-05)
- https://github.com/open-telemetry/opentelemetry-collector/pull/16148 (located via search 2026-12-05, not fetched)
- https://opentelemetry.io/docs/collector/configuration/ (located via search 2026-12-05, not fetched)

# Prometheus Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- None built in. TSDB blocks and WAL are plaintext on disk; the security model states protecting files on disk from unwanted reads and writes is the user's responsibility. Use volume/disk encryption; remote-storage backends (Thanos, Mimir, cloud) have their own at-rest statements.
- Secrets: config fields marked secret "will not be exposed in logs or via the HTTP API"; other fields are not protected, and components often expose configuration over HTTP. Never put secrets in non-secret fields; prefer `*_file` references.

## Transport encryption

- Library: Go `crypto/tls` for the web server (`--web.config.file`), scrape, remote write/read and Alertmanager clients. Exporters, Alertmanager and Pushgateway are separate Go binaries with the same web config format.
- Web server: plaintext HTTP unless a web config with `tls_server_config` is supplied. The HTTPS/auth config is marked **experimental**.
- Defaults: `min_version` `TLS12`, `max_version` `TLS13`, `client_auth_type` `NoClientCert` (use `RequireAndVerifyClientCert` for mTLS; other values are called insecure), `cipher_suites` empty = Go defaults (TLS 1.2 and below only), `curve_preferences` takes Go `CurveID` names. HTTP/2 on by default and TLS-only.
- Basic auth without TLS exposes credentials in cleartext. Alertmanager `/api/v2` without auth is served with `Access-Control-Allow-Origin: *`. Admin and lifecycle APIs are off by default.
- SNMP and Blackbox exporters take targets from URL parameters and can be used to leak client-side secrets; restrict access to them.

## Post-quantum status

- No Prometheus PQC statement. `prometheus/prometheus` main `go.mod` declares `go 1.26.10` (2026-12-05), so release builds get Go's default hybrid `X25519MLKEM768` unless `curve_preferences` is set or `GODEBUG=tlsmlkem=0`.
- Each exporter is built separately: check every binary. Remote write is the main harvest-now-decrypt-later leg.

## Actions

1. Serve every Prometheus, Alertmanager, Pushgateway and exporter endpoint with `tls_server_config` plus auth; use mTLS for scrape where possible.
2. Leave `curve_preferences` unset and never set `GODEBUG=tlsmlkem=0`.
3. Check builds: `go version -m $(command -v prometheus) | grep -E 'go1|tlsmlkem'`.
4. Encrypt TSDB volumes; keep credentials in secret fields or `*_file` references.
5. Test remote-write receivers: `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- Alertmanager cluster gossip encryption and remote-write TLS defaults not covered on the pages read (2026-12-05).
- Exporter `go.mod` versions not checked.

## Sources

- https://prometheus.io/docs/prometheus/latest/configuration/https/ (fetched 2026-12-05)
- https://prometheus.io/docs/operating/security/ (fetched 2026-12-05)
- https://raw.githubusercontent.com/prometheus/prometheus/main/go.mod (fetched 2026-12-05)
- https://prometheus.io/docs/guides/tls-encryption/ (located via search 2026-12-05, not fetched)

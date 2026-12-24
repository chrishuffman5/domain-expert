# InfluxDB Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- OSS v2 and InfluxDB 3 (Core/Enterprise): no storage encryption option found. Use volume encryption, and object-store encryption (S3 SSE etc.) for InfluxDB 3 Parquet files.
- Cloud Dedicated: AES-256, cloud-provider managed. Customer-managed keys not supported.

## Transport encryption

- **InfluxDB 3: native TLS** via `--tls-cert` / `--tls-key` (`INFLUXDB3_TLS_CERT`, `INFLUXDB3_TLS_KEY`), and `--tls-minimum-version` `tls-1.2` (default) or `tls-1.3`. A reverse proxy is no longer required.
- OSS v2: `--tls-cert` / `--tls-key`, plus `tls-min-version` and `tls-strict-ciphers`.
- TLS must be enabled on OSS; it is off unless configured. Cloud Dedicated: minimum TLS 1.2.

```bash
influxdb3 serve --tls-cert /etc/influxdb3/cert.pem --tls-key /etc/influxdb3/key.pem \
  --tls-minimum-version tls-1.3 ...
```

## Post-quantum status

- No vendor statement found.

## Actions

1. Enable native TLS with `tls-1.3` minimum on InfluxDB 3.
2. Encrypt the object store and local volumes.

## Verification gaps

- TLS library not confirmed. OSS v2 `tls-min-version` / `tls-strict-ciphers` defaults not retrieved.

## Sources

- https://docs.influxdata.com/influxdb3/enterprise/reference/config-options/
- https://docs.influxdata.com/influxdb/v2/admin/security/enable-tls/
- https://docs.influxdata.com/influxdb3/cloud-dedicated/reference/internals/security/

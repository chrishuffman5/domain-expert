# Zeek Encryption and Post-Quantum Status

> Baseline from vendor documentation 2026-12-05 (Zeek docs located via search; budget did not allow fetching every page). Documentation baseline, not a runtime audit: verify against the running Zeek version (LTS is 9.0.x).

## Storage encryption

- Zeek writes logs (ASCII TSV or JSON) and extracted files to local disk; no built-in log or extracted-file encryption is documented on the pages located. [UNVERIFIED] Use volume encryption on sensors and loggers, and encrypt archives (AES-256).
- Logs are sensitive: ssl.log/x509.log hold server names and certificates; http.log, dns.log, files.log and extracted files can hold credentials and PII.
- PCAP retained alongside Zeek is plaintext traffic; treat it as the most sensitive store.

## Transport encryption

- **Cluster:** ZeroMQ is the zeekctl default since 8.1. It is cleartext in 8.1; 8.2 added CURVE encryption (`cluster_backend_zeromq.use_curve_encryption`, default `auto`, which zeekctl enables for multi-node clusters). CURVE is elliptic-curve cryptography, not post-quantum.
- The deprecated Broker backend uses TLS from the OpenSSL Zeek is built against, configured with Broker SSL options.
- **Log shipping:** Kafka, syslog-TLS, Filebeat/Fluent Bit or a SIEM forwarder inherit the shipper's TLS stack; require TLS 1.2+ (prefer 1.3) there.
- Zeek observes traffic passively; it does not decrypt TLS without keys.

## Post-quantum status

- No Zeek documentation of PQC-specific features found. Zeek is a passive crypto-inventory source: ssl.log `curve` shows the selected TLS 1.3 group, and the `ssl_extension_key_share` event exposes offered and selected groups.
- Full detail (codepoints, sizes, inventory script, queries, gaps): `pqc-security.md`.

## Actions

1. Encrypt multi-host cluster traffic (CURVE) and isolate it; tunnel it over a PQ-capable VPN where harvest-now-decrypt-later matters.
2. Encrypt sensor and logger volumes and archive storage; restrict read access to logs and extracted files.
3. Ship logs over TLS 1.3 from a current shipper.
4. Deploy the PQC inventory script from `pqc-security.md` and track classical-only servers as a KPI.

## Verification gaps

- Broker SSL option names and behaviour when no certificates are configured: not confirmed.

## Sources

- https://docs.zeek.org/en/lts/scripts/policy/protocols/ssl/ssl-log-ext.zeek.html (fetched 2026-12-05; navigation only, field list not returned; Zeek 9.0.x LTS)
- https://docs.zeek.org/en/lts/logs/ssl.html (located via search 2026-12-04, not fetched)
- https://docs.zeek.org/en/master/scripts/base/protocols/ssl/main.zeek.html (located via search 2026-12-05, not fetched)
- https://github.com/zeek/zeek/blob/v9.0.2/scripts/policy/protocols/ssl/ssl-log-ext.zeek
- https://github.com/zeek/zeek/blob/master/NEWS

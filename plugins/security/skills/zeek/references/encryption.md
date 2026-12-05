# Zeek Encryption and Post-Quantum Status

> Baseline from vendor documentation 2026-12-05 (Zeek docs located via search; budget did not allow fetching every page). Documentation baseline, not a runtime audit: verify against the running Zeek version (LTS docs are 9.0.x).

## Storage encryption

- Zeek writes logs (ASCII TSV or JSON) and extracted files to local disk; no built-in log or extracted-file encryption is documented on the pages located. [UNVERIFIED] Use volume encryption on sensors and loggers, and encrypt archives (AES-256).
- Logs are sensitive: ssl.log/x509.log hold server names and certificates; http.log, dns.log, files.log and extracted files can hold credentials and PII.
- PCAP retained alongside Zeek is plaintext traffic; treat it as the most sensitive store.

## Transport encryption

- **Cluster (Broker):** manager, logger, proxy and worker nodes communicate over Broker. TLS between nodes is enabled with Broker SSL options (certificate, key, CA file) [UNVERIFIED: confirm option names and the no-certificate default in your version's Broker docs]. Without TLS, isolate cluster traffic on a management VLAN or IPsec.
- Broker's TLS comes from the OpenSSL Zeek is built against.
- **Log shipping:** Kafka, syslog-TLS, Filebeat/Fluent Bit or a SIEM forwarder inherit the shipper's TLS stack; require TLS 1.2+ (prefer 1.3) there.
- Zeek observes traffic passively; it does not decrypt TLS without keys.

## Post-quantum status

- No Zeek documentation of PQC-specific features found. Zeek is a passive crypto-inventory source: ssl.log `curve` shows the selected TLS 1.3 group, and the `ssl_extension_key_share` event exposes offered and selected groups.
- Full detail (codepoints, sizes, inventory script, queries, gaps): `pqc-security.md`.

## Actions

1. Enable Broker TLS or isolate cluster traffic; build Zeek against OpenSSL 3.5+.
2. Encrypt sensor and logger volumes and archive storage; restrict read access to logs and extracted files.
3. Ship logs over TLS 1.3 from a current shipper.
4. Deploy the PQC inventory script from `pqc-security.md` and track classical-only servers as a KPI.

## Verification gaps

- Broker SSL option names and behaviour when no certificates are configured; ssl-log-ext key-share field names (LTS page fetched twice but the field list was not in the returned text): not confirmed as of 2026-12-05.

## Sources

- https://docs.zeek.org/en/lts/scripts/policy/protocols/ssl/ssl-log-ext.zeek.html (fetched 2026-12-05; navigation only, field list not returned; Zeek 9.0.x LTS)
- https://docs.zeek.org/en/lts/logs/ssl.html (located via search 2026-12-04, not fetched)
- https://docs.zeek.org/en/master/scripts/base/protocols/ssl/main.zeek.html (located via search 2026-12-05, not fetched)
- https://github.com/zeek/zeek/blob/master/scripts/policy/protocols/ssl/ssl-log-ext.zeek (located via search 2026-12-05, not fetched)

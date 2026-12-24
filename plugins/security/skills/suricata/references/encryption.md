# Suricata Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (schema read: Suricata 8.0.4).

## Storage encryption

- Suricata writes EVE JSON, fast.log/stats, pcap-log and filestore extractions to local disk in clear. No at-rest encryption option was found in the pages read [UNVERIFIED]; use encrypted volumes and restrictive permissions.
- These outputs contain sensitive payloads: extracted files, HTTP bodies, DNS and TLS metadata (SNI, certificate subjects). Treat pcap and filestore directories as evidence stores.
- `suricata-update` stores rulesets and the ET Pro `secret-code` in its config on the sensor; protect that file.

## Transport encryption

- Suricata does not terminate or negotiate TLS for inspected traffic; it parses handshakes and logs metadata.
- EVE shipping: Suricata writes to files, unix sockets, syslog or Redis; transport encryption of the shipping hop belongs to the shipper (Filebeat, Fluent Bit, Kafka client) or a TLS tunnel. Native TLS for the Redis/syslog outputs was not confirmed [UNVERIFIED].
- `suricata-update` downloads rules over HTTPS using the host's Python/OpenSSL trust store.
- Inline IPS (NFQ/AF_PACKET): no crypto, but it must pass large PQ ClientHellos intact.

## Post-quantum status

- No OISF PQC feature found. Suricata inspects hybrid ML-KEM handshakes passively; detection is via `ja3.string` (contains the groups list) or key_share byte rules.
- The 8.0.4 EVE `tls` schema has no supported-groups or key-share field (`client_handshake` holds `ciphers`, `exts`, `sig_algs`, `version`), so negotiated-group inventory needs rules, Zeek or the server's logs.
- Details, codepoints and inventory rules: `references/pqc-security.md`.

## Actions

1. Encrypt sensor log/pcap/filestore volumes and set retention; restrict read access.
2. Ship EVE over TLS 1.3 from a PQ-capable shipper (OpenSSL 3.5+ or Go 1.24+) to the SIEM.
3. Re-baseline JA3 lists after browser updates; prefer JA4 and app-layer `tls` rules for PQ detection.
4. Check `tcp.reassembly_gap` and inline drops after client PQ rollouts.

## Verification gaps

- Native encryption for Redis/syslog EVE outputs and any at-rest option: not stated in pages read as of 2026-12-05. EVE `quic`/`ssh` key-exchange fields: not read (page truncated).

## Sources

- OISF, Suricata 8.0.4 EVE index: https://docs.suricata.io/en/suricata-8.0.4/_generated/eve-index.html (fetched 2026-12-05)
- OISF, EVE JSON format: https://docs.suricata.io/en/latest/output/eve/eve-json-format.html (located via search 2026-12-05, not fetched)
- OISF, SSL/TLS keywords: https://docs.suricata.io/en/latest/rules/tls-keywords.html (located via search 2026-12-05, not fetched)
- OISF, JA3/JA4 keywords: https://docs.suricata.io/en/latest/rules/ja-keywords.html (located via search 2026-12-05, not fetched)

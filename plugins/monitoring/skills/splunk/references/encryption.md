# Splunk (Monitoring Backend) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify with `splunk btool` against the running version. Full Splunk Enterprise encryption detail lives in the `splunk` skill of the `security` plugin (`references/encryption.md`); this file covers the monitoring angle.

## Storage encryption

- **Splunk Enterprise:** no native index (bucket) encryption is described on the pages read. Use volume encryption on indexers and server-side encryption on SmartStore buckets [UNVERIFIED].
- **Splunk Observability Cloud:** Splunk's Observability Security Addendum states a "minimum ... AES 256-bit encryption" at rest, "encryption key management processes", and encrypted backup media. Customer-managed keys are not mentioned. The addendum does not apply to subscriptions bought through Splunk.com (trials, free licenses).
- **Splunk Cloud Platform:** see the security plugin's splunk skill (EMEK customer keys).
- Your side: HEC tokens and Observability access tokens are credentials; store them in the OTel Collector/forwarder secret store, never in dashboards or repos.

## Transport encryption

- **Enterprise 10.4+:** default `sslVersions` is `tls1.2,tls1.3` (was `tls1.2`); TLS 1.0/1.1 off by default. Bundled OpenSSL. Channels: splunkd 8089, Splunk Web, S2S (`splunktcp-ssl`), HEC 8088, KV Store, cluster replication.
- **Observability Cloud:** "TLS 1.2+" for web sessions by default per the addendum. Ingest from the Splunk Distribution of the OpenTelemetry Collector uses Go `crypto/tls` (see the `opentelemetry` skill).
- Require TLS with your own CA on S2S and HEC; enable certificate verification on forwarders.

## Post-quantum status

- Enterprise 10.4+ offers ML-KEM groups on TLS 1.3 only (hybrid `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`; pure `MLKEM*`) for HEC, S2S, splunkd and Splunk Web; not in FIPS mode, KV Store or CLI. 10.0 to 10.3 are classical.
- Observability Cloud and Splunk Cloud Platform: no PQ statement found.

## Actions

1. Upgrade indexers, then forwarders, to 10.4+; set `[tls1.3] groups` with a hybrid first and keep one classical group during migration.
2. Turn on TLS with your own CA for S2S and HEC; these carry raw events.
3. Encrypt indexer and SmartStore storage; protect `splunk.secret`.
4. Keep OTel Collector exporters to Observability Cloud on default TLS settings (no `curve_preferences`).
5. Decide FIPS vs PQC per environment and record it.

## Verification gaps

- Observability Cloud ingest endpoint TLS 1.3/PQ support and customer-managed keys: not stated (2026-12-05).
- Native Enterprise index encryption: not stated on the 10.4 TLS page.

## Sources

- https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/install-splunk-enterprise-securely/about-tls-encryption-and-cipher-suites (fetched 2026-12-05 by a sibling batch)
- https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/secure-splunk-platform-communications-with-transport-layer-security-certificates/post-quantum-cryptography-support-in-splunk-enterprise-10.4 (fetched 2026-12-04 by a sibling batch)
- https://www.splunk.com/en_us/legal/splunk-observability-security-exhibit.html (fetched 2026-12-05)
- https://help.splunk.com/en/splunk-observability-cloud/get-started/service-description/splunk-observability-cloud-service-description (located via search 2026-12-05, not fetched)

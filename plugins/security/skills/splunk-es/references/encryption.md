# Splunk Enterprise Security Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. ES is an app on the Splunk platform: storage and transport crypto are the platform's (see the `splunk` skill's `references/pqc-security.md`).

## Storage encryption

- ES adds no encryption layer of its own. Notables, risk index, threat-intel collections and asset/identity lookups live in Splunk indexes and the KV store of the search head; their at-rest protection is the platform's [UNVERIFIED: no ES page read states this].
- Self-managed Splunk Enterprise: native at-rest encryption of index buckets is not stated on the pages read; plan volume/disk encryption on indexers and search heads [UNVERIFIED].
- Splunk Cloud Platform (ES Cloud): the Splunk Cloud Security Addendum commits to AES 256-bit at rest "where applicable" (sec. 9.3), encrypted backup media (sec. 14.4) and documented key-management processes (sec. 9.4). Customer-managed keys are not mentioned there.
- Threat-intel and SOAR-pairing credentials are stored through the platform's credential storage, encrypted with the instance's `splunk.secret` [UNVERIFIED].

## Transport encryption

- Splunk Cloud Platform defaults to TLS 1.2+ for web sessions (Security Addendum sec. 9.1); non-web channels are not covered there.
- Self-managed: splunkd management port, S2S forwarding, HEC and Splunk Web use the platform's `[sslConfig]`/`inputs.conf`/`outputs.conf` TLS settings and bundled OpenSSL (see `splunk` skill).
- ES to SOAR pairing uses an authenticated HTTPS connection; the SOAR side's certificate must validate (see `splunk-soar`).
- Threat-intel downloads (TAXII/HTTPS feeds) use the search head's outbound TLS; keep certificate verification on.

## Post-quantum status

- ES has no PQC settings. Splunk Enterprise 10.4 supports hybrid ML-KEM groups on TLS 1.3 and PQC certificates for splunkd channels (Splunk 10.4 PQC page, verified in the `splunk` skill).
- Splunk Cloud Platform: no PQC statement found; the Security Addendum does not mention it.
- ES's PQC role is detection/inventory content (TLS telemetry dashboards); see SKILL.md and `../splunk/references/pqc-security.md`.

## Actions

1. Self-managed: upgrade the ES search head tier and indexers to 10.4+ and enable hybrid groups per the `splunk` skill; require TLS on S2S, HEC and Splunk Web.
2. Encrypt indexer and search-head volumes; protect `splunk.secret` and back it up separately from data.
3. Splunk Cloud: record the AES-256/TLS 1.2+ addendum baseline and request the PQC roadmap from Splunk in writing.
4. Inventory every TI feed and SOAR pairing credential and the TLS endpoint it is used against.

## Verification gaps

- No ES-specific encryption page found; KV store at-rest encryption and BYOK for Splunk Cloud not stated in pages read as of 2026-12-05.

## Sources

- Splunk Cloud Security Addendum: https://www.splunk.com/en_us/legal/splunk-cloud-security-exhibit.html (fetched 2026-12-05)
- Splunk, Post-quantum cryptography support in Splunk Enterprise 10.4: https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/secure-splunk-platform-communications-with-transport-layer-security-certificates/post-quantum-cryptography-support-in-splunk-enterprise-10.4 (fetched 2026-12-04 for the `splunk` skill)
- Splunk, Pair Splunk Enterprise Security with Splunk SOAR (ES 8.7): https://help.splunk.com/en/splunk-enterprise-security-8/administer/8.7/configuration-and-settings/pair-splunk-enterprise-security-with-splunk-soar (located via search 2026-12-05, not fetched)
- Splunk Cloud Platform Service Details: https://help.splunk.com/en/splunk-cloud-platform/get-started/service-terms-and-policies/10.3.2512/information-about-the-service/splunk-cloud-platform-service-details (located via search 2026-12-05, not fetched)

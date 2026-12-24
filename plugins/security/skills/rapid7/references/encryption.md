# Rapid7 InsightVM / Nexpose Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your Security Console version and Insight platform region. Rapid7 publishes little crypto detail; much below is a gap.

## Storage encryption

- **Security Console (on-prem):** stores scan data, asset inventory, reports and scan credential sets locally (embedded PostgreSQL). No built-in at-rest encryption setting or credential-store algorithm was stated in pages read as of 2026-12-05 [UNVERIFIED]. Encrypt the Console and backup volumes at the disk/OS layer.
- **Insight platform (SaaS: InsightVM cloud features, Exposure Command, Insight Agent data):** at-rest algorithm, key ownership and any customer-managed key option were not stated in pages read [UNVERIFIED]. Rapid7 publishes an Insight Cloud Security whitepaper (2020) and an information security whitepaper (located via search, not fetched); request current at-rest statements from Rapid7.
- **Data warehouse export:** InsightVM can export to an external warehouse; encryption there is yours to configure.

## Transport encryption

- **Security Console UI/API (3780/TCP):** TLS 1.2 only since the 13 Nov 2019 weekly update. Older protocols can be re-enabled with `com.rapid7.nexpose.nsc.sslEnabledProtocols` in `CustomEnvironment.properties`; never do so. TLS 1.3 and cipher suites are not stated.
- **Insight cloud endpoints** (including insight.rapid7.com): TLS 1.0/1.1 disabled from Nov-Dec 2019; TLS 1.2 or higher only.
- **Insight Agent:** authenticates to the Insight platform with TLS 1.2 client authentication using a per-organization private key bundled in the installer; log data is encrypted in transit through TLS. Traffic goes direct or through on-network Insight Collectors.
- **Console to Scan Engine:** TLS-encrypted channel (per this skill's architecture reference); protocol version and certificate model not stated in pages read [UNVERIFIED].
- **Scanning itself** uses whatever the target protocol offers (SSH, SMB, WinRM, SNMP); prefer SSH keys and SNMPv3 credentials.
- The Console's TLS stack follows its bundled Java runtime; the agent's stack is not documented.

## Post-quantum status

- No InsightVM/Nexpose check or Exposure Command feature detecting ML-KEM key exchange, and no Rapid7 platform PQC statement, found as of 2026-12-05 [UNVERIFIED: absence only].
- Console TLS follows its bundled JDK: JDK hybrid TLS is on by default in JDK 27+ and 25.0.5+ (JEP 527). Agent and cloud-endpoint PQC are Rapid7's to ship.
- Use InsightVM's classical TLS/SSH/certificate findings as the PQC inventory baseline (see SKILL.md PQC section).

## Actions

1. Leave the Console on TLS 1.2-only; audit `CustomEnvironment.properties` for `sslEnabledProtocols` overrides.
2. Replace the Console's default certificate with one from your PKI and restrict 3780/TCP to admin networks.
3. Encrypt the Console host, its PostgreSQL data and backups at the volume layer; scan credentials live there.
4. Route agents through Insight Collectors on segmented networks and protect the installer's private key like a credential.
5. Request Rapid7's current at-rest and PQC roadmap statement for the Insight platform and record it as vendor-risk evidence.

## Verification gaps

- Insight platform at-rest algorithm, KMS and BYOK options: not stated in pages read as of 2026-12-05.
- TLS 1.3 support on Console, Scan Engine and agent: not stated.
- Console credential-store encryption algorithm: not stated.

## Sources

- https://docs.rapid7.com/insightvm/tls-10-and-11-support-for-insight-solutions-end-of-life-announcement/ (fetched 2026-12-05)
- https://docs.rapid7.com/insight-agent/data-collected/ (fetched 2026-12-05)
- https://www.rapid7.com/globalassets/_pdfs/whitepaperguide/rapid7-information-security-whitepaper.pdf (located via search 2026-12-05, not fetched)
- https://www.rapid7.com/globalassets/_content-track-items/content-track-items---is/rapid7-insight-cloud-security-whitepaper---2020.pdf (located via search 2026-12-05, not fetched)
- https://docs.rapid7.com/insightvm/configuring-data-warehousing-settings/ (located via search 2026-12-05, not fetched)

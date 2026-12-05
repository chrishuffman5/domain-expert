# CrowdStrike Falcon Surface Encryption and Post-Quantum Status

> Baseline from vendor pages checked 2026-12-05. Documentation baseline, not a runtime audit. Falcon Surface is a SaaS EASM module of the Falcon platform; its product documentation is behind the Falcon console login, so public statements are thin. Sensor-side and platform detail: `crowdstrike` skill.

## Storage encryption

- Falcon Surface holds discovered asset data (domains, IPs, services, certificates, exposure findings) and your seed lists in the CrowdStrike cloud. It holds no customer keys or secrets beyond API client credentials you create.
- CrowdStrike's public Trust Center and the Falcon Surface product FAQ make **no public at-rest encryption statement** (algorithm, key hierarchy, customer-managed keys) as of 2026-12-05; details are behind the Trust Center "Get access" request.
- Exports you pull (CSV, API results) are your storage problem: they map your external attack surface, so store them encrypted.

## Transport encryption

- Console and API (Falcon API, OAuth2 client credentials) are CrowdStrike-operated HTTPS endpoints. TLS versions and groups are not published on the public pages read.
- Scanning is outbound from CrowdStrike to your internet-facing assets; nothing is installed on your side.
- Integrations you configure (ticketing, SOAR/Fusion workflows, SIEM pulls) use the API over TLS; protect API client secrets in a vault and scope them read-only.

## Post-quantum status

- No CrowdStrike PQC statement found on crowdstrike.com or trust.crowdstrike.com (searched and checked 2026-12-05) [UNVERIFIED: absence only; console docs not reachable].
- Falcon Surface's PQC role is discovery: its TLS/certificate findings are a starting inventory of public endpoints needing hybrid ML-KEM. Whether it reports the negotiated key-exchange group is not documented; test hosts with OpenSSL 3.5+ (`-groups X25519MLKEM768`).

## Actions

1. Request CrowdStrike's security documentation (Trust Center) for at-rest and in-transit encryption before storing sensitive seed data; record the answer.
2. Use least-privilege, read-only API clients and rotate their secrets; run API clients on a runtime that offers hybrid ML-KEM (OpenSSL 3.5+, Go 1.24+).
3. Encrypt and access-control exported attack-surface data.
4. Export TLS/certificate findings into your PQC endpoint inventory and confirm key exchange per host yourself.

## Verification gaps

- At-rest algorithm, CMK options, data residency, API TLS versions and PQ key exchange: not stated in public CrowdStrike pages as of 2026-12-05.

## Sources

- https://trust.crowdstrike.com/ (fetched 2026-12-05; no encryption detail without access request)
- https://crowdstrike.com/products/security-and-it-operations/falcon-surface/faq (fetched 2026-12-05; no encryption detail)
- https://www.crowdstrike.com/en-us/resources/data-sheets/falcon-surface/ (located via search 2026-12-05, not fetched)

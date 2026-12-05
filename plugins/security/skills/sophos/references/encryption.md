# Sophos Central Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your Sophos Central account and agent versions. Sophos's trust pages now describe the cloud platform as "Sophos Fusion"; the console and API remain Sophos Central in this skill.

## Storage encryption

- Sophos-operated SaaS, hosted on AWS and Microsoft Azure. Each account lives in a named region chosen at creation; customer data stays in that region, replicated across availability zones.
- "All data at rest is encrypted using volume-level encryption" (storage volumes, object storage, VM drives).
- Sensitive customer data adds field-level encryption "using a per-field multi-part key"; key parts come from several locations including a key management system, and "Each key is unique to every customer, and every field."
- Databases are at least triplicated; each instance's volume is snapshotted hourly.
- Algorithms and key lengths are not stated on the platform page; Sophos's PQC page says bulk data under AES-256 is not materially weakened by known quantum attacks. No customer-managed key (BYOK) option is stated.
- Endpoint side: CryptoGuard keeps local protected backups for ransomware rollback; their encryption is not documented on the pages read.

## Transport encryption

- "Transport-level encryption is used to secure management communication" between agents and the platform, with certificates and server validation. TLS versions are not stated.
- Updates download over HTTPS by default; if devices are not using it, enable HTTPS updating in Global Settings.
- Account passwords are never stored or sent in plain text.
- Central API (`id.sophos.com` OAuth, `api.central.sophos.com`): HTTPS; the client leg's TLS is decided by your runtime.
- Sophos plans "TLS 1.3+ on all external and internal services" for Fusion and cloud services (status: in progress, page updated 2026-12-01).

## Post-quantum status

- Sophos commits to "quantum readiness across our products and services by 2029", hybrid-first (for example X25519 + ML-KEM), with data in transit prioritized over signatures and data at rest.
- Available now: Sophos Firewall detection and control of PQ TLS sessions in SFOS v22 MR2. In progress: hybrid PQ TLS on the firewall (OpenSSL 3.5+), ML-KEM for IPsec, cloud services TLS 1.3 + hybrid key exchange.
- Planned: Sophos Endpoint adopts Microsoft/Apple OS PQ suites at GA; MDR/XDR via the shared cloud platform; email/S-MIME. No algorithm or date for update/firmware signing (ML-DSA not yet used by any listed product).

## Actions

1. Enforce HTTPS updating for every device in Global Settings.
2. Call the Central API from an OpenSSL 3.5+ / Go 1.24+ runtime so your leg can negotiate hybrid ML-KEM once Sophos endpoints offer it.
3. Choose the data region deliberately at account creation; it cannot be changed later.
4. Track the Sophos PQC roadmap page for cloud-service and endpoint milestones; ask Sophos for agent-to-cloud TLS versions and update-signing algorithms in writing.
5. On Sophos Firewall, upgrade to SFOS v22 MR2+ to see and control PQ TLS traffic (firewall skills cover configuration).

## Verification gaps

- TLS versions for agent, console and API connections; at-rest algorithm; BYOK: not stated on the pages read (2026-12-05).
- The "Cryptographic resilience" trust page returned a client error on 2026-12-05 and was not read.

## Sources

- https://www.sophos.com/en-us/trust/post-quantum-cryptography-at-sophos (fetched 2026-12-05; page updated 2026-12-01)
- https://www.sophos.com/en-us/trust/sophos-central (fetched 2026-12-05)
- https://www.sophos.com/en-us/trust/cryptographic-resilience-at-sophos (located via search 2026-12-05, fetch failed)
- https://support.sophos.com/support/s/article/KBA-000003272?language=en_US (Central data storage; located via search 2026-12-05, not fetched)

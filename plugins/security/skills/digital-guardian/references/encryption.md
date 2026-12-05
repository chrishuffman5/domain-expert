# Digital Guardian (Fortra DLP) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Digital Guardian is now marketed as Fortra DLP; detailed admin docs are behind the customer portal, so most specifics below are gaps.

Read this for: what the public Fortra/DG documentation says about at-rest and in-transit protection, and what to ask Fortra.

## Storage encryption

- **Hosted platform (DGMC/ARC, SaaS):** Fortra's platform technical overview says DG "hosts all hardware and software at a secure SSAE 16 certified data center" and the service is "Powered by AWS". No at-rest algorithm, key hierarchy, or customer-managed key option is stated.
- **Endpoint agent:** events are "cryptographically signed at the point of use" and all components are signed and verified on start-up/update. Signing gives integrity, not confidentiality; encryption of the local event cache is not stated.
- **Encrypt action:** documents "are automatically encrypted prior to completing action" (email, transfer to repository). The cipher, and whether the DRM partner or DG supplies the keys, is not stated in public docs; the skill's PQC section treats the DRM product's RSA key wrapping as the quantum exposure.
- **Your copies:** SIEM exports, ARC report downloads and quarantined files leave DG's protection; encrypt them in the destination.

## Transport encryption

- Agent-to-server/cloud, console, and API transport encryption (TLS versions, certificate pinning, ports) is not stated in the public technical overview.
- Windows agents are expected to use the OS TLS stack (SChannel), so versions and groups would follow Windows configuration [UNVERIFIED: not stated by Fortra]. See the os plugin's `windows-client` skill.
- Network DLP inspects HTTP/HTTPS uploads via proxy ICAP: the proxy terminates TLS, so the proxy's TLS stack decides protection on that leg.
- SIEM/SOAR forwarding: transport depends on the connector and destination you configure; choose a TLS-protected option where the connector offers one.

## Post-quantum status

- No PQC statement found in Fortra/DG public documentation as of 2026-12-05.
- Agent traffic inherits Windows SChannel: hybrid groups (X25519MLKEM768) arrived in 2026 updates and are off by default, so agent telemetry stays classical unless the OS enables them and the DG cloud endpoint offers them.
- DRM-encrypted files exfiltrated today are harvest-now-decrypt-later targets if their keys are RSA-wrapped.

## Actions

1. Ask Fortra in writing for: at-rest cipher and KMS for the hosted DGMC/ARC, agent-to-cloud TLS minimum and groups, and a PQC roadmap.
2. Use TLS on SIEM forwarding and ICAP proxy legs where offered; never ship DLP events in cleartext.
3. Confirm which DRM product backs the Encrypt action and track its PQC plan.
4. Classify private key and certificate files (.pfx, .p12, .key) as high sensitivity in DG policy.

## Verification gaps

- At-rest algorithm, key ownership, BYOK, backup encryption: not stated in Fortra's platform technical overview as of 2026-12-05.
- Agent and console TLS versions, mutual auth, local cache encryption, FIPS 140 validation: not stated in public docs as of 2026-12-05.

## Sources

- https://static.fortra.com/digital-guardian/pdfs/white-paper/dg-platform-technical-overview-wp.pdf (fetched 2026-12-05)
- https://www.fortra.com/digital-guardian ("Digital Guardian is now Fortra DLP"; located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (SChannel groups; per repo addendum, not re-fetched)

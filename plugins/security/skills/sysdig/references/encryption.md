# Sysdig Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version and your contract.

## Storage encryption

- **SaaS:** the Sysdig SaaS Agreement (Feb 2021, Exhibit B s.8) commits only to "the most current industry standard encryption for at-rest encryption of Customer Data". No algorithm, key hierarchy or customer-managed key (BYOK) option is named.
- SaaS runs on third-party cloud infrastructure "such as Amazon Web Services (AWS)" (Exhibit B s.2); customers pick the hosting region.
- **On-premises:** the backend data stores (PostgreSQL among them, per the on-prem docs) run on infrastructure you operate. At-rest encryption is your volume/storage layer's job; the docs read do not describe a Sysdig-level at-rest feature.
- Capture files can be written to customer S3 (`docs.sysdig.com/en/administration/s3_capture_storage/`); apply SSE-KMS bucket encryption yourself [UNVERIFIED: page located via search, not fetched].

## Transport encryption

- **Agent to collector, API, UI:** TLS over 443 to the SaaS region endpoint (for example `us2.app.sysdig.com`). TLS versions and groups are Sysdig-controlled and not stated in the pages read.
- The SaaS Agreement promises "adequate standard in-transit encryption protection" without naming a TLS version.
- **On-prem:** TLS terminates on infrastructure you run; the on-prem docs have a Custom Certificates page for the collector/API endpoints.
- Agents can be routed through an HTTP proxy (agent docs); keep TLS verification on when they are.

## Post-quantum status

- No Sysdig PQC statement found in docs.sysdig.com or sysdig.com searches on 2026-12-05. Assume classical (ECDHE) key exchange on agent and API links until Sysdig states otherwise.
- Workload-side: use Sysdig image scanning to find images with pre-3.5 OpenSSL, pre-1.24 Go, or JDKs pending JEP 527 (Candidate, unscheduled); those cannot negotiate X25519MLKEM768.
- On-prem: hybrid ML-KEM on the collector depends on the ingress/proxy you put in front of it.

## Actions

1. Ask Sysdig (in writing) for the at-rest algorithm, key management model and agent/API TLS versions and groups; the contract text is generic.
2. On-prem: encrypt the backend volumes (PostgreSQL and other stores) and terminate collector TLS on a TLS 1.3, hybrid-capable proxy.
3. Encrypt any customer S3 capture bucket with SSE-KMS and restrict it to the Sysdig role.
4. Use image scanning to build the TLS-library backlog (OpenSSL < 3.5, Go < 1.24).

## Verification gaps

- At-rest algorithm, KMS/HSM use and BYOK not stated in the SaaS Agreement (Feb 2021) as of 2026-12-05.
- Agent-collector TLS version/groups not stated on the pages read. The on-prem architecture page body was not readable via fetch.
- No newer Sysdig security/trust page was located; the SaaS Agreement may be superseded.

## Sources

- https://go.sysdig.com/rs/067-QZT-881/images/Sysdig_SaaS_Agreement.pdf (fetched 2026-12-05)
- https://docs.sysdig.com/en/administration/on-prem-architecture/ (fetched 2026-12-05; navigation only)
- https://docs.sysdig.com/en/administration/s3_capture_storage/ (located via search 2026-12-05, not fetched)
- https://docs.sysdig.com/en/docs/installation/configuration/sysdig-agent/tune-agent/enable-http-proxy-for-agents/ (located via search 2026-12-05, not fetched)

# Google Security Operations (Chronicle) Encryption and Post-Quantum Status

> Baseline from vendor documentation located 2026-12-05. The Google SecOps encryption and CMEK pages exist but their bodies could not be extracted by the fetch tool this pass; statements below marked [UNVERIFIED] need checking on those pages. Documentation baseline, not a runtime audit.

## Storage encryption

- Google SecOps is SaaS on Google Cloud. Ingested raw logs, UDM events, entity graph, detections, cases (SOAR) and reference lists are stored in Google-managed infrastructure in your chosen data region.
- Google publishes a dedicated "Data encryption at rest and in transit" page for SecOps, and a "Configure CMEK" page: customer-managed encryption keys in Cloud KMS are supported for SecOps data. Scope (which data stores), key requirements and whether CMEK must be chosen at tenant provisioning: [UNVERIFIED].
- Default (non-CMEK) at-rest encryption follows Google Cloud's default encryption with Google-managed keys [UNVERIFIED for SecOps-specific algorithm wording].
- Your side: self-hosted forwarders and Bindplane agents can buffer logs on local disk when the upstream is unreachable [UNVERIFIED which buffer modes]; any such buffer is protected only by the host's disk encryption.

## Transport encryption

- Ingestion (forwarder, Bindplane, Ingestion API, feeds) and the SecOps APIs terminate on Google `googleapis.com` endpoints over TLS. googleapis.com endpoints negotiate hybrid ML-KEM (verified repo-wide; see the `cloud-platforms:gcp` skill).
- Log sources to a self-hosted forwarder (syslog/TCP/UDP, Splunk, file) are plaintext unless you configure TLS on that listener; UDP syslog is never encrypted.
- Pull feeds (S3, GCS, Azure Blob, third-party APIs) use the source provider's TLS.
- Google Cloud lets you restrict TLS versions and cipher suites on supported services via Organization Policy ("Restrict TLS cipher suites" page); whether SecOps endpoints honor it: [UNVERIFIED].

## Post-quantum status

- No SecOps-specific PQC setting is documented. Google-side transport is PQ-hybrid when the client offers it; old forwarder runtimes negotiate classical.
- SecOps's PQC role is inventory and detection over UDM `network.tls` fields (`version`, `cipher`, `curve`); see SKILL.md for queries.

## Actions

1. Decide on CMEK before onboarding data if your compliance needs customer-held keys (check the CMEK page for provisioning constraints), and record the Cloud KMS key, region and rotation period.
2. Require TLS on forwarder syslog listeners and move senders off UDP syslog wherever the source supports TCP/TLS.
3. Keep forwarders and Bindplane agents current so they offer X25519MLKEM768 to googleapis.com.
4. Encrypt the disks of forwarder/Bindplane hosts that buffer logs.
5. Build the UDM TLS inventory (classical vs hybrid groups) and a downgrade detection, per SKILL.md.

## Verification gaps

- CMEK scope, provisioning-time constraints and default at-rest algorithm wording: page bodies not extracted 2026-12-05.
- Forwarder listener TLS options and the forwarder's TLS library: not checked in this pass.
- Whether parsers populate `network.tls.curve` for your sources (Zeek/Corelight mapping) remains [UNVERIFIED].

## Sources

- https://docs.cloud.google.com/chronicle/docs/secops/data-encryption (fetched 2026-12-05; body not extracted, navigation only)
- https://docs.cloud.google.com/chronicle/docs/secops/cmek_for_secops (fetched 2026-12-05; body not extracted, navigation only)
- https://docs.cloud.google.com/chronicle/docs/secops/secops-architecture (located via search 2026-12-05, not fetched)
- https://docs.cloud.google.com/chronicle/docs/install/forwarder-configuration-manual (located via search 2026-12-05, not fetched)
- https://docs.cloud.google.com/docs/security/compliance/restrict-tls-cipher-suites (located via search 2026-12-05, not fetched)

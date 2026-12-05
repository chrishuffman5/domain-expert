# SentinelOne Singularity Encryption and Post-Quantum Status

> Baseline from vendor sources checked 2026-12-05. SentinelOne product documentation (Knowledge Base, API docs) sits behind the customer portal and could not be read; most storage and transport specifics below are therefore gaps, not facts. Documentation baseline, not a runtime audit.

## Storage encryption

- SaaS: the management console, Deep Visibility / Singularity Data Lake telemetry, Purple AI queries, and threat artifacts live in SentinelOne's cloud. Algorithm, key hierarchy and customer-managed key (BYOK) options were not confirmed from a readable vendor page [UNVERIFIED]. Ask SentinelOne (Trust Center / account team) and record the answer as vendor-risk evidence.
- Endpoint: the agent keeps local state, quarantine and its configuration on the host; protection of that local store is by agent anti-tamper, not a documented customer-visible encryption setting [UNVERIFIED]. 1-Click Rollback restores from VSS shadow copies, which inherit the volume's own encryption (BitLocker etc.).
- On-prem console (customer-deployed Kubernetes, air-gapped use): storage encryption is whatever your cluster volumes and databases provide; encrypt them.
- API tokens: console-issued, stored wherever your automation keeps them. Keep them in a secrets manager, never in scripts.

## Transport encryption

- Agent to management console and API clients to `https://<tenant>.sentinelone.net`: HTTPS on 443, TLS 1.2+ per this skill's architecture reference [UNVERIFIED: no readable vendor page confirmed versions or groups this pass]. Customers cannot configure the console's TLS settings.
- On-prem / proxy deployments: if the agent goes through a TLS-inspecting proxy, the proxy decides the effective protocol and groups. Prefer exempting the console host from inspection so the agent's own TLS session reaches SentinelOne end to end.
- Your API client leg (scripts, SOAR, SIEM pullers) is the only leg you control: run it on a stack that negotiates TLS 1.3.

## Post-quantum status

- SentinelOne's 2026-12-03 blog (updated 2026-12-04) introduces a **Cryptography Exposure and PQC Readiness dashboard** in the Singularity Console Dashboard Library: eight Event Search hunt queries, Application Inventory for outdated OpenSSL, a Cipher Suite Check Utility for Windows TLS settings, Cloud Native Security for cloud encryption misconfigurations, and AI SIEM for negotiated-TLS data. Results are "candidates, not confirmed algorithm use". Prerequisites: agent 23.1+ (Windows) or 22.4+ (macOS/Linux), Singularity Complete, a data export profile.
- The same post makes no statement on PQC (hybrid ML-KEM, ML-DSA signing) for SentinelOne's own agent, console or cloud. Treat them as classical until SentinelOne says otherwise.

## Actions

1. Use the PQC Readiness dashboard and Application Inventory to find hosts with OpenSSL < 3.5 / OpenSSH < 10.0 and weak Windows cipher-suite settings; feed results into the crypto inventory, confirming each candidate.
2. Ask SentinelOne in writing for: at-rest algorithm and BYOK options, agent-console TLS versions and key-exchange groups, agent package signing algorithm, and its PQC roadmap.
3. Run API automation on a TLS 1.3, hybrid-capable client (OpenSSL 3.5+, Go 1.24+) and store API tokens in a secrets manager with rotation.
4. Use Ranger to find internal TLS/SSH services that need upgrading.

## Verification gaps

- At-rest encryption, BYOK, TLS versions and agent signing algorithms: not stated on any publicly readable SentinelOne page found 2026-12-05. The Data Protection Addendum PDF on sentinelone.com is blocked to automated fetching (robots).

## Sources

- https://www.sentinelone.com/blog/answering-the-nsa-s-post-quantum-call-how-sentinelone-helps-customers-find-weak-encryption/ (fetched 2026-12-05)
- https://www.sentinelone.com/wp-content/uploads/2024/02/S1-Data-Protection-Addendum-OnlineSept-2023.pdf (located via search 2026-12-05, not fetched: robots-disallowed)

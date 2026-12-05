# Cortex XDR Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify with Palo Alto for your tenant and agent version.

## Storage encryption

- SaaS tenant (XQL datasets, alerts, incidents, uploaded files): no algorithm, key hierarchy or customer-managed key statement found in Cortex XDR docs read as of 2026-12-05. The Advanced Email Security module page says only that data at rest is governed by "storage policies and encryption-at-rest controls" and points to the Cortex Privacy Datasheet (PDF, not read).
- Endpoint: Cortex documents a Disk Encryption endpoint-hardening profile (page located via search); it covers the host's disk, not agent data.
- Broker VM and XDR Collectors cache data locally; at-rest protection not stated on the pages read.

## Transport encryption

- Agent to tenant: HTTPS on 443 to `ch-`, `dc-`, `cc-` and `lrc-<region>` FQDNs; Live Terminal uses `wss://lrc-<region>.paloaltonetworks.com`. Traffic is "fully encrypted in transit to the deployment region"; regional-only deployments terminate TLS handshakes inside the region.
- TLS version, groups, and certificate pinning are not stated. Palo Alto recommends adding the required FQDNs to the SSL Decryption Exclusion list if decryption breaks agent connectivity.
- Broker VM, collectors and API: TLS to the tenant; versions not stated on the pages read.

## Post-quantum status

- No PQC statement for agent-to-tenant TLS, content/agent signing or tenant storage found in Cortex docs searched on 2026-12-05. Palo Alto's PQC work is in PAN-OS and Prisma Access (see the network firewall skills). Treat Cortex XDR channels as classical until Palo Alto states otherwise.

## Actions

1. Exclude the agent FQDNs from NGFW SSL decryption so the agent keeps its own end-to-end TLS; do not count NGFW PQC policy as covering the agent.
2. Ask Palo Alto (account team or the privacy datasheet) for tenant at-rest algorithm, key custody, agent TLS versions/groups and signing algorithm.
3. Restrict API clients to TLS 1.2+ from an ML-KEM-capable runtime (OpenSSL 3.5+, Go 1.24+).
4. Use Host Insights inventory to find OpenSSL < 3.5, OpenSSH < 10.0 and old JDKs on endpoints.

## Verification gaps

- Tenant at-rest encryption details, customer-managed keys, agent TLS minimum version and pinning, PQC roadmap: not stated in Cortex XDR docs read (2026-12-05).

## Sources

- https://cortex-docs.paloaltonetworks.com/cortex-xdr-3.x/cortex-xdr-3.x-documentation/onboard-and-configure-cortex-xdr/deployment-steps/step-1-activate-cortex-xdr/enable-access-to-required-panw-resources (fetched 2026-12-05)
- https://cortex-docs.paloaltonetworks.com/cortex-xdr-5.x/detect-investigate-and-respond-to-threats/cortex-advanced-email-security/advanced-email-security-module-security-and-compliance (fetched 2026-12-05)
- https://www.paloaltonetworks.com/resources/datasheets/cortex-xdr-privacy (fetched 2026-12-05; landing page only, PDF not read)
- https://cortex-docs.paloaltonetworks.com/cortex-xdr-3.x/cortex-xdr-3.x-documentation/endpoint-security/install-and-manage-endpoints/set-up-endpoint-protection/harden-endpoint-security/disk-encryption (located via search 2026-12-05, not fetched)

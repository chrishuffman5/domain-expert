# Microsoft Sentinel Playbooks (Azure Logic Apps) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running workflow and plan (Consumption vs Standard). Sentinel workspace (Log Analytics) encryption belongs to the `sentinel` skill; Key Vault key types to the `azure-key-vault` skill.

## Storage encryption

- Logic Apps "stores and automatically encrypts data at rest by using Azure Storage", with Microsoft-managed keys by default. This covers run history: trigger/action inputs and outputs, including incident and entity payloads a playbook handles.
- Run history is the main leak surface: tokens, API keys and enrichment results persist there unless secured. Set `runtimeConfiguration.secureData.properties` to `["inputs","outputs"]` (designer: Settings > Security > Secure Inputs / Secure Outputs). Secured data is not sent to Log Analytics and the run history API does not return secured outputs.
- Coverage is partial: Compose, Parse JSON and Response only offer Secure Inputs; Scope, Switch and Until offer neither. A downstream action consuming a secured output has its inputs hidden, but its own Secure Inputs setting is not turned on automatically.
- Workflow parameters of type `securestring`/`secureobject` are not returned with the resource definition; deployment templates can pull them from Key Vault.
- Restrict who can read run contents: Consumption "IP ranges for contents" (e.g. `0.0.0.0-0.0.0.0` blocks all), Standard Networking > Access restrictions.
- Customer-managed keys for Logic Apps run data: not stated on the page read (see Verification gaps).

## Transport encryption

- Inbound (Request / HTTP Webhook triggers, callbacks, incl. Sentinel incident/alert/entity triggers): TLS 1.2 minimum, enforced by the service. Recommended suites are ECDHE with AES-GCM/CBC and SHA-256/384; legacy suites (`TLS_RSA_*`, `*_3DES_EDE_CBC_SHA`) remain "for backward compatibility" only.
- Outbound HTTP trigger/action: TLS 1.0, 1.1, 1.2 or 1.3; the service negotiates the highest version the target supports. There is no documented 1.2 floor on outbound calls, so the target endpoint's configuration decides. Only call targets that are TLS 1.2+.
- Authentication: prefer managed identity (Entra ID). The HTTP action can request bearer tokens for any audience (valid one hour), and workflow editors effectively hold every assigned identity's permissions: restrict Logic App Contributor.
- Inbound auth hardening: disable SAS on Request triggers (`sasAuthenticationPolicy` `"state": "Disabled"`) and require `Bearer`/`PoP` via a trigger condition. `Authorization` headers are hidden from inputs/outputs unless `IncludeAuthorizationHeadersInOutputs` is set: never set it.

## Post-quantum status

- Microsoft's Logic Apps security page does not mention post-quantum or ML-KEM key exchange for inbound or outbound TLS (fetched 2026-12-05). Treat both legs as classical [UNVERIFIED either way]; the playbook cannot choose TLS groups.
- Azure Key Vault has no ML-KEM/ML-DSA key types (see `azure-key-vault`); it still keeps secrets out of definitions and run history.
- HNDL exposure is the credentials and incident data in transit; short-lived managed-identity tokens limit the value of recorded traffic.

## Actions

1. Turn on Secure Inputs and Secure Outputs for every action that carries credentials, tokens or sensitive incident data; check the downstream actions too.
2. Replace connector client secrets and API keys with managed identity; where impossible, use Key Vault references and rotate keys on a schedule.
3. Audit outbound HTTP targets for TLS 1.2+ (the runtime will fall back to TLS 1.0/1.1 if a target only offers those).
4. Disable SAS on Request triggers and restrict run-history content access by IP / access restrictions.
5. Limit Logic App Contributor and workflow editor roles: they inherit every assigned managed identity.

## Verification gaps

- Customer-managed key options for Logic Apps run history were not in the portion of the page read (page truncated at 100k chars). Standard plan storage-account details not re-read this pass.
- No Microsoft statement on PQC or hybrid key exchange for Logic Apps endpoints as of 2026-12-05.

## Sources

- https://learn.microsoft.com/en-us/azure/logic-apps/logic-apps-securing-a-logic-app (fetched 2026-12-05)
- Sibling skills: `sentinel`, `azure-key-vault` (Key Vault PQC status).

# Cortex XSIAM Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant and current docs.

## Storage encryption

- Tenant data runs on Google Cloud. Without BYOK, Google Cloud envelope encryption applies: random data encryption keys (DEKs) encrypt data and Google-managed key encryption keys (KEKs) wrap the DEKs.
- **Bring your own keys (BYOK):** you import a customer-generated 32-byte symmetric KEK (vendor example: `openssl rand 32`) into a per-tenant Google Cloud KMS. Two keys are used: one for the data lake (BigQuery) and one for all other tenant services; one key may serve both.
- Key import wrapping methods: `RSA_OAEP_3072_SHA256_AES_256` (default), `RSA_OAEP_4096_SHA256_AES_256`, `RSA_OAEP_3072_SHA256`, `RSA_OAEP_4096_SHA256`.
- BYOK can be set at activation (Advanced > BYOK), later for a paused activation ("Set Up Encryption Keys"), or via key rotation on an existing tenant.
- Disabling all keys (with tenant deactivation, Account Admin role) makes the tenant inaccessible, can stop agents receiving policy/config/updates, may lose data, and needs Customer Success to reverse.
- On-prem components: Broker VM and collectors hold credentials and buffered data locally; their at-rest protection is not stated on the pages read.

## Transport encryption

- Not stated on the pages read: TLS versions for the tenant UI/API, Broker VM to tenant, XDR agent to tenant, or outbound data-source collectors. [UNVERIFIED]
- Customer-side TLS clients are Broker VM, collectors, agents, and Automation Center integrations; keep them current, since their TLS stacks decide what they negotiate.
- Never disable certificate validation on integration instances outside a lab.

## Post-quantum status

- No XSIAM-specific PQC setting found in Palo Alto Networks documentation as of 2026-12-05. XSIAM's PQC role is inventory and detection of negotiated TLS groups in ingested Zeek/NGFW data; see the PQC section in `../SKILL.md`.
- BYOK key import uses RSA-OAEP wrapping (classical); the wrapped KEK itself is a 256-bit symmetric key, which is not a Shor target.

## Actions

1. Decide on BYOK at activation if policy requires customer-held keys; document the rotation and disable procedure and who holds Account Admin.
2. Generate and keep the KEK in your own HSM or vault; never leave the raw `openssl rand` output on a workstation.
3. Keep Broker VM, collectors and agents on current releases.
4. Ask Palo Alto Networks for tenant TLS versions and FIPS status if required by compliance.

## Verification gaps

- TLS versions and cipher policy for tenant, agent and broker channels; HSM backing of the per-tenant KMS; data-encryption algorithm; FIPS 140 status: not stated on the BYOK page as of 2026-12-05.

## Sources

- https://cortex-docs.paloaltonetworks.com/cortex-xsiam/onboard-cortex-xsiam/deployment-steps/activate-cortex-xsiam/bring-your-own-keys (fetched 2026-12-05)
- https://cortex-docs.paloaltonetworks.com/cortex-xsiam/onboard-cortex-xsiam/deployment-steps/activate-cortex-xsiam (located via search 2026-12-05, not fetched)

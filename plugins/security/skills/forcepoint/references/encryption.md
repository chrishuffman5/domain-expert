# Forcepoint DLP Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Incident and policy data:** Forcepoint Security Manager (FSM) stores incidents, policies and configuration in the customer's Microsoft SQL Server. Encryption at rest of that database is the customer's SQL Server responsibility (TDE or volume encryption); Forcepoint documentation read does not state any product-level database encryption.
- **Removable-media encryption (endpoint):** the Endpoint profile Encryption tab offers "Encrypt with profile key" and "Encrypt with user password", using a 256-bit AES algorithm. Each endpoint profile has its own key; the key is double encrypted.
- **Default key risk:** the default profile key is derived from the password of the administrator who installed Security Manager. Always create a new profile key; a key stays "Pending" until deployed, then the old one becomes decryption-only ("Archived Keys", up to 9 enabled).
- Always back up encryption keys whenever they change (Forcepoint recommendation, "Backing up encryption keys").
- **Forcepoint ONE (SaaS):** no at-rest or BYOK statement was reached in this pass [UNVERIFIED].

## Transport encryption

- **FSM to SQL Server:** encryption is a check box, **Encrypt connection**, on the SQL Server screen of the Forcepoint Management Infrastructure Setup wizard. Forcepoint recommends it; the default is not stated. Enable it after install via Forcepoint Security Setup → Modify, then repeat for every installed Forcepoint module.
- **Protector SMTP:** TLS for the protector's Postfix MTA is a separate configuration (Forcepoint tech paper "Configuring Postfix to Enable Protector TLS").
- **Endpoint ↔ server, FSM ↔ protector/Discover agents:** TLS versions and cipher settings not stated on pages read [UNVERIFIED].
- **Web channel:** HTTPS inspection happens in the proxy (Forcepoint Web Security / ONE SWG) via break-and-inspect; its TLS stack decides what clients and servers negotiate.

## Post-quantum status

- No Forcepoint PQC statement found on help.forcepoint.com in searches on 2026-12-05 [UNVERIFIED: absence only].
- PQ exposure is inherited: the inspecting proxy, the email encryption module or partner (ZixGateway, Proofpoint Encryption), and FSM/agent channels. Removable-media AES-256 is not quantum-vulnerable at 256 bits, but password-derived keys are only as strong as the password.

## Actions

1. Mark **Encrypt connection** for SQL Server on FSM and every module; enable TDE or volume encryption on the incident database.
2. Replace the default endpoint profile key (admin-password derived) and back up keys after each change.
3. Test HTTPS break-and-inspect against browsers sending hybrid X25519MLKEM768 ClientHellos before rollout.
4. Keep FSM, protector and endpoint channels on internally issued, short-lived certificates.

## Verification gaps

- TLS versions for endpoint, protector and Discover channels; FIPS mode for DLP; Forcepoint ONE at-rest and key management: not stated on pages read as of 2026-12-05.

## Sources

- https://help.forcepoint.com/dlp/10/dlphelp/ACE65B16-AB06-460B-A213-12AEB212A3C7.html (Endpoint profile: Encryption tab; fetched 2026-12-05)
- https://help.forcepoint.com/dlp/10/install/E1F2170D-BBCB-43E8-B1E1-AEDBF665D347.html (Configuring encrypted connection to SQL Server; fetched 2026-12-05)
- https://help.forcepoint.com/docs/data/tech_papers/tls_enabled_postfix/protector_tls.pdf (located via search 2026-12-05, not fetched)
- https://help.forcepoint.com/websec/en-us/on-prem/85/fips/wsop_85x_fips_en-us.pdf (Web Security FIPS 140-2 guide; located via search 2026-12-05, not fetched)

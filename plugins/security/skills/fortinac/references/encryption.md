# FortiNAC Encryption and Post-Quantum Status

> Baseline from vendor documentation checked 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. The FortiNAC-F release and agent notes fetched on 2026-12-05 contain no encryption or TLS statements, so most lines below are marked.

## Storage encryption

- **Appliance database** (hosts, profiles, policies, users, RADIUS secrets, switch credentials): at-rest encryption method and key location not stated in pages read [UNVERIFIED]. Treat the appliance disk and its backups as sensitive; keep backups on encrypted storage.
- **HA:** primary and secondary replicate the database (see SKILL.md HA section); the protection of that replication channel is not documented in pages read [UNVERIFIED].
- **Credentials held:** SNMP communities/v3 keys, SSH credentials for switch VLAN changes, RADIUS shared secrets, directory bind accounts. Their exposure on the appliance is the real at-rest risk.

## Transport encryption

| Channel | Protection | Status |
|---|---|---|
| Admin UI / REST API | HTTPS with admin certificate | TLS versions not stated [UNVERIFIED] |
| Captive portal | HTTPS with portal certificate | TLS versions not stated [UNVERIFIED] |
| Persistent / dissolvable agent ↔ server | TLS | "TLS 1.2 disabled from agent F 7.6.0" not found in the F 7.6.0 agent release notes overview [UNVERIFIED] |
| 802.1X EAP (RADIUS server/proxy ↔ supplicant) | EAP-TLS / PEAP tunnel | Decided jointly with the supplicant's TLS stack |
| RADIUS (switch/AP ↔ FortiNAC) | UDP + MD5 shared secret | Not encrypted; enforce Message-Authenticator |
| Switch control | SSH or SNMP (v1/v2c cleartext; v3 authPriv encrypted) | Decided by each switch OS |
| Security Fabric connectors (FortiGate, FortiAnalyzer) | TLS + Fabric certificates | Details not reached [UNVERIFIED] |

- FortiNAC is a Linux appliance; its TLS library and version are not documented in pages read [UNVERIFIED].

## Post-quantum status

- No FortiNAC hybrid ML-KEM, ML-DSA or PQC roadmap found in FortiNAC-F 7.6 documentation as of 2026-12-05.
- FortiOS 7.6 quantum-safe IPsec is a FortiGate feature, not FortiNAC. Windows SChannel hybrid groups exist but are off by default, so EAP tunnels are classical today.
- Full inventory, verification commands and hardening: `references/pqc-security.md`.

## Actions

1. Move PEAP users to EAP-TLS; enforce Message-Authenticator on every RADIUS client.
2. Use SNMPv3 authPriv and SSHv2 for switch control; retire SNMP v1/v2c write communities.
3. Restrict the admin UI/API to a management network; disable TLS 1.0/1.1 and non-AEAD ciphers where configurable.
4. Carry FortiNAC ↔ remote switch/FortiGate traffic over FortiGate IPsec when it crosses untrusted networks.
5. Encrypt appliance backups and rotate stored switch/RADIUS credentials after any appliance exposure.

## Verification gaps

- F 7.6.7 and 7.6.8 release notes were not reviewed for TLS or PQC changes.
- Appliance at-rest encryption, HA sync protection, TLS versions per channel, FIPS mode, and agent TLS minimum: not stated in FortiNAC-F 7.6 release/agent notes as of 2026-12-05.

## Sources

- https://docs.fortinet.com/document/fortinac-f/7.6.0/agent-release-notes/15852/overview-of-version-f-7-6-0 (fetched 2026-12-05; no TLS statement)
- https://docs.fortinet.com/document/fortinac-f/7.6.6/release-notes/676798/agents (fetched 2026-12-05; agent compatibility only)
- https://docs.fortinet.com/document/fortigate/7.6.0/new-features/90507 (FortiOS 7.6 quantum-safe IPsec; located via search 2026-12-04, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (SChannel hybrid groups, off by default)

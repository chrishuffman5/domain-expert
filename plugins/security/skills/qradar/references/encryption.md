# IBM QRadar SIEM Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your QRadar version (7.5.x or 7.6.0 appliances and software installs). IBM publishes few crypto specifics; much below is a gap.

## Storage encryption

- **Ariel event/flow data, PostgreSQL config DB, offense data, backups:** no built-in at-rest encryption setting found in IBM docs read as of 2026-12-05 [UNVERIFIED]. Use self-encrypting drives, LUKS/dm-crypt below the OS, or encrypted SAN/cloud volumes, and encrypt backup targets.
- **Credentials** stored for log source protocols, scanners and apps sit in the Console configuration; the protection algorithm is not stated in pages read.
- **SaaS:** QRadar SaaS assets passed to Palo Alto Networks in September 2024; request the at-rest statement from whoever operates your service [UNVERIFIED].

## Transport encryption

- **Between managed hosts:** QRadar uses **OpenSSH tunnels** initiated by the connecting host; encryption is **on by default** when you add a managed host and covers all client applications on that host. On non-Console hosts, tunnels are set up automatically for database and support-service connections to the Console. Encryption can be disabled per host; do not.
- **Remote Tunnel Initiation:** on an Event Collector you can reverse which side starts the tunnel (firewall traversal); not available between Console and managed hosts.
- **Log ingestion:** TLS Syslog protocol (commonly port 6514) with optional client-certificate authentication; WinCollect and Disconnected Log Collector can send over TLS. TLS versions and cipher defaults were not retrieved (IBM TLS log-source page failed to load on 2026-12-05) [UNVERIFIED].
- **Console UI and REST API:** HTTPS on 443 with a self-signed certificate until you replace it [UNVERIFIED: not re-read 2026-12-05]; supported TLS versions not stated in pages read.
- **Outbound:** forwarding destinations, Data Gateway and app integrations use TLS where configured; plain UDP/TCP syslog forwarding is unencrypted.
- **QRadar Network Insights** can decrypt SSL/TLS traffic it inspects when given server keys (separate IBM doc).

## Post-quantum status

- No QRadar PQC support or roadmap found in IBM documentation as of 2026-12-05.
- Managed-host tunnels follow the OpenSSH IBM ships on the appliance OS; Console/API/TLS syslog follow the bundled Java/OpenSSL stacks. Do not hand-edit them; wait for IBM fix packs.
- QRadar's PQ role is detection: inventory TLS groups from Zeek/proxy events (see SKILL.md PQC section).

## Actions

1. Keep managed-host encryption enabled on every host; audit with the deployment view after each add.
2. Move every log source that crosses untrusted networks to TLS Syslog or WinCollect TLS with client certificates; retire UDP syslog across segments.
3. Replace the Console self-signed certificate with one from your PKI.
4. Encrypt Ariel, PostgreSQL and backup storage at the disk/volume layer, and store backups off-box encrypted.
5. Front internet-reachable ingestion with a PQ-capable TLS proxy (hybrid `X25519MLKEM768`).

## Verification gaps

- TLS versions/ciphers for Console, API and TLS Syslog, and FIPS mode availability in 7.5.x and 7.6.0: not stated in pages read as of 2026-12-05.
- Built-in at-rest encryption for Ariel/PostgreSQL and QRadar on Cloud at-rest statement: not found.
- OpenSSH tunnel algorithms (KEX/ciphers) on managed hosts: not documented in pages read.

## Sources

- https://www.ibm.com/docs/SSKMKU/com.ibm.qradar.doc/c_qradar_adm_encryption.html (fetched 2026-12-05)
- https://www.ibm.com/support/pages/node/7123158 (Enable or Disable Host Connection Encryption on Managed Hosts; fetched 2026-12-05, body behind login)
- https://www.ibm.com/docs/en/qradar-common?topic=destinations-configuring-tls-log-source (fetch failed 2026-12-05)
- https://www.ibm.com/docs/en/SSKMKU/com.ibm.qradar.doc/c_qni_decrypt_ssl_intro.html (located via search 2026-12-05, not fetched)

# Dell Unity Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running Unity OE (5.5.x current; latest 5.5.5.0.5.073, released 2026-10-01; recommended target 5.5.4.0.5.037).

## Storage encryption

- **D@RE is controller-based encryption** with no performance impact. It **can only be enabled at system installation with the appropriate license**: a system shipped without it cannot be retrofitted.
- Cipher and FIPS level are not stated in the docs fetched (the skill's AES-256 claim is [UNVERIFIED]).
- **Keystore:** encryption keys change whenever a drive is bound or unbound (pool create/delete/expand, FAST Cache changes, hot sparing). Back up the keystore externally after each such change.
- **External key manager (KMIP):** supported on physical deployments; the CLI guide has "Manage KMIP support" and "Change encryption setting for KMIP support" sections (body not retrievable 2026-12-05). The CLI guide marks D@RE and KMIP as physical deployments only (not UnityVSA).

## Transport encryption

- **Management (Unisphere, REST, uemcli):** OE 5.5 enforces TLS 1.2 (TLS 1.0/1.1 must be disabled before upgrade). TLS 1.3 support not confirmed.
- **Replication (async/sync, block and file):** in-flight encryption not documented; tunnel inter-site links through IPsec or MACsec.
- **File:** enable SMB 3 encryption on sensitive shares; prefer NFSv4.1 with Kerberos where clients support it (existing skill guidance).
- **iSCSI:** no data encryption documented; isolate on dedicated networks.
- **KMIP:** TLS/mTLS to the KMS; key types not documented.

## Post-quantum status

- No Unity OE PQC support or roadmap; end-of-sale platform, expect none. Without confirmed TLS 1.3, hybrid ML-KEM cannot be negotiated.
- D@RE is symmetric and not Shor-exposed. Replication and KMIP sessions are the harvest-now-decrypt-later targets.
- Details and compensating controls: `pqc-security.md`. Migration target: the `dell-powerstore` skill.

## Actions

1. Back up the D@RE keystore externally after every bind/unbind event.
2. Wrap replication links in IPsec/MACsec; Unity offers no documented in-flight encryption.
3. Use external KMIP where licensed, isolate KMIP and management networks, keep TLS 1.2 enforced.
4. Turn on SMB 3 encryption and Kerberos NFS for sensitive data.
5. Plan migration to PowerStore for data that must stay confidential past 2030.

## Verification gaps

- The Unity Security Configuration Guide (March 2025) requires login and was not read: cipher, FIPS level, KMIP versions and TLS 1.3 remain unconfirmed.
- uemcli D@RE/KMIP object paths not confirmed.

## Sources

- https://www.dell.com/en-us/infohub/articles/dell-unity-best-practices-guide-1 (fetched 2026-12-05)
- https://www.dell.com/support/kbdoc/en-us/000019181/dell-emc-unity-dare-keystore-backup-best-practices-user-correctable (fetched 2026-12-05)
- https://www.dell.com/support/manuals/en-us/unity-380/unity_p_cli_user_guide/manage-data-at-rest-encryption-physical-deployments-only?guid=guid-69d7ba13-bd6d-460e-ba26-52a0a37722a4&lang=en-us (fetched 2026-12-05; table of contents only)
- https://www.dell.com/en-us/dt/documentation/unity-family/unity-p-security-config-guide/data-security-settings.htm (fetched 2026-12-05; document index)

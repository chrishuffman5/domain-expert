# SSAS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (SQL Server 2022/2025 Analysis Services docs). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **What is encrypted:** per-database sensitive data (data-source credentials, connection strings, ImpersonationAccount passwords) with a **database encryption key**; server-wide secrets (`Log\QueryLog\QueryLogConnectionString`, impersonation credentials) also encrypted.
- **Key hierarchy:** each database key is encrypted by a server-wide encryption key. From **SSAS 2022 CU1** (enhanced encryption) the server key is protected by **DPAPI** using the service account and local machine; it can only be decrypted by the same service account on that machine. Algorithms are not named in the doc.
- **Enhanced-encryption upgrade:** legacy databases block schema writes (e.g. adding a data source) until upgraded with `<ddl922:EnsureProperEncryption>true</...>` on `Restore` or `RemoveDiscontinuedFeatures`, which also regenerates the database key. Upgraded databases cannot load on earlier SSAS versions. SSAS 2025 exposes `CRYPTOKEY_UPDATED` and `ENCRYPTION_LEVEL` in `DBSCHEMA_CATALOGS`. Failover clustering with enhanced encryption needs SSAS 2025 and one AD domain account on all nodes.
- **Service account changes** can break decryption ("Server Gen2 cryptokey is not present"); follow the documented backup/reinstall or detach/reattach procedure.
- **Model data** (VertiPaq segments, MOLAP files) and backups: no native data-file encryption found in the docs read; use volume encryption (BitLocker) and encrypt `.abf` backups with a backup password (option not re-verified this round). Local cubes use `Encrypt Password` (default False).

## Transport encryption

- **Native XMLA over TCP:** protection comes from the SSPI `Protection Level` connection property: `None`, `Connect`, `Pkt Integrity`, `Pkt Privacy` ("signed encryption, supported only for TCP"). SSPI package selectable (Negotiate/Kerberos/NTLM). No TLS on this channel in the docs read; default level not stated.
- **HTTP(S) access:** `msmdpump.dll` on IIS; TLS is IIS/SChannel, credentials pass per the IIS auth mode (Basic or Windows), so never use Basic without HTTPS.
- **Processing connections** to source databases are separate driver handshakes; set encryption in each data source connection string.
- SChannel versions/groups: see the os `windows-server` skill.

## Post-quantum status

- No SSAS PQC statement. HTTPS (msmdpump/IIS, Azure AS) PQ key exchange is SChannel's: hybrid groups are TLS 1.3-only and off by default.
- `Pkt Privacy` uses SSPI (Kerberos/NTLM) session keys, which are symmetric and not a TLS key exchange, so the TLS PQ question does not apply to native TCP; it is still not encryption you should expose to untrusted networks.
- At-rest keys are DPAPI-protected (symmetric, machine/account-derived); no RSA wrap is documented for SSAS.

## Actions

1. Require `Pkt Privacy` with Kerberos (AES) for native connections; never expose 2383 to untrusted networks.
2. Publish HTTP access only over HTTPS; pilot SChannel hybrid groups on that IIS host after client testing.
3. On 2022 CU1+, upgrade every database to enhanced encryption and rotate database keys (`RemoveDiscontinuedFeatures`).
4. Encrypt processing connections to sources and protect data/backup volumes with BitLocker and backup passwords.
5. Store data-source credentials only after the enhanced-encryption upgrade; keep the service account stable (it gates DPAPI decryption).

## Verification gaps

- Cipher algorithms for database/server keys and the default `Protection Level` are not stated on pages read (2026-12-05).
- Azure Analysis Services at-rest/TLS statements not fetched this round.

## Sources

- https://learn.microsoft.com/en-us/analysis-services/instances/encryption-upgrade?view=sql-analysis-services-2025 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/analysis-services/instances/connection-string-properties-analysis-services?view=asallproducts-allversions (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/analysis-services/adomd/multidimensional-models-adomd-net-client/connections-in-adomd-net-establishing-secure-connections?view=sql-analysis-services-2025 (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/analysis-services/instances/configure-http-access-to-analysis-services-on-iis-8-0?view=sql-analysis-services-2025 (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified in earlier round, not re-fetched)

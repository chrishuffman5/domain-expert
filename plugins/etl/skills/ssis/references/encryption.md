# SQL Server Integration Services (SSIS) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (SQL Server 2025 / ver17 docs). Documentation baseline, not a runtime audit: verify against the installed version. SQL Server engine encryption (TDE, Always Encrypted, TLS 1.3/TDS 8.0) lives in the database plugin's `sql-server` skill; Schannel detail in the os plugin's `windows-server` skill.

## Storage encryption (credentials in packages and the catalog)

| Protection level | Scope | Mechanism |
|---|---|---|
| `DontSaveSensitive` | sensitive values dropped on save | none |
| `EncryptSensitiveWithUserKey` (**default**) | sensitive values | DPAPI, current user profile |
| `EncryptSensitiveWithPassword` | sensitive values | password, AES-256 |
| `EncryptAllWithPassword` | whole package | password, AES-256 |
| `EncryptAllWithUserKey` | whole package | DPAPI, current user profile |
| `ServerStorage` | whole package | SQL Server database roles (msdb or SSISDB) |

- Password levels use AES-256; **SSIS 2016 used Triple DES (192-bit)**: legacy packages saved by 2016 tooling carry 3DES-protected secrets until re-saved.
- User-key levels break when another account (SQL Agent proxy, build server) opens the package. Exporting a project from the catalog to `.ispac` switches it to `EncryptSensitiveWithUserKey`.
- **SSISDB catalog**: uses `ServerStorage` and encrypts package data and sensitive parameter values with a **database master key (DMK)** created with the catalog, protected by the catalog password and optionally the service master key. `ENCRYPTION_ALGORITHM` default `AES_256`; also allows `AES_192`, `AES_128` and legacy `DESX`, `TRIPLE_DES_3KEY`, `TRIPLE_DES`, `DES`. Changing it re-encrypts everything and needs single-user mode (`catalog.configure_catalog`).
- Back up the DMK (`BACKUP MASTER KEY ... ENCRYPTION BY PASSWORD`); without it a restored or failed-over SSISDB cannot decrypt. For Always On, add SSISDB with a full database and log backup and enable SSIS Support for Always On.
- No RSA wrap is documented for packages or SSISDB on the pages read. Staging data (raw files, flat-file outputs, `BufferTempStoragePath` spill) is plaintext on disk: protect with BitLocker or equivalent.

## Transport encryption

- Connection managers (OLE DB, ADO.NET, ODBC, flat-file shares) negotiate TLS through their drivers; on Windows, Microsoft drivers use Schannel. Set `Encrypt=Strict` (TDS 8.0, TLS 1.3) for SQL Server 2022+ targets; see the `sql-server` skill.
- Java-based components (Parquet/ORC via a JRE) use the JRE's JSSE, not Schannel.
- Azure-SSIS IR: connections to Azure services follow the Azure endpoints' TLS; see the `adf` skill.

## Post-quantum status

- No SSIS PQC statement on the pages read (fetched 2026-12-05).
- Schannel hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are **off by default**; both the SSIS host and the target must enable them. See the os plugin's `windows-server` skill.
- Package and catalog encryption is symmetric (AES/DPAPI) and not Shor-exposed; the real risks are legacy 3DES/DES choices and harvested bulk data flows.

## Actions

1. Confirm `ENCRYPTION_ALGORITHM` is `AES_256` in every SSISDB (`SELECT * FROM catalog.catalog_properties`); re-key any DES/3DES catalog.
2. Back up each SSISDB master key with a password and store it apart from database backups.
3. Deploy to SSISDB (`ServerStorage`) or use `DontSaveSensitive` with environment variables; re-save legacy 2016-era password-protected packages.
4. Use `Encrypt=Strict` on SQL Server connections and require TLS on every other connection manager.
5. Encrypt staging disks and `BufferTempStoragePath`; after patching, pilot a hybrid Schannel group on SSIS hosts and targets.

## Verification gaps

- DMK algorithm, whether TLS 1.3 is used by each connection-manager driver, and Azure-SSIS IR at-rest keys were not stated on the pages read 2026-12-05.

## Sources

- https://learn.microsoft.com/en-us/sql/integration-services/security/access-control-for-sensitive-data-in-packages?view=sql-server-ver17 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/sql/integration-services/catalog/ssis-catalog?view=sql-server-ver17 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (round-verified 2026-12-05)
- https://learn.microsoft.com/en-us/dotnet/api/microsoft.sqlserver.dts.runtime.dtsprotectionlevel?view=sqlserver-2019 (located via search 2026-12-05, not fetched)

# MISP Encryption and Post-Quantum Status

> Baseline from vendor documentation checked 2026-12-05. Documentation baseline, not a runtime audit: verify against your MISP version and OS. MISP is self-hosted open source (MISP project, co-maintained by CIRCL); its encryption is mostly inherited from the stack you deploy it on.

## Storage encryption

- **No built-in at-rest encryption of the data store** is described in the MISP pages read. Events and attributes live in MySQL/MariaDB, cache and job queues in Redis, and attachments/malware samples on the filesystem (see `architecture.md`). Encrypt with volume encryption (LUKS/dm-crypt, cloud disk encryption) or the database's own TDE (`database:mysql`, `database:mariadb` skills).
- **Secrets in settings:** MISP has a `Security.encryption_key` setting used to encrypt sensitive settings stored in the database (source: `app/Model/Server.php` in github.com/MISP/MISP; key of at least 32 characters; empty means stored unencrypted; algorithm not confirmed). Keep it out of images and version control.
- **Attachments and malware samples** on the filesystem are not described as encrypted at rest; treat the files directory as sensitive.
- **Redis** is unencrypted in memory and on disk (RDB/AOF); bind it to localhost or require TLS (`database:redis` skill).
- **GnuPG/S-MIME keys** for alert email sit on the MISP host; protect the GPG homedir.

## Transport encryption

- **UI, REST API and inbound sync:** HTTPS terminated by Apache/nginx using the system OpenSSL. TLS versions and ciphers are whatever you configure; MISP sets no TLS policy itself.
- **Outbound sync, feeds and misp-modules lookups:** PHP/cURL with the system OpenSSL [UNVERIFIED: per-sync-server certificate options not confirmed in vendor docs].
- **Internal links:** MySQL, Redis and the misp-modules service are plaintext unless you enable TLS or keep them on localhost.
- **PyMISP:** keep `ssl=True` (certificate verification); never disable it in production.

## Post-quantum status

- No MISP PQC statement found [UNVERIFIED: absence only, as of 2026-12-05]. PQ key exchange depends on the OS OpenSSL (3.5+ for `X25519MLKEM768`) on both ends of each sync link.
- GnuPG/S-MIME email encryption and signing remain classical. Details: SKILL.md PQC section.

## Actions

1. Encrypt the volumes holding MySQL/MariaDB, Redis persistence and `app/files`; encrypt backups.
2. Terminate HTTPS with TLS 1.2+ (1.3 preferred) on an OS shipping OpenSSL 3.5+.
3. Keep MySQL, Redis and misp-modules on localhost or a TLS-protected private network.
4. Enable certificate validation on every sync server and feed; never set self-signed exceptions permanently.
5. Set and protect `Security.encryption_key` before storing sync auth keys.

## Verification gaps

- MISP documentation on at-rest encryption, the algorithm behind `Security.encryption_key`, and recommended TLS settings: not located in vendor docs as of 2026-12-05 (fetch budget exhausted; the CIRCL source mirror returned an error).

## Sources

- https://www.misp-project.org/ (MISP project site; vendor domain, no encryption page located)
- https://github.com/MISP/MISP/wiki/Frequently-Asked-Questions (located via search 2026-12-05, not fetched)
- https://github.com/MISP/misp-modules (official MISP org; cited in SKILL.md)

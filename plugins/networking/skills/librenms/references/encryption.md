# LibreNMS Encryption and Post-Quantum Status

> Baseline from LibreNMS documentation located 2026-12-05 (pages identified by search; not fetched in this pass because the batch fetch budget was spent). Documentation baseline, not a runtime audit: verify on your install.

## Storage encryption

- Self-hosted PHP/Laravel app. Data at rest: MySQL/MariaDB (devices, SNMP secrets, hashed API tokens, users, alert config), RRD files, Redis (cache/locks), `.env`/`config.php`, and Oxidized config backups if integrated.
- SNMP credentials are stored as secrets, encrypted in the database with `APP_KEY` from `.env`. Back up `.env` (without the key, encrypted data is unrecoverable), use the identical key on all nodes, and protect it like the database itself.
- LibreNMS documents no encryption of the rest of the database or of RRD files [UNVERIFIED]; use volume encryption (LUKS, cloud disk encryption) and the database engine's own encryption (see the `mysql`/`mariadb` skills in the database plugin).
- Treat the DB, `.env` and Oxidized storage as secret stores: they hold every device credential.

## Transport encryption

- **Web UI and API:** served by nginx or Apache; HTTPS is configured by the operator (LibreNMS "SSL Configuration" page). TLS version and key exchange come from the web server's OpenSSL.
- **Device polling:** SNMP v1/v2c (cleartext) or SNMPv3 USM (authPriv: HMAC auth + AES/DES privacy, symmetric). Use authPriv with SHA-2 and AES where devices support it.
- **Distributed pollers:** connect to the central MySQL, Redis (or Redis Sentinel) and RRDCached. Keep these links on private networks or enable TLS on each service; LibreNMS-side TLS options for these links not confirmed [UNVERIFIED].
- **Oxidized:** SSH/Telnet to devices; SSH KEX set by the device and Ruby net-ssh. **Alert transports:** outbound HTTPS webhooks/APIs from PHP's TLS stack.

## Post-quantum status

- No PQC setting or statement in LibreNMS docs. Web/API PQ key exchange is possible only via the web server: OpenSSL 3.5+ offers `X25519MLKEM768` by default.
- SNMPv3 is symmetric (not HNDL exposed to Shor). Oxidized SSH PQ depends on net-ssh [UNVERIFIED net-ssh ML-KEM support].

## Actions

1. Serve the UI/API over HTTPS only, on a web server built with OpenSSL 3.5+ (see the `nginx` skill), and redirect HTTP.
2. Move every device to SNMPv3 authPriv; retire v1/v2c on untrusted paths.
3. Keep distributed-poller links to MySQL/Redis/RRDCached on a private network or TLS.
4. Encrypt the volumes holding MySQL, RRD and Oxidized data; restrict `.env` and `config.php`.

## Verification gaps

- Pages below were located but not fetched in this pass: exact HTTPS config, TLS options for MySQL/Redis in distributed polling, and at-rest encryption beyond stored secrets are not confirmed from docs.

## Sources

- https://github.com/librenms/librenms/blob/master/doc/Support/Configuration.md and doc/Installation/Install-LibreNMS.md (secrets and APP_KEY; checked 2026-12-25)
- https://docs.librenms.org/Support/SSL-Configuration/ (located via search 2026-12-05, not fetched)
- https://docs.librenms.org/Installation/Install-LibreNMS/ (located via search 2026-12-05, not fetched)
- https://docs.librenms.org/Extensions/Distributed-Poller/ (located via search 2026-12-05, not fetched)
- https://docs.librenms.org/Extensions/Redis-Sentinel/ (located via search 2026-12-05, not fetched)
- https://docs.librenms.org/Support/SNMP-Configuration-Examples/ (located via search 2026-12-05, not fetched)
- https://github.com/librenms/librenms

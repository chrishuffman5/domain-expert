# Zabbix Encryption and Post-Quantum Status

> Baseline from vendor documentation (Zabbix 8.0 "current") fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version and its crypto library.

## Storage encryption

- Built-in encryption of the Zabbix database (history, trends, config) is not described on the page read. Encrypt the PostgreSQL/MySQL volume or use the database's own at-rest encryption.
- Zabbix documents that certificate private keys are stored in plain-text files and **PSKs are stored in the database in plain text**. Restrict file permissions and database access accordingly.
- Secrets: Zabbix documents external secret storage in HashiCorp Vault or CyberArk ("Storage of secrets" pages, located via search, not fetched; which secrets are supported per version is not verified here).

## Transport encryption

- Components: server, proxy, agent, agent 2, web service, `zabbix_sender`, `zabbix_get`. Encryption also applies to the database connection and to the frontend-to-server link.
- **Default is unencrypted.** Set `TLSConnect`/`TLSAccept` to `cert` or `psk` per component and per host/proxy.
- Protocols: TLS 1.2 and 1.3 "depending on the crypto library". Libraries: GnuTLS 3.1.18+, OpenSSL 1.0.1 to 3.5.x, LibreSSL (2.7.4/2.8.2 tested; certificates only, no PSK). Agent 2 is Go and uses Go `crypto/tls` [UNVERIFIED: not stated on the page read].
- Modes: RSA certificates, or PSK. PSK suites with forward secrecy need GnuTLS or OpenSSL 1.1.0+.
- Frontend: built-in encryption does not cover browser-to-web-server traffic. Configure HTTPS on the web server.

## Post-quantum status

- No Zabbix PQC statement. Server/proxy/agent TLS follows the linked OpenSSL/GnuTLS; OpenSSL 3.5.x is listed as supported, and OpenSSL 3.5 offers `X25519MLKEM768` by default, but whether Zabbix overrides TLS 1.3 groups is not stated [UNVERIFIED for Zabbix builds].
- PSK mode with a random high-entropy key resists harvesting as long as the PSK stays secret.

## Actions

1. Enable `cert` or `psk` on every server-proxy and server/proxy-agent link; never leave WAN links unencrypted.
2. Check the linked library on server, proxies and agents (`ldd $(command -v zabbix_server) | grep -Ei 'ssl|gnutls'`).
3. Encrypt the database connection and the database volume; lock down PSK rows and key files.
4. Move secrets to HashiCorp Vault or CyberArk where your version supports it.
5. Serve the frontend over HTTPS.

## Verification gaps

- Agent 2 TLS library and Go version; TLS 1.3 group configuration; DB-connection TLS options: not fetched (2026-12-05).

## Sources

- https://www.zabbix.com/documentation/current/en/manual/encryption (fetched 2026-12-05)
- https://www.zabbix.com/documentation/current/en/manual/security/using_pre_shared_keys (located via search 2026-12-05, not fetched)
- https://www.zabbix.com/documentation/current/en/manual/config/secrets (located via search 2026-12-05; fetch failed)

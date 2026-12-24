# Nagios Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the NRPE/NCPA versions and host OpenSSL in use.

Read this for: what Nagios stores and how to protect it, NRPE TLS settings and insecure defaults, NCPA/web UI TLS, PQ status (inherited from host OpenSSL), actions.

## Storage encryption

- **Nagios Core/XI have no built-in at-rest encryption** documented on the pages read. Configs (`resource.cfg` `$USERn$` macros with passwords, `nrpe.cfg`, XI's database), status/retention files, performance data and logs sit in plaintext on disk.
- Protect them with OS controls: file permissions on `resource.cfg` and NRPE/NCPA configs, and full-disk/LUKS encryption on the Nagios server (see the os plugin's Linux skills).
- XI's MySQL/MariaDB backend inherits that database's at-rest options (see the database plugin).

## Transport encryption

- **NRPE (5666)** uses the host's OpenSSL. Insecure defaults in `nrpe.cfg`:
  - `ssl_use_adh` (deprecated) defaults to `1`: anonymous Diffie-Hellman allowed for old `check_nrpe` clients. Set `0`.
  - `ssl_version` defaults to `TLSv1+` (TLS 1.0 and up). Set `TLSv1.2+`.
  - `ssl_cipher_list` defaults to `ALL:!MD5:@STRENGTH`; the README suggests `ALL:!aNULL:!eNULL:!SSLv2:!LOW:!EXP:!RC4:!MD5:@STRENGTH`.
  - `ssl_client_certs` defaults to `0`; set `2` to require client certs signed by `ssl_cacert_file`.
  - Certificates: `ssl_cert_file`, `ssl_privatekey_file`, `ssl_cacert_file` (no defaults).
- **check_nrpe** side: `-C` client cert, `-K` key, `-A` CA file, `-S` SSL version, `-L` cipher list.
- TLS 1.3 is not listed in the NRPE SSL README (highest listed `TLSv1.2`); whether `TLSv1.3` is an accepted `ssl_version` value is not stated.
- **NCPA (5693)** serves HTTPS with its own certificate; TLS settings not re-checked this round [UNVERIFIED].
- **Web UI (Core/XI)** is served by Apache httpd: TLS is httpd/mod_ssl configuration (see the `apache` skill if present).
- **NSCA/passive checks:** encryption is NSCA's own configuration; not re-checked [UNVERIFIED].

## Post-quantum status

- No Nagios Enterprises PQC statement found.
- NRPE and Apache inherit the host OpenSSL (NCPA's TLS library not verified [UNVERIFIED]): 3.5+ offers hybrid `X25519MLKEM768` by default in TLS 1.3. NRPE only gets TLS 1.3 if its `ssl_version` setting allows it, which the README does not confirm.
- An old agent or server OpenSSL keeps that check link classical.

## Actions

1. Disable ADH (`ssl_use_adh=0`), configure certificates on every NRPE agent and set `ssl_client_certs=2`.
2. Raise `ssl_version` to `TLSv1.2+` and harden `ssl_cipher_list`.
3. Lock down and encrypt the disks holding `resource.cfg`, NRPE/NCPA configs and the XI database.
4. Check `openssl version` on the Nagios server and agents; plan OpenSSL 3.5+ hosts for PQ.
5. Verify the web UI and NCPA with `openssl s_client -connect <host>:<port> -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- NRPE TLS 1.3 support, NCPA TLS defaults, XI at-rest options: not stated on the pages read as of 2026-12-05.

## Sources

- https://github.com/NagiosEnterprises/nrpe/blob/master/README.SSL.md (fetched 2026-12-05)
- https://github.com/NagiosEnterprises/nrpe/blob/master/sample-config/nrpe.cfg.in (located via search 2026-12-05, not fetched)
- https://assets.nagios.com/downloads/nagiosxi/docs/Nagios-XI-Redundancy-And-Security-Planning.pdf (located via search 2026-12-05, not fetched)

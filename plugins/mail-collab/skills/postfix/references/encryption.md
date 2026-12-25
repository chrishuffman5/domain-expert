# Postfix Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 and updated 2026-12-25 from postconf(5) and the release notes in the Postfix 3.10.6 and 3.11.7 source packages. Documentation baseline, not a runtime audit: verify with `postconf -d` / `postconf -n` on the running host.

## Storage encryption

- Postfix has no at-rest encryption feature in this skill's documentation: queue files (`$queue_directory`: incoming, active, deferred, hold), lookup tables, TLS session caches and logs are plain files protected by Unix permissions and privilege separation. Encrypt the volume holding the queue and mail logs, and backups.
- Private keys (`smtpd_tls_chain_files` / `smtpd_tls_key_file`) and SASL client passwords (`smtp_sasl_password_maps`) are local files: root-only permissions, never world-readable.
- Delivered mail at rest belongs to the mailbox store (Dovecot etc.), not Postfix.
- Message-level confidentiality (S/MIME, PGP) is a client concern; Postfix relays it unchanged.

## Transport encryption

- **TLS library**: OpenSSL, linked at build time (`ldd "$(postconf -h daemon_directory)/smtpd"`). TLS versions, groups and the PQ capability come from that OpenSSL and, on RHEL-family hosts, the system crypto policy.
- **Inbound** (`smtpd_tls_*`): `smtpd_tls_security_level = may` (opportunistic) is the norm on port 25; `encrypt` is required on submission (587/465) with `smtpd_tls_auth_only = yes` so SASL never runs in clear.
- **Outbound** (`smtp_tls_*`): `may` is opportunistic and strippable; `encrypt` for relayhosts; `dane` / `dane-only` for DNSSEC destinations; MTA-STS via a policy service in `smtp_tls_policy_maps`.
- **Protocols**: the Postfix default lower bound is TLS 1.0 (`>=TLSv1`, since 3.6). This skill's baseline sets `>=TLSv1.2` (`smtpd_tls_protocols`, `smtp_tls_protocols`, `*_mandatory_protocols`), leaving TLS 1.2 and 1.3; `*_mandatory_ciphers = high`.
- **Known insecure defaults**: opportunistic TLS (`may`) silently falls back to plaintext. `smtp_tls_security_level` is empty (no outbound TLS) by default through 3.10; 3.11 defaults to `may` when `compatibility_level` is 3.11 or higher.
- **REQUIRETLS** (RFC 8689): Postfix 3.11+.
- **TLSRPT**: a DNS record brings you reports about your own domain. Postfix 3.10+ with `smtp_tlsrpt_enable = yes` and libtlsrpt sends reports to other domains.
- LMTP to Dovecot and internal relays use `lmtp_tls_*` / `smtp_tls_*`; encrypt them if they cross untrusted networks.

## Post-quantum status

- Hybrid `X25519MLKEM768` needs OpenSSL 3.5+ and a Postfix group list that includes it. Postfix 3.11 defaults to `?X25519MLKEM768:DEFAULT` there. Postfix 3.10 and earlier default to `X25519 X448 prime256v1 secp384r1 secp521r1`, which is classical only and overrides OpenSSL's own default.
- Details, distro matrix and verification: `pqc-security.md`.

## Actions

1. Check the linked OpenSSL; upgrade the OS or rebuild for OpenSSL 3.5+.
2. Enforce TLS where you can: `dane` for DNSSEC destinations, MTA-STS, `encrypt` for relayhosts and submission.
3. On 3.10 and earlier with OpenSSL 3.5+, set `tls_eecdh_auto_curves` and `tls_ffdhe_auto_groups` to empty; on 3.11 remove any override.
4. Volume-encrypt the queue directory, logs and backups; lock down key and SASL password files.
5. Publish a TLSRPT record, enable sending where the build supports it (3.10+), and `*_tls_loglevel = 1`.

## Verification gaps

- RHEL, SLES and Debian builds may patch or preset these parameters: check `postconf -d` and `postconf -n` on the host.

## Sources

- https://www.postfix.org/postconf.5.html (TLS entries read 2026-12-25 from the same manual in the 3.11.7 source package)
- https://www.postfix.org/announcements/postfix-3.11.0.html (fetched 2026-12-25)
- https://www.postfix.org/TLSRPT_README.html (read 2026-12-25 from the 3.11.7 source package)
- https://www.postfix.org/TLS_README.html (not fetched; vendor TLS guide to read next)
- https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04 by an earlier agent)

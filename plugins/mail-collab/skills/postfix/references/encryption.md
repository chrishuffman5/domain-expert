# Postfix Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (partial: the postconf(5) TLS entries were beyond the portion read) plus this skill's existing TLS guidance. Documentation baseline, not a runtime audit: verify with `postconf -d` / `postconf -n` on the running host.

## Storage encryption

- Postfix has no at-rest encryption feature in this skill's documentation: queue files (`$queue_directory`: incoming, active, deferred, hold), lookup tables, TLS session caches and logs are plain files protected by Unix permissions and privilege separation. Encrypt the volume holding the queue and mail logs, and backups.
- Private keys (`smtpd_tls_chain_files` / `smtpd_tls_key_file`) and SASL client passwords (`smtp_sasl_password_maps`) are local files: root-only permissions, never world-readable.
- Delivered mail at rest belongs to the mailbox store (Dovecot etc.), not Postfix.
- Message-level confidentiality (S/MIME, PGP) is a client concern; Postfix relays it unchanged.

## Transport encryption

- **TLS library**: OpenSSL, linked at build time (`ldd "$(postconf -h daemon_directory)/smtpd"`). TLS versions, groups and the PQ capability come from that OpenSSL and, on RHEL-family hosts, the system crypto policy.
- **Inbound** (`smtpd_tls_*`): `smtpd_tls_security_level = may` (opportunistic) is the norm on port 25; `encrypt` is required on submission (587/465) with `smtpd_tls_auth_only = yes` so SASL never runs in clear.
- **Outbound** (`smtp_tls_*`): `may` is opportunistic and strippable; `encrypt` for relayhosts; `dane` / `dane-only` for DNSSEC destinations; MTA-STS via a policy service in `smtp_tls_policy_maps`.
- **Protocols**: this skill's baseline excludes SSLv2/SSLv3/TLSv1/TLSv1.1 (`smtpd_tls_protocols`, `smtp_tls_protocols`, `*_mandatory_protocols`), leaving TLS 1.2 and 1.3; `*_mandatory_ciphers = high`.
- **Known insecure defaults**: opportunistic TLS (`may`) silently falls back to plaintext; check `postconf -d smtp_tls_security_level` on your build.
- **TLSRPT** (Postfix 3.10) reports TLS failures for your domain.
- LMTP to Dovecot and internal relays use `lmtp_tls_*` / `smtp_tls_*`; encrypt them if they cross untrusted networks.

## Post-quantum status

- Postfix has no PQC feature; with OpenSSL 3.5+ (default groups include `X25519MLKEM768`) STARTTLS on TLS 1.3 goes hybrid when the peer supports it. A classical-only Postfix group list (`tls_eecdh_auto_curves` [UNVERIFIED name/defaults]) can remove it.
- Details, distro matrix and verification: `pqc-security.md`.

## Actions

1. Check the linked OpenSSL; upgrade the OS or rebuild for OpenSSL 3.5+.
2. Enforce TLS where you can: `dane` for DNSSEC destinations, MTA-STS, `encrypt` for relayhosts and submission.
3. Inspect `postconf -n | grep -E 'eecdh|ffdhe|curve|group'` and remove classical-only group overrides.
4. Volume-encrypt the queue directory, logs and backups; lock down key and SASL password files.
5. Enable TLSRPT reporting (3.10) and `*_tls_loglevel = 1`.

## Verification gaps

- `tls_eecdh_auto_curves` / `tls_ffdhe_auto_groups` names, defaults and whether they accept hybrid group names: not confirmed on postfix.org as of 2026-12-05 (postconf(5) fetch did not reach the TLS entries).
- Postfix TLS version defaults per release: not confirmed on postfix.org in this pass.
- No Postfix PQC statement checked.

## Sources

- https://www.postfix.org/postconf.5.html (fetched 2026-12-05; TLS parameter entries not reached)
- https://www.postfix.org/TLS_README.html (not fetched; vendor TLS guide to read next)
- https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04 by an earlier agent)

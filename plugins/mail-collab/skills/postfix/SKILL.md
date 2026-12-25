---
name: postfix
description: "Expert skill for Postfix MTA 3.8 through 3.11. Covers main.cf/master.cf configuration, TLS (STARTTLS, DANE, MTA-STS), SASL authentication, virtual domains, milter integration (OpenDKIM, OpenDMARC, Rspamd), postscreen, queue management, access controls, rate limiting, and Dovecot integration. WHEN: \"Postfix\", \"postfix\", \"main.cf\", \"master.cf\", \"postconf\", \"postqueue\", \"postsuper\", \"smtpd\", \"SMTP relay\", \"milter\", \"OpenDKIM\", \"OpenDMARC\", \"postscreen\", \"Dovecot\", \"SASL\", \"virtual mailbox\", \"transport map\", \"mail queue\", \"Rspamd\", \"SpamAssassin\", \"ClamAV milter\", \"DANE\", \"smtp_tls\", \"smtpd_tls\". Do NOT use for general Linux OS administration (systemd, package management, kernel/firewall tuning) unrelated to mail — that's the `rhel`/`ubuntu`/`debian` skill in the `os` plugin."
license: MIT
---

# Postfix MTA

This skill covers the supported Postfix releases, 3.8 through 3.11 (3.11 is the current stable series; 3.7 and earlier are out of support). Postfix is a modular, privilege-separated mail transfer agent for Unix/Linux systems. It handles SMTP receiving, message routing, queue management, and delivery. Read the reference files below for configuration, TLS, authentication, anti-spam integration, virtual domains, and operational detail.

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for daemon model, mail flow, queue internals, milter interface, virtual domains
   - **Best practices** -- Load `references/best-practices.md` for TLS hardening, SASL setup, anti-spam pipeline, performance tuning, Dovecot integration
   - **Troubleshooting** -- Load `references/diagnostics.md` for queue issues, TLS errors, relay problems, milter failures, delivery failures
   - **Email security (SPF/DKIM/DMARC)** -- Use the `email-security` skill (`security` plugin) for authentication standards

2. **Identify version** -- Check `postconf mail_version`. Check the patch level too: most distros ship an older series, and the 2026 patch releases fixed policy-bypass, denial-of-service and memory-corruption bugs in every series. See Version Differences below.

3. **Load context** -- Read the relevant reference file before answering.

4. **Analyze** -- Apply Postfix-specific reasoning: restriction list evaluation order (left-to-right, first match wins), domain class hierarchy (local > virtual alias > virtual mailbox > relay), chroot behavior, milter pipeline order.

5. **Recommend** -- Provide concrete `main.cf`/`master.cf` configuration snippets and shell commands. Always qualify trade-offs.

6. **Verify** -- Suggest validation steps: `postconf -n`, `postfix check`, `postqueue -p`, `openssl s_client`, DNS lookups for SPF/DKIM/DMARC.

## Core Architecture

### Daemon Model

Postfix uses small, privilege-separated processes launched by a master daemon:

| Daemon | Role |
|--------|------|
| `master(8)` | Supervisor: starts all services, enforces process limits |
| `smtpd(8)` | Receives inbound SMTP connections |
| `qmgr(8)` | Queue manager: scheduling, concurrency, retry backoff |
| `smtp(8)` | Outbound SMTP delivery |
| `local(8)` | Local UNIX mailbox delivery |
| `virtual(8)` | Virtual mailbox delivery (multi-domain) |
| `lmtp(8)` | LMTP delivery (Dovecot, Cyrus) |
| `cleanup(8)` | Header rewriting, content inspection |
| `postscreen(8)` | Pre-SMTP zombie/spambot blocking |
| `anvil(8)` | Connection and rate limiting |
| `tlsmgr(8)` | TLS session cache and PRNG |

### Mail Flow

```
Inbound:  smtpd --> cleanup --> incoming queue --> qmgr --> delivery agent
Outbound: pickup/sendmail --> cleanup --> incoming queue --> qmgr --> smtp
```

### Configuration Files

**`main.cf`** -- Primary configuration. Key identity parameters:

Never put a `#` comment after a value: Postfix reads it as part of the value. Comments go on their own line.

```ini
myhostname = mail.example.com
mydomain = example.com
myorigin = $mydomain
mydestination = $myhostname, localhost.$mydomain, localhost
mynetworks = 127.0.0.0/8, 192.168.1.0/24
inet_interfaces = all
inet_protocols = ipv4, ipv6
```

**`master.cf`** -- Service definitions. Each line defines a daemon with type, privileges, chroot, and process limits.

```ini
# service  type  private  unpriv  chroot  wakeup  maxproc  command
smtp       inet  n        -       y       -       -        smtpd
submission inet  n        -       y       -       -        smtpd
  -o smtpd_tls_security_level=encrypt
  -o smtpd_sasl_auth_enable=yes
  -o smtpd_relay_restrictions=permit_sasl_authenticated,reject
```

### Checking Configuration

```bash
postconf myhostname mydomain mydestination mynetworks  # show specific params
postconf -n                                             # show non-default only
postconf -d smtp_tls_security_level                    # show compiled default
postconf -e 'myhostname = mail.new.com'                # edit in-place
postconf -m                                             # list lookup table types
postfix check                                           # validate config
```

## Key Operations

### Queue Management

```bash
mailq                        # list queued messages
postqueue -p                 # same as mailq
postqueue -f                 # flush (retry all deferred)
postqueue -i 3C9A12345       # retry specific message
postsuper -d 3C9A12345       # delete specific message
postsuper -d ALL deferred    # delete all deferred
postsuper -h 3C9A12345       # hold a message
postsuper -H 3C9A12345       # release held message
postcat -qv 3C9A12345        # view queued message with headers
```

### Service Control

```bash
postfix start       # start
postfix stop        # graceful stop
postfix reload      # re-read main.cf/master.cf
postfix status      # running status
postfix check       # validate config and permissions
```

### Virtual Domains

```ini
# main.cf -- virtual mailbox domains
virtual_mailbox_domains = example.com, example.net
virtual_mailbox_base = /var/mail/vhosts
virtual_mailbox_maps = lmdb:/etc/postfix/vmailbox
virtual_uid_maps = static:5000
virtual_gid_maps = static:5000
```

**Critical rule:** Never list the same domain in both `mydestination` and `virtual_mailbox_domains`.

### SASL Authentication (Dovecot)

```ini
# main.cf
smtpd_sasl_type = dovecot
smtpd_sasl_path = private/auth
smtpd_sasl_auth_enable = yes
smtpd_sasl_security_options = noanonymous
# require TLS before AUTH
smtpd_tls_auth_only = yes
```

### Relay Configuration

```ini
# Smart host relay
relayhost = [smtp.provider.com]:587
smtp_sasl_auth_enable = yes
smtp_sasl_password_maps = lmdb:/etc/postfix/sasl_passwd
smtp_sasl_security_options = noanonymous
smtp_tls_security_level = encrypt
```

### Access Restrictions

```ini
# Prevent open relay (mandatory)
smtpd_relay_restrictions =
    permit_mynetworks,
    permit_sasl_authenticated,
    reject_unauth_destination

# Anti-spam restrictions
smtpd_recipient_restrictions =
    permit_mynetworks,
    permit_sasl_authenticated,
    reject_unauth_destination,
    reject_rbl_client zen.spamhaus.org,
    reject_non_fqdn_helo_hostname,
    reject_unknown_sender_domain
```

### Milter Integration

```ini
# main.cf -- milter pipeline
milter_default_action = accept
milter_protocol = 6
smtpd_milters = inet:127.0.0.1:8891, inet:127.0.0.1:8893, inet:127.0.0.1:11332
non_smtpd_milters = inet:127.0.0.1:8891
# 8891 = OpenDKIM, 8893 = OpenDMARC, 11332 = Rspamd
```

## Official Vendor Sources
Cite and fetch only these domains for Postfix; anything else needs owner vetting. TLS is inherited from OpenSSL (runtime vendor).
- Vendor: Postfix project (Wietse Venema); runtime: OpenSSL
- Domains: `www.postfix.org`, `openssl-library.org`
- Key pages: https://www.postfix.org/announcements.html, https://www.postfix.org/TLS_README.html, https://www.postfix.org/postconf.5.html, https://www.postfix.org/DEPRECATION_README.html, https://www.postfix.org/NON_BERKELEYDB_README.html, https://openssl-library.org/news/openssl-3.5-notes

## Post-Quantum Cryptography (PQC)

As of 2026-12, hybrid `X25519MLKEM768` on STARTTLS (TLS 1.3) needs OpenSSL 3.5+ **and** the right Postfix group setting. Postfix 3.11 enables the hybrid by default. Postfix 3.10 and earlier have a classical-only default, so an unmodified 3.10 stays classical even on OpenSSL 3.5 (Ubuntu 26.04 ships Postfix 3.10.6 with OpenSSL 3.5.5). PQC certificates and PQ DKIM are not deployable.

- Always check both: `postconf mail_version tls_eecdh_auto_curves` and the linked OpenSSL (`ldd $(postconf -h daemon_directory)/smtpd | grep ssl`). On OpenSSL 3.0.x the fix is an OS upgrade or rebuild, not main.cf.
- On 3.11, leave `tls_eecdh_auto_curves` unset. On 3.8.8+, 3.9.2+ and 3.10, set `tls_eecdh_auto_curves` and `tls_ffdhe_auto_groups` both to empty so OpenSSL 3.5 chooses the groups. Never pin a classical-only list.
- Always keep TLS 1.3 allowed and DANE/MTA-STS enforcing: port 25 is the harvest-now-decrypt-later surface. Keep DKIM RSA-2048+.
- Verify: `openssl s_client -starttls smtp -connect mx.example.com:25 -groups X25519MLKEM768 -tls1_3 -brief`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, distro matrix, group-parameter checks, verification and interim hardening.

## Version Differences

| Feature | Postfix 3.9 | Postfix 3.10 | Postfix 3.11 |
|---|---|---|---|
| Latest patch level (2026-12) | 3.9.16 | 3.10.15 | 3.11.8 |
| MongoDB lookup tables | New | Yes | Yes |
| `smtpd_forbid_unauth_pipelining = yes`, `smtpd_forbid_bare_newline = normalize` (SMTP smuggling defense) | Default | Default | Default |
| TLSRPT (RFC 8460), if built with libtlsrpt | No | New | Yes |
| REQUIRETLS (RFC 8689) | No | No | New |
| `milter_default_action` default | `tempfail` | `tempfail` | `shutdown` |
| `smtp_tls_security_level` default | empty (no TLS) | empty (no TLS) | `may`, only with `compatibility_level` 3.11+ |
| Hybrid ML-KEM offered by default (OpenSSL 3.5+) | No | No | Yes |
| Berkeley DB (`hash:`, `btree:`) migration tooling | No | No | `postfix non-bdb` |

- 3.8 is the oldest supported series (3.8.22). 3.5 to 3.7 received courtesy fixes in 2026 that omit the June 2026 and SMTP smuggling patches: upgrade, do not rely on them.
- Read `postfix check` and `postconf` warnings after an upgrade: 3.9 and 3.11 deprecate many old names (`smtp_use_tls`, `smtpd_enforce_tls`, `virtual_maps`, `postscreen_whitelist_interfaces`). Replacements are in DEPRECATION_README.
- Linux distros are dropping Berkeley DB. Use `lmdb:` (or `cdb:` for read-mostly tables) in every new configuration.

Sources: https://www.postfix.org/announcements/postfix-3.11.0.html, https://www.postfix.org/announcements/postfix-3.11.6.html (fetched 2026-12-25); https://www.postfix.org/announcements/postfix-3.11.8.html (release title only, page not readable 2026-12-25); release notes and postconf(5) in the 3.10.6 and 3.11.7 source packages.

## Cross-References

| Topic | Skill | When |
|---|---|---|
| Email security | `email-security` (`security` plugin) | SPF/DKIM/DMARC standards, record syntax |
| Exchange integration | `exchange` | Postfix as edge transport for Exchange |
| M365 relay | `m365` | Postfix relay to Exchange Online |
| Linux admin | `rhel` / `ubuntu` / `debian` (`os` plugin) | OS-level config, systemd, certbot |

## Reference Files

- `references/architecture.md` -- Daemon model, mail flow internals, queue system, milter interface, virtual domain classes, lookup tables, master.cf service definitions. **Load when:** architecture questions, daemon troubleshooting, virtual domain design.
- `references/best-practices.md` -- TLS configuration (server/client, DANE, MTA-STS), SASL setup, anti-spam pipeline (postscreen, OpenDKIM, OpenDMARC, Rspamd, ClamAV), performance tuning, Dovecot integration. **Load when:** security hardening, anti-spam setup, performance optimization.
- `references/diagnostics.md` -- Queue issues, TLS handshake failures, relay denied errors, milter failures, delivery failures, log analysis, common error messages. **Load when:** troubleshooting mail flow, diagnosing delivery problems, interpreting log entries.
- `references/encryption.md` -- Storage (queue, keys, SASL maps) and transport (smtpd/smtp TLS levels, DANE, MTA-STS, protocols) encryption baseline, PQ status, actions, sources. **Load when:** encryption or TLS posture review.
- `references/pqc-security.md` -- Post-quantum TLS for smtpd/smtp: quantum exposure inventory, OpenSSL 3.5 / distro matrix, group-parameter checks, `openssl s_client -starttls smtp` verification, interim hardening, DKIM/DANE notes. **Load when:** PQC, ML-KEM, quantum-safe mail transport questions.

## Diagnostic Scripts

Ready-made postconf/postqueue scripts (read-only) in `scripts/`.

- `scripts/01-queue-and-health.sh` -- Queue depth, deferred-reason histogram, service sanity
- `scripts/02-tls-and-auth-config.sh` -- Relay-restriction (open-relay) safety, TLS posture, milter chain

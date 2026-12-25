# Postfix: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-25 against Postfix source-package documentation and a local handshake test; other vendor facts 2026-12-04. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Postfix does not implement cryptography itself. `smtpd` (inbound STARTTLS, submission, SMTPS) and `smtp`/`lmtp` (outbound STARTTLS, relayhost) call the **OpenSSL library Postfix is linked against**, and `tlsproxy` / `postscreen` use the same library. Whether a session gets hybrid ML-KEM is therefore decided by (1) the linked OpenSSL version, (2) the distro crypto policy, (3) Postfix's own group list, which overrides OpenSSL's default and is classical-only before 3.11, and (4) the peer MTA.

## Quantum exposure inventory

| Use | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| Inbound STARTTLS on port 25 (`smtpd_tls_*`) | TLS key exchange (ECDHE/FFDHE) | Harvest-now-decrypt-later (HNDL): SMTP is passively capturable between MTAs | **Urgent** |
| Outbound STARTTLS to MX hosts and relayhost (`smtp_tls_*`) | TLS key exchange | HNDL | **Urgent** |
| Submission 587 / SMTPS 465 with SASL AUTH | TLS key exchange protects credentials and message bodies | HNDL (credentials recorded now, recovered later) | High |
| Server certificate (RSA/ECDSA), DANE TLSA, MTA-STS | Signatures / authentication | Forgery later, not HNDL | Medium |
| Client certificates (`smtp_tls_cert_file`, `permit_tls_clientcerts`) | Signatures | Forgery later | Medium |
| DKIM signing via OpenDKIM/Rspamd milters | RSA / Ed25519 signatures | Forgery later; no PQ DKIM standard | Low now, plan |
| LMTP to Dovecot, `relayhost` over the internal network | TLS key exchange if TLS is used | HNDL if traffic crosses untrusted networks | Medium |

Key exchange is the part to fix now: a recorded STARTTLS session can be decrypted once a cryptographically relevant quantum computer exists. Signatures only become a problem after that point.

## Vendor PQC status

- **Postfix 3.11:** with OpenSSL 3.5+ the default is `tls_eecdh_auto_curves = ?X25519MLKEM768:DEFAULT`. The client advertises the hybrid group but sends its key share only after the server asks for it, which avoids an oversized first ClientHello that some SMTP servers mishandle. A server that accepts the classical key share at once therefore gives a classical session.
- **Postfix 3.10 and earlier:** the default is `X25519 X448 prime256v1 secp384r1 secp521r1`, with no hybrid group, even on OpenSSL 3.5. From 3.6.17, 3.7.13, 3.8.8, 3.9.2 and all of 3.10, emptying both group parameters hands group selection to OpenSSL.
- **Tested 2026-12-25** with Ubuntu 26.04 packages (Postfix 3.10.6, OpenSSL 3.5.5, `posttls-finger` against `openssl s_server`): default configuration negotiated `x25519`; both parameters empty negotiated `X25519MLKEM768`.
- **Inherited from OpenSSL 3.5+:** OpenSSL 3.5 (LTS) adds ML-KEM, ML-DSA and SLH-DSA and sends the hybrid group `X25519MLKEM768` by default in TLS 1.3. Postfix's own group list replaces that default (see Configuration). Source: OpenSSL 3.5 notes; `email-security` skill.
- **Distros that ship OpenSSL 3.5:** Debian 13, Ubuntu 26.04, RHEL 10.1+ (PQ in the DEFAULT crypto policy), SLES 16, Alpine 3.22. RHEL 9.7 has it opt-in via `update-crypto-policies --set DEFAULT:PQ`. Debian 12 and Ubuntu 22.04/24.04 ship OpenSSL 3.0.x and cannot negotiate ML-KEM. Sources: `debian`, `rhel`, `ubuntu` skills in the os plugin (earlier agents).
- **SMTP ecosystem:** SMTP has no PQC-specific standard; hop-by-hop STARTTLS becomes hybrid only when both MTAs' TLS libraries support it. Which large mail providers' MX hosts offer hybrid groups must be checked in each provider's own docs or by testing (below).
- **Certificates:** Public WebPKI allows no PQC TLS certificates yet (CA/B Forum), so keep RSA/ECDSA server certificates. DANE `3 1 1` records pin the key, so a future algorithm change is a TLSA rollover.
- **DKIM:** only IETF drafts for PQ DKIM exist; keep RSA-2048+ (optionally dual-sign with Ed25519). Source: `email-security` skill.
- **FIPS:** depends on the OpenSSL FIPS provider of your distro; no Postfix-specific FIPS claim [UNVERIFIED].

## Configuration

1. **Check the linked library first** (the Postfix version is not the deciding factor):

```bash
postconf mail_version
ldd "$(postconf -h daemon_directory)/smtpd" | grep -E 'libssl|libcrypto'
openssl version                                     # need >= 3.5.0
openssl list -kem-algorithms | grep -i mlkem         # ML-KEM present in the provider
update-crypto-policies --show 2>/dev/null            # RHEL family: DEFAULT (10.1+) or DEFAULT:PQ (9.7)
```

2. **Set the group list for your version.** `tls_eecdh_auto_curves` holds the curve and KEM list, `tls_ffdhe_auto_groups` the FFDHE groups. Check defaults and overrides:

```bash
postconf -d | grep -E 'eecdh|ffdhe|tls_.*curve|tls_.*group'   # compiled defaults
postconf -n | grep -E 'eecdh|ffdhe|tls_.*curve|tls_.*group'   # your overrides
```

- **3.11:** remove any override. The vendor strongly recommends the default.
- **3.10, 3.9.2+, 3.8.8+ on OpenSSL 3.5+:** empty both parameters:

```ini
# main.cf, Postfix 3.10 and earlier only
tls_eecdh_auto_curves =
tls_ffdhe_auto_groups =
```

This applies OpenSSL's own list (plus any system OpenSSL configuration), which sends the ML-KEM key share in the first ClientHello. Run `postfix check` and `postfix reload`, verify (below), and watch the deferred queue for destinations that start to fail in the TLS handshake. Postfix skips group names its OpenSSL does not know, so an explicit list (`X25519MLKEM768 X25519 prime256v1 secp384r1`) also works, but it goes stale.

3. **Make TLS 1.3 reachable.** Hybrid groups exist only in TLS 1.3. The skill's baseline (`smtpd_tls_protocols = >=TLSv1.2`) already allows 1.3; never cap at TLS 1.2. Keep TLS 1.2 allowed on port 25 for interoperability; on submission (587/465) and internal relays you may require TLS 1.3 with `>=TLSv1.3` (syntax available from Postfix 3.6).

4. **Distro crypto policy:** on RHEL-family hosts the system crypto policy must allow the PQ groups (`DEFAULT:PQ` on 9.7), and the Postfix group list must include them as well. Verify the result; RHEL packaging was not tested here.

5. **Unchanged:** keep `smtp_tls_security_level = dane` (DNSSEC domains) or MTA-STS via `smtp_tls_policy_maps`, and `smtpd_tls_auth_only = yes`. Neither needs PQC certificates today.

## Verification

```bash
# Inbound: does our MX accept the hybrid group?
openssl s_client -starttls smtp -connect mail.example.com:25 \
  -groups X25519MLKEM768 -tls1_3 -brief </dev/null 2>&1 | grep -iE 'group|Protocol'
# OpenSSL 3.5 prints a line naming the negotiated group, e.g. X25519MLKEM768

# Outbound: what does a remote MX negotiate with us? (posttls-finger uses Postfix's TLS stack)
posttls-finger -c gmail.com        # -c: skip SMTP chat log; prints the TLS session summary

# Logs with smtpd_tls_loglevel = 1 / smtp_tls_loglevel = 1
grep -E 'TLS connection established' /var/log/maillog | tail
```

Postfix's "TLS connection established" log line includes the key exchange, for example `key-exchange X25519MLKEM768` or `key-exchange x25519` (seen with 3.10.6 and OpenSSL 3.5.5). A failed handshake only when `-groups X25519MLKEM768` is forced means the server lacks the group, not that TLS is broken.

Large ClientHello: the ML-KEM key share makes the ClientHello larger than one packet; buggy middleboxes on port 25 paths can drop it. If outbound delivery to one destination starts failing after an OpenSSL 3.5 upgrade, test with and without `-groups X25519MLKEM768` before rolling back.

## Interim hardening (hosts still on OpenSSL 3.0.x)

- Upgrade the OS (Debian 13, Ubuntu 26.04, RHEL 10.1+, SLES 16) or rebuild Postfix against OpenSSL 3.5, then set the group list for your Postfix version (Configuration, step 2). Neither step is enough alone before 3.11.
- Enforce TLS so it cannot be stripped: DANE (`smtp_tls_security_level = dane`) or MTA-STS; publish a TLSRPT record to see failures on your inbound mail.
- Prefer TLS 1.3 and AEAD ciphers; keep `smtpd_tls_mandatory_ciphers = high`.
- Route sensitive outbound mail through a smart host that you have verified negotiates `X25519MLKEM768`.
- Keep DKIM keys RSA-2048+ and rotate selectors; publish DANE TLSA `3 1 1` with a planned rollover process.
- Inventory: record per-host OpenSSL version and the groups negotiated with your top 20 destination domains.

## Gaps and roadmap

- Which server implementations request the hybrid key share from a Postfix 3.11 client was not surveyed.
- PQ DKIM is draft-only; PQC S/MIME (RFC 9936 ML-KEM in CMS) is a client concern, not Postfix's.
- PQC server certificates for SMTP are blocked on WebPKI policy; DANE-EE could technically carry other keys, but peer support is unknown [UNVERIFIED].

## Sources

- https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04 by an earlier agent, search listing only)
- https://datatracker.ietf.org/doc/rfc9936/history/ (RFC 9936 ML-KEM in CMS; located via search 2026-12-04 by an earlier agent, not fetched)
- https://datatracker.ietf.org/doc/draft-buck-dkim-pq-dkim1/ (PQ DKIM draft; located via search 2026-12-04 by an earlier agent, not fetched)
- https://www.postfix.org/postconf.5.html (`tls_eecdh_auto_curves` entry read 2026-12-25 from the same manual in the 3.10.6 and 3.11.7 source packages)
- https://www.postfix.org/announcements/postfix-3.11.0.html (fetched 2026-12-25)
- https://www.rfc-editor.org/rfc/rfc10024 (IETF PQ/T hybrid key agreement for TLS 1.3; located 2026-12-04 by an earlier agent)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203 ML-KEM; not re-fetched)

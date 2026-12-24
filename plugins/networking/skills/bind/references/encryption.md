# BIND 9 Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running `named -V` build and its OpenSSL.

## Storage encryption

- BIND stores zone files, journals, `named.conf`, TSIG secrets, `rndc.key` and DNSSEC private keys as **plain files**. BIND itself encrypts none of them at rest; protection is file permissions plus disk/volume encryption on the host.
- **DNSSEC keys**: one `K<zone>+<alg>+<id>.key` / `.private` pair per key, plus a `.state` file under KASP (`dnssec-policy`). ISC tells you to protect them from unauthorized access and back them up in a safe location. Keep the key directory readable only by the `named` user.
- **HSM**: BIND reaches PKCS#11 libraries through OpenSSL. With OpenSSL 3+ use **pkcs11-provider** (support built in; do not pass `-E`); older builds use `engine_pkcs11`, which cannot generate new keys and so does not suit `dnssec-policy`.
- **TSIG / rndc secrets**: symmetric keys in `key { algorithm hmac-sha256; secret "..."; };` blocks. Store them in separate files included from `named.conf` with tight permissions; never in world-readable configs or version control.
- Default `dnssec-policy` uses a single combined signing key and NSEC (per the 9.20 ARM); the default algorithm is not stated on the DNSSEC chapter read.

## Transport encryption

- **Plain DNS (53/UDP+TCP)** is unencrypted. DNSSEC adds integrity only; TSIG adds authentication only.
- **DoT (853) and DoH (443)** server listeners from 9.18 via `tls` + `listen-on ... tls <name> [http <name>]`. The `tls` clause offers `protocols`, `ciphers`, `cipher-suites`, `dhparam-file`, `prefer-server-ciphers`, `session-tickets`, `cert-file`, `key-file`, `ca-file`, `remote-hostname`; **no key-exchange group option**.
- **XoT** (zone transfer over TLS): `primaries { ... tls <name>; }`; combine with TSIG.
- **Library**: TLS and DNSSEC crypto come from the linked OpenSSL; TLS version defaults and group order are OpenSSL's unless `protocols` or `openssl.cnf` override them.
- **rndc** control channel: HMAC-authenticated, not encrypted; bind it to localhost or a management network.

## Post-quantum status

- DoT/DoH/XoT inherit OpenSSL's group list: OpenSSL 3.5+ offers hybrid `X25519MLKEM768` by default; BIND has no knob (inferred from source, [UNVERIFIED] in `pqc-security.md` until tested).
- Stable 9.18/9.20 DNSSEC is classical only. 9.21.28 (development) adds ML-DSA-44 as DNSSEC algorithm 18 on OpenSSL 3.5+ builds; signatures of about 2.4 KB exceed the 1232-byte EDNS buffer.
- TSIG HMAC-SHA256+ is symmetric and needs no PQ change. Details: `pqc-security.md`.

## Actions

1. Restrict key directory, TSIG and `rndc.key` files to the `named` user, and put zone/key storage on encrypted volumes; move KSKs to an HSM via pkcs11-provider where policy requires.
2. Link BIND against OpenSSL 3.5+ and set `protocols { TLSv1.3; };` on every DoT/DoH/XoT `tls` block.
3. Use XoT plus TSIG (`hmac-sha256`, 256-bit secrets) for every transfer of confidential zones; never `hmac-md5`.
4. Keep production DNSSEC on ECDSAP256SHA256 or ED25519 and rehearse algorithm rollovers; do not deploy ML-DSA-44 from the development branch.
5. Keep the `rndc` channel on localhost or a protected management network.

## Verification gaps

- Default `dnssec-policy` algorithm and lifetimes: not stated in the 9.20 ARM DNSSEC chapter as of 2026-12-05.
- `key-store` statement semantics (9.20+): not read this pass.
- ISC does not state the TLS group behaviour explicitly; it is inferred from the `tls` option list.
- Whether a PQC DNSSEC algorithm is standardized in an RFC: [UNVERIFIED].

## Sources

- https://bind9.readthedocs.io/en/v9.20.26/chapter5.html (DNSSEC chapter, key files, PKCS#11; fetched 2026-12-05)
- https://bind9.readthedocs.io/en/latest/notes.html (9.21.28 ML-DSA-44 release note; fetched 2026-12-05)
- https://gitlab.isc.org/isc-projects/bind9 (`doc/misc/options` `tls` clause; located via code search 2026-12-04, not fetched)
- https://openssl-library.org/news/openssl-3.5-notes (embedded runtime; fetched 2026-12-04 by another agent)

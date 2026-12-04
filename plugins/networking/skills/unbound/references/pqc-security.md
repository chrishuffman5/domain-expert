# Unbound Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Unbound is a validating recursive resolver. Its quantum exposure splits in two:

1. **Encrypted DNS transport** (incoming DoT/DoH/DoQ, outgoing DoT to forwarders/authoritatives) -- key exchange is harvest-now-decrypt-later (HNDL) exposed: an adversary recording today can later decrypt who resolved what. Unbound takes its TLS key exchange from the linked OpenSSL.
2. **DNSSEC validation** -- authentication only. The risk is accepting forged answers once RSA/ECDSA are broken; nothing recorded today becomes readable. No PQC DNSSEC algorithm is standardized in an RFC yet.

## Quantum exposure inventory

| Use of crypto | Unbound settings | Quantum risk | Urgency |
|---|---|---|---|
| Incoming DoT (853) / DoH (443, 1.17+) | `interface: ...@853`, `tls-service-key`, `tls-service-pem`, `https-port`, `http-endpoint` | HNDL of client query streams | **Urgent** for privacy-sensitive resolvers |
| Incoming DoQ | `quic-port` (needs ngtcp2 build) [UNVERIFIED: version and TLS backend] | HNDL | Urgent where enabled |
| Outgoing DoT to forwarders | `forward-tls-upstream: yes` / `tls-upstream: yes`, `tls-cert-bundle` | HNDL of the resolver-to-upstream leg (all your clients' queries aggregated) | **Urgent** -- this leg carries everything |
| Server certificate for DoT/DoH | `tls-service-pem` | Certificate forgery later | Lower; no ML-DSA certs in public PKI yet |
| DNSSEC validation | `module-config: "validator iterator"`, `auto-trust-anchor-file` | Forged RRsets accepted after a CRQC; root KSK is RSA | Lower; planning item |
| `unbound-control` remote channel | `control-use-cert`, `unbound_control.pem` | Classical TLS on a local/admin channel | Low; prefer a Unix socket |

## Vendor PQC status

- **No PQC-specific configuration or roadmap found in NLnet Labs documentation as of 2026-12-04.** The `unbound.conf` TLS options are `tls-ciphers` (TLS 1.2 cipher list) and `tls-ciphersuites` (TLS 1.3 suites); there is **no key-exchange group option**. Unbound's TLS setup calls `SSL_CTX_set_ecdh_auto` and otherwise leaves groups to OpenSSL defaults (inferred from `util/net_help.c` in the Unbound source; [UNVERIFIED] by an NLnet Labs statement).
- Therefore Unbound linked against **OpenSSL 3.5+** offers and accepts hybrid `X25519MLKEM768` on DoT/DoH by default; Unbound on OpenSSL 3.0.x (Debian 12, Ubuntu 22.04/24.04, RHEL 9 default) is classical only. Distributions with OpenSSL 3.5: Debian 13, Ubuntu 26.04, RHEL 10.1+ (see the `debian`, `ubuntu`, `rhel` skills).
- **pfSense / OPNsense** inherit the appliance's OpenSSL; PQC status depends on the firmware's OpenSSL version [UNVERIFIED: no Netgate/OPNsense PQC statement checked].
- **DNSSEC**: Unbound validates only algorithms its crypto library supports. Per RFC 4035/6840 a zone signed only with an algorithm the validator does not support is treated as **insecure** (not bogus), so a PQC-only signed zone silently loses DNSSEC protection on Unbound until support lands. No ML-DSA/SLH-DSA DNSSEC validation support found in Unbound docs. BIND 9.21.28 (development) added ML-DSA-44 as DNSSEC algorithm 18 per ISC release notes; IANA/RFC status not confirmed [UNVERIFIED].
- **FIPS**: inherited from the OpenSSL FIPS provider on the host.

### DNSSEC size problem

ML-DSA-44 signatures are 2420 bytes and public keys 1312 bytes (FIPS 204); SLH-DSA-128s signatures are 7856 bytes (FIPS 205). Unbound's default `edns-buffer-size: 1232` means PQC-signed answers truncate and retry over TCP, increasing latency and TCP state. Plan TCP capacity (`incoming-num-tcp`, `outgoing-num-tcp`) before any PQC DNSSEC trial.

## Configuration

Unbound has no group directive, so make sure the binary is linked to OpenSSL 3.5+ and restrict to TLS 1.3 by suite selection; hybrid groups only exist in TLS 1.3.

```ini
server:
    interface: 0.0.0.0@853
    interface: 0.0.0.0@443
    tls-service-key: "/etc/unbound/server.key"
    tls-service-pem: "/etc/unbound/server.pem"
    tls-cert-bundle: "/etc/ssl/certs/ca-certificates.crt"
    tls-ciphersuites: "TLS_AES_256_GCM_SHA384:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_128_GCM_SHA256"
    edns-buffer-size: 1232

forward-zone:
    name: "."
    forward-tls-upstream: yes
    forward-addr: 1.1.1.1@853#cloudflare-dns.com
```

To pin the group order, use OpenSSL configuration (system `openssl.cnf` or `OPENSSL_CONF` in the unit environment):

```
[system_default_sect]
Groups = X25519MLKEM768:X25519:secp256r1
```

On RHEL 9.7 enable PQ with `update-crypto-policies --set DEFAULT:PQ`; RHEL 10.1+ includes it in DEFAULT.

Upstream choice matters: the forwarder leg is only PQ-protected if the upstream resolver also supports ML-KEM (Cloudflare's edge supports hybrid ML-KEM; per-resolver status of 1.1.1.1 DoT/DoQ is [UNVERIFIED]).

## Verification

```bash
unbound -V                                 # shows "linked libs: ... OpenSSL 3.5.x"
openssl s_client -connect resolver.example.net:853 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -i group                          # expect: Negotiated TLS1.3 group: X25519MLKEM768
kdig +tls @resolver.example.net example.com   # functional DoT check (knot-dnsutils)
unbound-control get_option edns-buffer-size
```

For the outgoing leg, capture on port 853 and inspect the ServerHello `key_share` group (X25519MLKEM768 = 0x11EC) in Wireshark.

## Interim hardening

- Run Unbound on a distribution with OpenSSL 3.5+ before treating DoT/DoH as HNDL-resistant.
- Keep the forwarder leg on DoT to a PQ-capable upstream, or recurse directly (unencrypted to authoritatives, but no single aggregated stream to harvest).
- Keep `harden-dnssec-stripped: yes` and `auto-trust-anchor-file` so a future root algorithm rollover is followed automatically (RFC 5011).
- Use a local Unix socket for `unbound-control` instead of TLS over the network.
- Rotate DoT/DoH server certificates on short lifetimes so moving to PQC certificates later is routine.

## Gaps and roadmap

- No Unbound-level key-exchange group setting; no PQC statement from NLnet Labs found.
- No PQC DNSSEC validation; IETF algorithm work (ML-DSA, SLH-DSA/MTL mode) is still drafts [UNVERIFIED status].
- DoQ PQC depends on the QUIC/TLS stack Unbound is built with [UNVERIFIED].

## Sources

- Unbound source, `doc/unbound.conf.rst` (`tls-ciphers`, `tls-ciphersuites`) and `util/net_help.c` (`SSL_CTX_set_ecdh_auto`), https://github.com/NLnetLabs/unbound (located via GitHub code search 2026-12-04, not fetched)
- ISC BIND 9.21.28 release notes (ML-DSA-44, algorithm 18), https://gitlab.isc.org/isc-projects/bind9 (located via code search 2026-12-04, not fetched)
- OpenSSL 3.5 release notes: https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04 by a sibling agent; reused)
- Cloudflare PQC overview: https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (fetched 2026-12-04 by a sibling agent; reused)
- NIST FIPS 203/204/205: https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final , https://csrc.nist.gov/pubs/fips/205/final (fetched 2026-12-04 by a sibling agent; reused)
- IETF draft-ietf-tls-ecdhe-mlkem: https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/ (fetched 2026-12-04 by a sibling agent; reused)
- IANA DNS Security Algorithm Numbers: https://www.iana.org/assignments/dns-sec-alg-numbers/ (not fetched; fetch budget exhausted)

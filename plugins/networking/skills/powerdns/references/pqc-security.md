# PowerDNS Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

PowerDNS has three products with different exposure. **DNSdist** terminates DoT/DoH/DoQ and is where harvest-now-decrypt-later (HNDL) risk concentrates; **Recursor** can speak DoT outbound; **Authoritative** signs DNSSEC (signature/forgery risk only) and exposes an HTTP API. TLS in DNSdist and Recursor comes from OpenSSL (or GnuTLS for DNSdist), so PQC key exchange is inherited from the library.

## Quantum exposure inventory

| Use of crypto | Product / setting | Quantum risk | Urgency |
|---|---|---|---|
| DoT / DoH frontends | DNSdist `addTLSLocal`, `addDOHLocal` / YAML `binds` with `protocol: DoT/DoH` | HNDL of client query streams | **Urgent** |
| DoQ / DoH3 frontends | DNSdist `addDOQLocal`, `addDOH3Local` (quiche-based) | HNDL | Urgent where enabled; PQ depends on quiche's TLS stack [UNVERIFIED] |
| DoT/DoH to backends | DNSdist `newServer{tls=...}` / YAML backend `tls` | HNDL on the backend leg | Urgent when backends sit across untrusted networks |
| Outgoing DoT | Recursor `outgoing.dot_to_port_853` / forwarders on port 853 | HNDL on the resolver-to-upstream leg | Urgent where used |
| DNSSEC online signing | Auth `pdnsutil secure-zone`, `add-zone-key` | Signature forgery later | Lower; planning item |
| DNSSEC validation | Recursor `dnssec.validation` | Forged answers accepted after a CRQC | Lower |
| HTTP API / webserver | Auth/Recursor `webserver`, DNSdist `webserver` | Plain HTTP + API key; if fronted by TLS, HNDL of API keys and zone data | Medium: put behind a PQ-capable TLS proxy |
| TSIG (AXFR, RFC 2136) | Auth `tsig` keys | Symmetric HMAC; Grover halving only | **Low** |

## Vendor PQC status

- **No PQC-specific release note or roadmap found in PowerDNS documentation as of 2026-12-04.**
- **DNSdist exposes a group knob**: the TLS frontend option `ecdheCurves` ("The curves to use with TLS ECDHE ciphers, in OpenSSL format (see `openssl list -tls1_3 -tls-groups`)") in `addTLSLocal`/`addDOHLocal`, and `ecdhe_curves` in the 2.0 YAML schema for incoming TLS and for backend TLS. The value is passed to OpenSSL's `SSL_CTX_set1_groups_list`, so with **OpenSSL 3.5+** it accepts `X25519MLKEM768` (source: `pdns/libssl.cc`, `pdns/tcpiohandler.cc`, `dnsdist-settings-definitions.yml`).
- When `ecdheCurves` is unset, OpenSSL defaults apply; OpenSSL 3.5 defaults already offer `X25519MLKEM768` first. OpenSSL 3.0.x builds (Debian 12, Ubuntu 22.04/24.04, RHEL 9 default) are classical only.
- **GnuTLS provider** (`provider='gnutls'`): PQ group support depends on the GnuTLS version and priority string [UNVERIFIED]. Prefer the OpenSSL provider for PQC.
- **Recursor outgoing DoT** uses the same TLS I/O layer with OpenSSL defaults [UNVERIFIED: no Recursor group setting documented].
- **DNSSEC**: Auth signs with RSASHA1 (5, 7), RSASHA256 (8), RSASHA512 (10), ECDSA (13, 14), ED25519 (15) and ED448 (16); actual support depends on the crypto library PowerDNS was compiled against (`pdnsutil list-algorithms`). The DNSSEC profile page (fetched 2026-12-05) lists no ML-DSA/SLH-DSA or other post-quantum algorithm, so the Recursor would treat a PQC-signed zone as insecure (unsupported algorithm, RFC 4035/6840). Experimental PQC DNSSEC in other DNS servers is out of scope here; see the `bind` skill.
- **FIPS**: inherited from the OpenSSL FIPS provider on the host.

### DNSSEC size problem

ML-DSA-44: 1312-byte public key, 2420-byte signature (FIPS 204). SLH-DSA-128s: 7856-byte signature (FIPS 205). Both exceed the 1232-byte EDNS buffer, so any PQC-signed answer truncates to TCP; DNSdist TCP capacity (`setMaxTCPClientThreads`, TCP worker settings) and Auth TCP listeners would need sizing.

## Configuration

### DNSdist (Lua) -- prefer hybrid, keep classical fallback

```lua
addTLSLocal('0.0.0.0:853', '/etc/dnsdist/dns.pem', '/etc/dnsdist/dns.key',
  { provider='openssl', minTLSVersion='tls1.3',
    ecdheCurves='X25519MLKEM768:X25519:prime256v1' })

addDOHLocal('0.0.0.0:443', '/etc/dnsdist/dns.pem', '/etc/dnsdist/dns.key', '/dns-query',
  { minTLSVersion='tls1.3', ecdheCurves='X25519MLKEM768:X25519:prime256v1' })
```

Never set `ecdheCurves` to a list that OpenSSL on the host does not know: DNSdist throws "Failed to set the TLS ECDHE curve" at startup. Check with `openssl list -tls1_3 -tls-groups` first.

### DNSdist 2.0 (YAML)

The YAML key is `ecdhe_curves` inside a bind's (and a backend's) `tls` block; confirm the surrounding field names against `dnsdist-settings-definitions.yml` for your version [UNVERIFIED nesting]:

```yaml
binds:
  - listen_address: "0.0.0.0:853"
    protocol: "DoT"
    tls:
      certificates:
        - certificate: "/etc/dnsdist/dns.pem"
          key: "/etc/dnsdist/dns.key"
      ecdhe_curves: "X25519MLKEM768:X25519:prime256v1"
```

### Recursor and Auth

- Recursor: no group setting; use a distribution with OpenSSL 3.5+ or pin via `openssl.cnf` `Groups = X25519MLKEM768:X25519:secp256r1`.
- Auth / Recursor / DNSdist webserver and API: bind to localhost or a management network and front with a PQ-capable TLS proxy (see the `nginx`, `haproxy`, `envoy` skills).
- DNSSEC: keep ECDSAP256SHA256 or ED25519; practise algorithm rollovers (`pdnsutil add-zone-key`, `activate-zone-key`) so a PQC move is routine.

## Verification

```bash
dnsdist --version                 # shows linked OpenSSL/GnuTLS and quiche features
openssl s_client -connect dns.example.net:853 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null | grep -i group
# expect: Negotiated TLS1.3 group: X25519MLKEM768
curl -sv --http2 'https://dns.example.net/dns-query?dns=AAABAAABAAAAAAAAB2V4YW1wbGUDY29tAAABAAE' -o /dev/null 2>&1 | grep -i 'SSL connection'
# curl built on OpenSSL 3.5 prints the negotiated group, e.g. "TLSv1.3 / TLS_AES_256_GCM_SHA384 / X25519MLKEM768"
```

In a packet capture, the ServerHello `key_share` group should be X25519MLKEM768 (0x11EC).

## Interim hardening

- `minTLSVersion='tls1.3'` on all DNSdist TLS frontends; the documented default is TLS 1.0, and hybrid groups are TLS 1.3 only.
- Encrypt DNSdist-to-backend legs that leave the host or trusted segment, with the same `ecdhe_curves`.
- TSIG with `hmac-sha256` or stronger for AXFR/updates.
- Rotate DoT/DoH certificates on short lifetimes; keep keys out of world-readable paths.
- Keep the HTTP API off public interfaces.

## Gaps and roadmap

- No PowerDNS PQC statement or PQC DNSSEC algorithm support found.
- DoQ/DoH3 rely on quiche; its PQ key exchange status is not documented by PowerDNS [UNVERIFIED].
- No ML-DSA certificates usable in public PKI.

## Sources

- PowerDNS source and DNSdist docs: `pdns/dnsdistdist/docs/reference/config.rst` (`ecdheCurves`), `pdns/dnsdistdist/dnsdist-settings-definitions.yml` (`ecdhe_curves`), `pdns/libssl.cc`, `pdns/tcpiohandler.cc`, https://github.com/PowerDNS/pdns (located via GitHub code search 2026-12-04, not fetched); rendered docs: https://www.dnsdist.org/reference/config.html (fetched 2026-12-05)
- https://doc.powerdns.com/authoritative/dnssec/profile.html (supported DNSSEC algorithms; fetched 2026-12-05)
- https://www.dnsdist.org/reference/config.html (`ecdheCurves`, `minTLSVersion` default TLS 1.0; fetched 2026-12-05)
- OpenSSL 3.5 release notes: https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04 by a sibling agent; reused)
- NIST FIPS 203/204/205: https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final , https://csrc.nist.gov/pubs/fips/205/final (fetched 2026-12-04 by a sibling agent; reused)
- IETF draft-ietf-tls-ecdhe-mlkem: https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/ (fetched 2026-12-04 by a sibling agent; reused)

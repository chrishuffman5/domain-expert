# HAProxy Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

HAProxy delegates all cryptography to the TLS library it is built with. HAProxy Technologies' PQC guidance is built on **AWS-LC**, which ships in HAProxy Enterprise and in the HAProxy Community "performance packages". Always confirm the library with `haproxy -vv` before applying PQ settings.

## Quantum exposure inventory

| Use of public-key crypto | Where configured | Quantum risk | Urgency |
|---|---|---|---|
| Client-facing TLS termination (`bind ... ssl`), incl. QUIC/HTTP3 | `ssl-default-bind-*`, `bind` keywords | ECDHE key exchange: harvest-now-decrypt-later (HNDL) | **Urgent** |
| TLS to backend servers (`server ... ssl`) | `ssl-default-server-*`, `server` keywords | HNDL on the backend leg; independent of the front leg | **Urgent** if the backend leg crosses untrusted networks |
| Server certificates (`crt`, `crt-list`) | `bind ... crt` | RSA/ECDSA signature forgery later | Lower; follows CA/browser ecosystem |
| mTLS (`verify required ca-file`) and backend verification (`verify required` on `server`) | `bind`/`server` | Identity forgery later; private CA roots are long-lived | Lower, plan CA migration |
| Peers / stick-table sync, Runtime API over TLS, Data Plane API | `peers` with `ssl` | HNDL if carried over untrusted links | Medium |
| TLS session tickets | `tls-ticket-keys` | Symmetric (AES); not quantum-broken in practice | Low |

## Vendor PQC status

- **HAProxy Enterprise 3.2+** and **HAProxy Community 3.3+** (HAProxy Technologies builds, both shipping AWS-LC) support hybrid PQC key exchange natively. [HAProxy blog, updated 2026-12-03]
- Groups shown by HAProxy: `X25519MLKEM768`, `SecP256r1MLKEM768` (hybrid, internet-facing) and `SecP384r1MLKEM1024` (CNSA 2.0-aligned "Option B").
- `SecP384r1MLKEM1024` requires **HAProxy Enterprise 3.4r1+** or **Community 3.2+ performance packages (AWS-LC 4.0+)**; HAProxy Enterprise 3.2r1 does not support it. [HAProxy blog]
- The blog states the PQ curves are only available in HAProxy builds from HAProxy Technologies (Enterprise or Community Performance Packages). Distribution-built HAProxy linked against OpenSSL 3.5+ should expose `X25519MLKEM768` through the same `curves` settings. [UNVERIFIED: not stated by HAProxy]
- **PQC certificates (ML-DSA/SLH-DSA)**: not yet; certificates remain RSA/ECDSA. HAProxy says support in CAs and TLS stacks "is coming". [HAProxy blog]
- **FIPS**: AWS-LC-FIPS 3.0 is the first FIPS 140-3 validated module to include ML-KEM (AWS Security Blog). Whether a given HAProxy Enterprise FIPS build uses that module version: [UNVERIFIED].
- HAProxy cites the NSA advisory of 2026-12-02 urging accelerated PQC migration as the reason for its CNSA 2.0 option.

## Configuration

### Option A: internet-facing (browsers, general clients)

```haproxy
global
    ssl-default-bind-curves   X25519MLKEM768:SecP256r1MLKEM768:X25519:P-384:P-256
    ssl-default-server-curves X25519MLKEM768:SecP256r1MLKEM768:X25519:P-384:P-256
    ssl-default-bind-options  ssl-min-ver TLSv1.3 no-tls-tickets
    ssl-default-server-options ssl-min-ver TLSv1.3
    ssl-default-bind-ciphersuites TLS_AES_256_GCM_SHA384:TLS_AES_128_GCM_SHA256:TLS_CHACHA20_POLY1305_SHA256
```

Hybrid groups are first; classical groups remain as fallback. Requiring TLS 1.3 matches the HAProxy example (PQ groups only exist in TLS 1.3), but keep `ssl-min-ver TLSv1.2` if legacy clients must still connect (they will negotiate classical groups).

### Option B: CNSA 2.0-aligned (government / NSS)

```haproxy
global
    ssl-default-bind-curves   SecP384r1MLKEM1024
    ssl-default-server-curves SecP384r1MLKEM1024
```

No classical fallback: clients and backends that cannot do `SecP384r1MLKEM1024` fail the handshake. Stage it per frontend before making it global.

### Per-bind / per-server overrides

The `bind` keyword `curves` and the `server` keyword `curves` accept the same colon-separated list and override the global defaults for one listener or one backend server. [UNVERIFIED: HAProxy's PQC blog shows only the global directives; check the configuration manual for your version.]

```haproxy
frontend fe_public
    bind :443 ssl crt /etc/haproxy/certs/ alpn h2,http/1.1 curves X25519MLKEM768:X25519:P-256
backend be_app
    server app1 10.0.0.10:443 ssl verify required ca-file /etc/haproxy/ca.pem curves X25519MLKEM768:X25519
```

### Backend (server-side) leg

HAProxy-to-backend TLS is a separate handshake. It stays classical unless `ssl-default-server-curves` (or `server ... curves`) includes a PQ group **and** the backend's TLS stack supports it. A full migration covers both legs. [HAProxy blog]

## Verification

```bash
haproxy -vv | grep -i -E 'aws-lc|openssl|ssl library'   # confirm AWS-LC (or OpenSSL 3.5+)
haproxy -c -f /etc/haproxy/haproxy.cfg                    # unknown group names fail here

# BoringSSL/AWS-LC test client bundled with HAProxy Enterprise (path varies by version)
/opt/hapee-3.2/usr/bin/bssl s_client -curves SecP256r1MLKEM768 -connect 192.168.0.1:443
#  -> "Version: TLSv1.3" and "ECDHE group: SecP256r1MLKEM768"

# OpenSSL 3.5+ client
openssl s_client -groups X25519MLKEM768 -tls1_3 -connect lb.example.com:443 </dev/null 2>/dev/null | grep -i group
```

- Logging: add the negotiated group to `log-format` with the `ssl_fc_curve` sample fetch to measure PQ adoption. [UNVERIFIED: fetch name and version availability]
- Backend leg: test from the HAProxy host against the backend with the same client, or capture the ClientHello (key_share group 0x11EC = X25519MLKEM768).

## Interim hardening

- Move to an AWS-LC build (Enterprise or Community performance package) or a distro with OpenSSL 3.5+; that is the gating change.
- TLS 1.3 preferred; AES-256-GCM first for long-lived confidentiality.
- Disable or frequently rotate TLS session tickets (`no-tls-tickets` or short-lived `tls-ticket-keys`).
- Automate certificate renewal (ACME / `set ssl cert` via Runtime API) so a future switch to PQC signatures is routine.
- Inventory every `server ... ssl` line and `peers` section: those are the forgotten HNDL legs.

## Gaps and roadmap

- No ML-DSA/SLH-DSA certificate support yet; HAProxy says it is "coming" without a date.
- PQ group availability differs between AWS-LC versions (ML-KEM-1024 hybrid needs AWS-LC 4.0+); pin package versions in automation.
- Community source builds against distro OpenSSL are not covered by HAProxy's PQC guidance. [UNVERIFIED behaviour]

## Sources

- https://cdn.haproxy.com/blog/how-to-enable-post-quantum-cryptography-and-tls-termination-with-haproxy (fetched 2026-12-04; updated by vendor 2026-12-03)
- https://www.haproxy.com/glossary/what-is-post-quantum-cryptography-pqc (located 2026-12-04 via search)
- https://aws.amazon.com/blogs/security/aws-lc-fips-3-0-first-cryptographic-library-to-include-ml-kem-in-fips-140-3-validation (located 2026-12-04 via search) - AWS-LC library
- https://www.rfc-editor.org/rfc/rfc10024 (located 2026-12-04 via search) - IETF RFC 10024, PQ/T hybrid key agreement for TLS 1.3
- https://csrc.nist.gov/pubs/fips/203/final (standard reference; not re-fetched 2026-12-04) - NIST FIPS 203 ML-KEM

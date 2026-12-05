# NGINX Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

NGINX does not implement cryptography itself. Every PQC capability (hybrid ML-KEM key exchange, PQC signatures) comes from the TLS library NGINX is linked against, almost always OpenSSL. The deciding question is always: **which OpenSSL is this nginx binary built with?** (`nginx -V`).

## Quantum exposure inventory

| Use of public-key crypto | Directives | Quantum risk | Urgency |
|---|---|---|---|
| Client-facing TLS termination (HTTP, HTTP/2, HTTP/3, mail, stream) | `ssl_*` in `http`/`server`, `stream`, `mail` | ECDHE key exchange recorded today can be decrypted later (harvest-now-decrypt-later, HNDL) | **Urgent** |
| TLS to upstreams (re-encryption to backends) | `proxy_ssl_*`, `grpc_ssl_*`, `uwsgi_ssl_*`, stream `proxy_ssl_*` | HNDL on the backend leg, often across untrusted networks or cloud regions | **Urgent** where the backend leg leaves a trusted segment |
| Server certificate authentication | `ssl_certificate`, `ssl_certificate_key` | RSA/ECDSA signature forgery once a CRQC exists; no retroactive decryption | Lower; follows public CA / browser roadmap |
| mTLS client cert validation / upstream cert verification | `ssl_verify_client`, `ssl_client_certificate`, `proxy_ssl_verify`, `proxy_ssl_trusted_certificate` | Forgery of client or backend identity later | Lower, but private CAs with long-lived roots matter |
| OCSP stapling, session tickets | `ssl_stapling`, `ssl_session_ticket_key` | Tickets are symmetric (AES); stapled responses are signed (classical) | Low |
| NGINX Plus JWT validation | `auth_jwt`, `auth_jwt_key_file` | RS/ES/EdDSA token forgery later | Low today; depends on IdP roadmap |

Prioritise key exchange (front and back legs). Signatures can wait for the CA ecosystem.

## Vendor PQC status

- **Open-source NGINX**: hybrid ML-KEM works when nginx is built against **OpenSSL 3.5 or later**; the F5 NGINX blog demonstrates nginx 1.29.3 with OpenSSL 3.5.1 negotiating `X25519MLKEM768`. Builds against OpenSSL 3.0.x/3.1.x need the Open Quantum Safe (OQS) provider instead. [nginx blog, Dec 2025]
- **Distribution matrix** (per the same blog, re-fetched 2026-12-05): PQC available out of the box on Debian 13, Ubuntu 26.04, Alpine 3.22-3.24, Alma/Rocky/RHEL 10.1+, SLES 16 (all OpenSSL 3.5.x). Alma/Rocky/RHEL 9.8+ ship OpenSSL 3.5 but need `update-crypto-policies --set DEFAULT:PQ`; Amazon Linux 2023 needs an explicit `ssl_ecdh_curve`. Not available by default on Debian 12, Ubuntu 22.04/24.04 (OpenSSL 3.0.x), Alpine 3.21 (3.3.x, end of support 2026-11-01), RHEL 10.0 (3.2.x).
- **NGINX Ingress Controller 5.8.1**: PQC in both images (default Debian 13, Alpine 3.24). Older 5.2.1: default Debian 12 image lacks PQC; `5.2.1-alpine` enables it. **NGINX Gateway Fabric 2.9.1**: Alpine 3.24 based, PQC-enabled (2.2.1 was already Alpine 3.22 based). [nginx blog]
- **NGINXaaS (AWS/Google)**: F5 publishes an "Enable post-quantum cryptography" quickstart for the managed service. [docs.nginx.com]
- **NGINX Plus**: uses the OS-provided OpenSSL, so the same distribution matrix applies. [UNVERIFIED: no Plus-specific PQC release note found]
- **PQC signatures / certificates (ML-DSA, SLH-DSA)**: OpenSSL 3.5 implements them, but NGINX documents no PQC certificate deployment; public CAs do not issue ML-DSA certificates. Treat as not production-ready. [UNVERIFIED for NGINX specifically]
- **FIPS**: FIPS 140-3 status is that of the OpenSSL FIPS provider on the host, not NGINX.

## Configuration

### Client-facing (front) TLS

With nginx built against OpenSSL 3.5+, OpenSSL's default group list already offers `X25519MLKEM768`, so `ssl_ecdh_curve auto` (the default) negotiates hybrid PQC with modern browsers. [nginx blog, fetched 2026-12-05: with OpenSSL 3.5 and no `ssl_ecdh_curve`, the default list starts with X25519MLKEM768; an explicit list that omits it, e.g. `X25519:prime256v1:secp384r1`, negotiates plain X25519. The blog's OpenSSL 3.5 form is `?X25519MLKEM768/X25519:secp384r1:prime256v1` (`/` separates priority tiers, `?` ignores unknown groups).] Set it explicitly so the preference survives library upgrades and is auditable:

```nginx
server {
    listen 443 ssl;
    http2 on;
    ssl_protocols   TLSv1.2 TLSv1.3;          # PQ groups are TLS 1.3 only
    ssl_ecdh_curve  X25519MLKEM768:X25519:prime256v1;   # PQ hybrid first, classical fallback
    # ...certificates, ciphers as usual
}
```

The F5 NGINX blog example uses `ssl_protocols TLSv1.3;` with `ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1;`. Keep classical fallbacks unless every client is known PQ-capable; removing them produces handshake failures ("no suitable key share") for older clients.

If nginx fails `nginx -t` with `SSL_CTX_set1_curves_list("X25519MLKEM768:...") failed`, the linked OpenSSL does not know the group: upgrade the distro/OpenSSL or load the OQS provider (`OPENSSL_CONF=/etc/ssl/openssl-oqs.cnf`).

Alternative: `ssl_conf_command Groups X25519MLKEM768:X25519:prime256v1;` (passes the setting straight to OpenSSL; requires OpenSSL 1.1.1+).

### Upstream (back-end) TLS

There is no `proxy_ssl_ecdh_curve` directive. When nginx acts as a TLS client to upstreams it uses OpenSSL defaults, which on 3.5+ already include `X25519MLKEM768`. To pin explicitly, use the OpenSSL configuration pass-through:

```nginx
location / {
    proxy_pass https://backend;
    proxy_ssl_protocols TLSv1.3;
    proxy_ssl_conf_command Groups X25519MLKEM768:X25519;
    proxy_ssl_verify on;
    proxy_ssl_trusted_certificate /etc/ssl/certs/backend-ca.pem;
}
```

[UNVERIFIED: F5 does not document a PQC upstream example; `proxy_ssl_conf_command` and the OpenSSL `Groups` command are general-purpose and should be tested in staging.] The backend must also run a PQ-capable TLS stack or the leg silently falls back to classical ECDHE.

### Inherited path

- Distro OpenSSL 3.5+ (Debian 13, Ubuntu 26.04, RHEL 10.1, Alpine 3.22+, SLES 16), or a custom build with `--with-openssl=<openssl-3.5 source>`.
- Builds against BoringSSL/AWS-LC/quictls (common for HTTP/3) expose groups under the same `X25519MLKEM768` name but with library-specific defaults. [UNVERIFIED]
- Containers: pick the Alpine 3.22+ or Debian 13 based image.

## Verification

```bash
nginx -V 2>&1 | grep -i openssl        # must show OpenSSL 3.5.x or later
openssl version                        # client side used for testing must also be 3.5+

# Force the hybrid group; success line: "Negotiated TLS1.3 group: X25519MLKEM768"
openssl s_client -groups X25519MLKEM768 -tls1_3 -connect example.com:443 </dev/null 2>/dev/null | grep -i group

# Prove classical clients still work
openssl s_client -groups X25519 -tls1_3 -connect example.com:443 </dev/null 2>/dev/null | grep -i group
```

- Browsers: Chrome/Firefox DevTools Security panel shows the key exchange as `X25519MLKEM768`.
- Logging: the `$ssl_curve` variable (nginx 1.21.5+, needs OpenSSL 3.0+; nginx.org ssl module) holds the negotiated group; add it to `log_format` to measure PQ adoption per client.
- Upstream leg: run `openssl s_client -groups X25519MLKEM768 -connect backend:443` from the nginx host, or capture the ClientHello with `tcpdump`/Wireshark (key_share group 0x11EC = X25519MLKEM768).

## Interim hardening (when PQC is not yet possible)

- Plan the OS upgrade path to an OpenSSL 3.5 distribution; it is the single change that unlocks PQC.
- Terminate TLS in front of legacy nginx on a PQ-capable proxy or CDN if the host OS cannot move.
- Prefer TLS 1.3 and AES-256-GCM / CHACHA20-POLY1305 for long-confidentiality traffic.
- Disable session tickets or rotate `ssl_session_ticket_key` frequently.
- Keep certificate lifetimes short and automate renewal (ACME) so a switch to PQC signatures is a renewal, not a project.
- Inventory every `proxy_ssl_*` backend leg; those are the most often forgotten HNDL exposure.

## Gaps and roadmap

- No NGINX-specific roadmap for ML-DSA certificates; dependent on OpenSSL, CAs and browsers. [UNVERIFIED]
- No dedicated upstream group directive; rely on OpenSSL defaults or `proxy_ssl_conf_command`.
- NGINX Ingress Controller Debian image PQC: resolved in 5.8.1 (Debian 13 default image), per the nginx blog re-fetched 2026-12-05.

## Sources

- https://blog.nginx.org/blog/pqc-nginx (fetched 2026-12-05)
- https://nginx.org/en/docs/http/ngx_http_ssl_module.html (fetched 2026-12-05: `$ssl_curve` 1.21.5+, `ssl_ecdh_curve auto` default)
- https://docs.nginx.com/nginxaas/aws/quickstart/pqc/ (located 2026-12-04 via search; page body not fetched)
- https://docs.nginx.com/nginxaas/google/quickstart/pqc/ (located 2026-12-04 via search; page body not fetched)
- https://nginx.org/en/docs/http/ngx_http_ssl_module.html (directive reference; not re-fetched 2026-12-04)
- https://nginx.org/en/docs/http/ngx_http_proxy_module.html (directive reference; not re-fetched 2026-12-04)
- https://www.rfc-editor.org/rfc/rfc10024 (located 2026-12-04 via search) - IETF RFC 10024, PQ/T hybrid key agreement for TLS 1.3
- https://csrc.nist.gov/pubs/fips/203/final (standard reference; not re-fetched 2026-12-04) - NIST FIPS 203 ML-KEM

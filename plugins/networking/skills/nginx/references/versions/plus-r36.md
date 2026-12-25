# NGINX Plus R36

Released 1 December 2025, based on NGINX Open Source 1.29.3. Security updates ended 2 September 2026; technical support ends 30 November 2027. Upgrade to PLS.37. Source: [NGINX Plus releases](https://docs.nginx.com/nginx/releases/). Fetched 2026-12-25.

## Introduced in R36

- HTTP CONNECT forward proxy (`ngx_http_tunnel_module`)
- Native OIDC: PKCE, front-channel logout, POST client authentication
- ACME challenge selection and external account keys
- `num_map` module, `$upstream_last_addr`, `$request_port`
- `ssl_certificate_compression`, `$ssl_sigalg`, QUIC 0-RTT with OpenSSL 3.5.1+
- `add_header_inherit` / `add_trailer_inherit`

## Before moving to PLS.37

Follow [PLS.37 upgrading](pls-37.md). R36 P8 (22 July 2026) accepts `keepalive 0;`, so set it before the upgrade where needed.

## Exposure if you stay

R36 receives no fixes after 2 September 2026, so later CVEs, including the November and December 2026 releases, are fixed only in PLS.37. Technical support does not include new security patches.

## Upgrade checklist

1. Apply the last R36 patch.
2. Review upstream `keepalive`, `proxy_http_version` and `Host` settings.
3. Enlarge upstream `zone` sizes by about 1 KB per server.

## Confirm the running build

Run `nginx -V` for the version, linked OpenSSL and compiled modules before applying this guidance.

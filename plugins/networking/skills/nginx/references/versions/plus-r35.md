# NGINX Plus R35

Released 13 August 2025, based on NGINX Open Source 1.29.0. Not the current release: security updates ended 13 May 2026 and technical support ends 12 August 2027. Upgrade to PLS.37. Source: [NGINX Plus releases](https://docs.nginx.com/nginx/releases/). Fetched 2026-12-25.

## Introduced in R35

- ACME certificate automation
- Automatic renewal of the NGINX Plus license
- Native OIDC: relying-party initiated logout and UserInfo
- `auth_require` module for variable-based access decisions
- CUBIC congestion control for HTTP/3 and QUIC
- 103 Early Hints

## Older releases

R34 (April 2025) has technical support until 31 March 2027 and no security updates. R33 and earlier are out of technical support.

## Before moving to PLS.37

Follow [PLS.37 upgrading](pls-37.md), including the changed upstream keepalive and HTTP version defaults.

## Exposure if you stay

R35 receives no security fixes after 13 May 2026, so CVEs published later are fixed only in newer releases. Treat an R35 deployment as unpatched.

## Upgrade checklist

1. Confirm the license is valid and record the running version with `nginx -v`.
2. Review upstream `keepalive`, `proxy_http_version` and `Host` settings for the new defaults.
3. Enlarge upstream `zone` sizes by about 1 KB per server.
4. Run `nginx -t` with the new binary; move API clients to `/api/10/`.

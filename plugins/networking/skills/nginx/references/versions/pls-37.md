# NGINX Plus PLS.37

Current NGINX Plus line, first released 13 May 2026. Versions read `PLS.<major>.<minor>.<patch>.<package>`; `nginx -v` omits the package number. Source: [NGINX Plus releases](https://docs.nginx.com/nginx/releases/). Fetched 2026-12-25.

## Tracks

| Track | Latest (9 December 2026) | OSS base | Use when |
|---|---|---|---|
| LTS (`37.0.x`) | PLS.37.0.10.1 | 1.29.8 | Security fixes only for three years; change control matters |
| CR (`37.1+`) | PLS.37.3.2.1 | 1.31.8 | Newest features; only the latest CR is supported |

A new LTS is published each year and supported for three years.

## Added in 37.0

- NGINX control REST API, JSON error logs, `error_log_tag`
- Upstream latency histograms (`response_time_hist`, API version 9+)
- ECH (`ssl_ech_file`), Multipath TCP (`listen ... multipath`), `max_headers`
- HTTP/2 to upstreams; HTTP/1.1 with keepalive by default

## Added in CR releases

- 37.1: API version 10 license `PUT`, variable-based rate limiting
- 37.2: Database Connector (Redis lookups), predicate locations, JSON module, `client_body_early_read`, PROXY protocol v2
- 37.3: `refresh_on_miss` for `auth_jwt_key_cache`

## Upgrading from R36

1. Start from the latest R36 patch.
2. Add about 1 KB of upstream `zone` memory per server (latency histograms).
3. Set `keepalive 0;` for backends without connection reuse; set `proxy_http_version 1.0;` where required, and check health checks send a correct `Host`.
4. Run `nginx -t`, reload, and point API clients at `/api/10/`.

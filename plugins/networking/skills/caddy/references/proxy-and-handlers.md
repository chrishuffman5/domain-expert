# reverse_proxy and content handlers

## Contents
Upstreams | Load balancing and retries | Health checks | Streaming | Transport | Headers and client IP | forward_auth | basic_auth | file_server | php_fastcgi | encode | Limits

## Upstreams
> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

- Forms: `host:port`, `http://`, `https://`, `h2c://`, `unix//path`, `unix+h2c//path`, and port ranges. No path or query. Do not mix schemes in one block.
- `dynamic srv|a|multi` resolves upstreams at run time, refreshed every minute by default. Active health checks do not run for them.

## Load balancing and retries
> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

- `lb_policy`: `random` (default), `random_choose <n>`, `first`, `round_robin`, `weighted_round_robin`, `least_conn`, `ip_hash`, `client_ip_hash`, `uri_hash`, `query`, `header`, `cookie [name [secret]]`.
- Behind a CDN use `client_ip_hash`. `ip_hash` hashes the CDN's address.
- `first` fails over only when health checks are on.
- `cookie` defaults to the name `lb`. Set a secret so the value is HMAC-signed.
- Retries are off: `lb_retries 0`, `lb_try_duration 0`, `lb_try_interval 250ms`. Once enabled, connection failures always retry. After a connection succeeds, only GET retries unless `lb_retry_match` says otherwise. Do not add POST there unless the backend is idempotent.

## Health checks
> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

| Active (needs `health_uri` or `health_port`) | Default |
|---|---|
| `health_interval` | 30s |
| `health_timeout` | 5s |
| `health_passes` / `health_fails` | 1 / 1 |
| `health_status` | 200 |
| `health_method` | GET |

| Passive (needs `fail_duration`) | Default |
|---|---|
| `fail_duration` | 0 (off) |
| `max_fails` | 1 |
| `unhealthy_status`, `unhealthy_latency`, `unhealthy_request_count` | unset |

Check state with `GET /reverse_proxy/upstreams` on the admin API.

## Streaming
> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

- Caddy flushes at once for `text/event-stream`, for responses of unknown length and for `Incremental: ?1`. Otherwise it buffers partially.
- `flush_interval -1` disables buffering and keeps the backend request alive after the client disconnects.
- WebSockets work with no extra settings but close on config reload. `stream_close_delay` softens that; `stream_timeout` caps lifetime.
- Never set `request_buffers unlimited` or `response_buffers unlimited`. That invites memory exhaustion.

## Transport
> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

| `transport http` option | Default |
|---|---|
| `dial_timeout` | 3s |
| `response_header_timeout`, `read_timeout`, `write_timeout` | none |
| `keepalive` | 2m |
| `keepalive_idle_conns_per_host` | 32 |
| `versions` | `1.1 2` (`3` is experimental) |
| `max_response_header` | 10MiB |
| `tls_renegotiation` | never |

- Set `keepalive` below the backend's idle timeout, or reused connections fail with 502.
- `HTTP_PROXY`, `HTTPS_PROXY` and `NO_PROXY` are honoured by default. An inherited variable can divert upstream traffic; set `network_proxy none` to ignore them.

```caddyfile
reverse_proxy https://backend.internal:8443 {
	transport http {
		tls_trust_pool file /etc/caddy/internal-ca.pem
		tls_server_name backend.internal
		tls_client_auth /etc/caddy/client.pem /etc/caddy/client.key
	}
}
```

`tls_insecure_skip_verify` removes all upstream identity checks. Never use it in production.

## Headers and client IP
> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

- `header_up` edits the request, `header_down` the response. `+Name` adds, `-Name` deletes (with `*` wildcards), and `Name find replace` rewrites with a regular expression.
- `X-Forwarded-For`, `-Proto` and `-Host` are set automatically. Incoming values are discarded unless the peer is a trusted proxy.
- `X-Real-IP` is not on that list. Add it only if the backend needs it: `header_up X-Real-IP {client_ip}`.

> Source: https://caddyserver.com/docs/caddyfile/options

- `trusted_proxies static <cidr...>`, `trusted_proxies_strict`, `trusted_proxies_unix` and `client_ip_headers <name...>` go in the global `servers { }` block. Nothing is trusted by default.
- `private_ranges` = `192.168.0.0/16 172.16.0.0/12 10.0.0.0/8 127.0.0.1/8 fd00::/8 ::1`.

## forward_auth
> Source: https://caddyserver.com/docs/caddyfile/directives/forward_auth

- Sends a GET copy of the request to the auth service with `X-Forwarded-Method` and `X-Forwarded-Uri`. The auth service must judge those headers, not its own request path.
- 2xx copies `copy_headers` onto the request and continues. Any other status returns the auth response to the client.
- `copy_headers Before>After` renames a header.

> Source: https://github.com/caddyserver/caddy/security/advisories?page=2

- Several advisories let clients inject identity headers through `copy_headers`, including through PHP FastCGI header normalisation. See `versions/2.11.md`.

## basic_auth
> Source: https://caddyserver.com/docs/caddyfile/directives/basic_auth

- Takes hashes only. `caddy hash-password` uses bcrypt at cost 14; `--algorithm argon2id` is also available. Run it interactively so the password stays out of shell history.
- The directive was `basicauth` before 2.8. Use it over HTTPS only.

## file_server
> Source: https://caddyserver.com/docs/caddyfile/directives/file_server

- Index files: `index.html`, `index.txt`. Directory listing is off unless you add `browse`.
- `precompressed` serves existing `.br`, `.zst` or `.gz` files. `pass_thru` continues to the next handler on a miss.
- Path traversal is blocked, but **symlinks can leave the root**.
- `hide` is case-sensitive and is not a security boundary. Block paths with a matcher:

```caddyfile
@dotfiles {
	path */.*
	not path /.well-known/*
}
respond @dotfiles 404
```

## php_fastcgi
> Source: https://caddyserver.com/docs/caddyfile/directives/php_fastcgi

```caddyfile
example.com {
	root * /var/www/app/public
	php_fastcgi unix//run/php/php-fpm.sock
	file_server
}
```

- The site root is the app's **public** directory. Pointing at the project root exposes its source and `.env`.
- Default lookup is `{path} {path}/index.php index.php`, so missing files reach PHP. For non-framework sites use `index off` or end `try_files` with `=404`.
- If PHP runs in another container with a different webroot, set `root` inside `php_fastcgi` to the path PHP sees.
- Bodies with no Content-Length get 411 unless you set `request_buffers`. Pair it with `request_body { max_size ... }`.
- It accepts `reverse_proxy` options. Read and write timeouts are unlimited by default.

> Source: https://caddyserver.com/docs/caddyfile/patterns

- WordPress: send `/xmlrpc.php`, `*.sql` and `/wp-content/uploads/*.php` to `index.php` instead of executing them.

## encode
> Source: https://caddyserver.com/docs/caddyfile/directives/encode

- Bare `encode` offers zstd, then gzip, for text-like types of 512 bytes or more.
- It skips responses that already have `Content-Encoding` or `Cache-Control: no-transform`.
- It removes `Content-Length` and `Accept-Ranges`, and adds a suffix to the ETag.

## Limits
> Source: https://caddyserver.com/docs/caddyfile/directives/request_body
> Source: https://caddyserver.com/docs/caddyfile/options

- `request_body { max_size 10MB }` answers 413 above the limit.
- `servers { timeouts { ... } }` defaults: `read_body` none, `read_body_idle` 1m, `read_header` 1m, `write` none, `write_idle` 1m, `idle` 5m.
- `max_header_size` is 16KiB. Requests above it get 431.

## Sources
- https://caddyserver.com/docs/caddyfile/directives/reverse_proxy
- https://caddyserver.com/docs/caddyfile/directives/forward_auth
- https://caddyserver.com/docs/caddyfile/directives/basic_auth
- https://caddyserver.com/docs/caddyfile/directives/file_server
- https://caddyserver.com/docs/caddyfile/directives/php_fastcgi
- https://caddyserver.com/docs/caddyfile/directives/encode
- https://caddyserver.com/docs/caddyfile/directives/request_body
- https://caddyserver.com/docs/caddyfile/options
- https://caddyserver.com/docs/caddyfile/patterns
- https://github.com/caddyserver/caddy/security/advisories?page=2

Fetched: 2026-12-24

# Migrating from NGINX to Caddy

Rewrite by hand and test route by route. For NGINX behaviour itself, use the `nginx` skill.

## The nginx adapter
> Source: https://github.com/caddyserver/nginx-adapter

- `caddy adapt --config nginx.conf --adapter nginx` needs a build with `github.com/caddyserver/nginx-adapter`.
- It is incomplete by its own account, and unsupported directives may only produce a warning. Use its output as a draft. Never run `nginx.conf` through it in production.

## Directive mapping
> Source: https://caddyserver.com/docs/caddyfile/patterns
> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

| NGINX | Caddy |
|---|---|
| `server_name` + `listen 443 ssl` + certbot | Site address |
| `return 301 https://...` for HTTP | Nothing; automatic |
| `location /x/` | `handle /x/*` |
| `location /x/` + `proxy_pass http://app/;` | `handle_path /x/*` + `reverse_proxy app` |
| `upstream { }` | `reverse_proxy a:80 b:80 { lb_policy ... }` |
| `least_conn`, `ip_hash` | `lb_policy least_conn`, `lb_policy client_ip_hash` |
| `proxy_set_header` | `header_up` |
| `add_header` | `header` |
| `root` + `index` | `root * /srv` + `file_server` |
| `try_files $uri /index.html` | `try_files {path} /index.html` |
| `fastcgi_pass` + params | `php_fastcgi` |
| `auth_request` | `forward_auth` |
| `auth_basic` | `basic_auth`, bcrypt or argon2id hashes |
| `return` / `rewrite` | `redir`, `respond` / `rewrite`, `uri` |
| `client_max_body_size` | `request_body { max_size ... }` |
| `gzip on` | `encode` |
| `set_real_ip_from` | `trusted_proxies static` + `trusted_proxies_strict` |
| `include` | `import` |
| `nginx -t`, `nginx -s reload` | `caddy validate`, `caddy reload` |

Rate limiting and proxy caching are not among Caddy's standard directives. Plan a plugin, or keep them at the CDN or in NGINX. Find these before you commit to a migration.

## Behaviour that changes
> Source: https://nginx.org/en/docs/http/ngx_http_proxy_module.html
> Source: https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

| Topic | NGINX | Caddy |
|---|---|---|
| Upstream path | A URI in `proxy_pass` replaces the matched prefix | No path allowed; use `handle_path` or `rewrite` |
| `Host` to backend | `$proxy_host` | Client's Host for HTTP upstreams; upstream's host for `https://` since 2.11 |
| `X-Forwarded-*` | Set by hand | Set automatically; delete the copied lines |
| Upstream TLS check | Off (`proxy_ssl_verify off`) | On; a self-signed backend that worked now fails |
| Read timeout | 60s | None; set one |
| Header inheritance | One `proxy_set_header` drops all inherited ones | No such rule; defaults remain |
| Response buffering | On | Partial; streams flush at once |

> Source: https://caddyserver.com/docs/caddyfile/directives

- Do not carry over `location` precedence rules. Caddy uses its directive order and matcher specificity. Turn each `location` into a `handle`, and check overlaps with real requests.
- Caddy path matches are exact, so an NGINX prefix location needs `/*`.

## Cutover

1. List every `location`, `if`, `map`, `limit_req` and `proxy_cache`, and mark those with no direct match.
2. Write the Caddyfile with one `handle` per location, then run `caddy validate`.
3. Test on a spare port with `http://` addresses, so no certificates are requested. Compare status, headers and redirects with NGINX.
4. Test HTTPS against the staging CA. Remove the staging setting before launch.
5. Stop NGINX before starting Caddy on 80 and 443. Open 443/udp.
6. Turn off the old certbot renewal, once NGINX is retired.
7. Rehash passwords with `caddy hash-password`.

## Sources
- https://github.com/caddyserver/nginx-adapter
- https://nginx.org/en/docs/http/ngx_http_proxy_module.html
- https://caddyserver.com/docs/caddyfile/patterns
- https://caddyserver.com/docs/caddyfile/directives
- https://caddyserver.com/docs/caddyfile/directives/reverse_proxy

Fetched: 2026-12-24

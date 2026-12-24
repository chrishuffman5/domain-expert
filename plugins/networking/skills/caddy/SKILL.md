---
name: caddy
description: "Caddy 2.x web server and reverse proxy: Caddyfile and JSON config, directive ordering, handle/handle_path/route, reverse_proxy load balancing and health checks, trusted_proxies, forward_auth, php_fastcgi, file_server, automatic HTTPS, certificate storage, on-demand TLS, local CA, ECH, HTTP/3, the admin API, xcaddy plugin builds, Docker/systemd/Windows operation, and nginx-to-Caddy migration. WHEN: \"Caddy\", \"Caddyfile\", \"caddy reload\", \"caddy validate\", \"xcaddy\", \"handle_path\", \"on_demand_tls\", \"tls internal\", \"caddy trust\", \"localhost:2019\", \"caddy-dns\", \"convert nginx.conf to a Caddyfile\". Do NOT use for NGINX, HAProxy or Envoy config (`nginx`, `haproxy`, `envoy`), choosing between load balancers (`load-balancing`), or, in other plugins, certbot and ACME in general (`lets-encrypt`), Kubernetes certificates (`cert-manager`) or CA design (`pki`)."
license: MIT
---

# Caddy

Caddy 2.x as a web server, TLS terminator and reverse proxy. Checked against v2.11.9 (2026-12-24). Only the latest 2.x release is supported, so check `caddy version` first: several defaults changed inside 2.11.

## Routing

| Request | Load |
|---|---|
| Directive order, matchers, snippets, admin API, reload rules | `references/config-and-routing.md` |
| Upstreams, health checks, streaming, headers, forward_auth, PHP, static files, encode, limits | `references/proxy-and-handlers.md` |
| ACME challenges, DNS plugins, storage, on-demand TLS, mTLS, local CA, ECH, HTTP/3 | `references/tls-and-certificates.md` |
| xcaddy, Docker, systemd, Windows, logs, metrics, troubleshooting | `references/operations.md` |
| Converting nginx.conf | `references/nginx-migration.md` |
| "Broke after an upgrade", security advisories | `references/versions/2.11.md` |
| Encryption at rest, in transit, post-quantum | `references/encryption.md` |

## What people get wrong first

1. **Expecting file order.** Caddy re-sorts directives into a fixed order. Use `handle` or `route` when order matters.
2. **Publishing the admin API.** Port 2019 has no authentication. Whoever reaches it controls the server.
3. **Losing `/data` in containers.** It holds certificates, private keys and ACME accounts. It is not a cache.
4. **On-demand TLS with a weak `ask` endpoint.** Current 2.11 refuses to load a catch-all or wildcard policy that has no `ask` or `permission`. An endpoint that approves everything defeats that check, and anyone can then trigger certificate issuance.
5. **Trusting proxies loosely.** With no `trusted_proxies`, the client IP is the CDN's. With it but without `trusted_proxies_strict`, clients can spoof their IP.
6. **Expecting plugins in the stock binary.** DNS providers need a custom build.

## Directive order

At each level Caddy sorts directives, whatever order you wrote them in. The part that causes most bugs, first to last:

```
root > header > request_body > redir > rewrite > uri > try_files > basic_auth > forward_auth
> request_header > encode > handle > handle_path > route > abort > error > respond
> metrics > reverse_proxy > php_fastcgi > file_server
```

What follows from that order:

- `try_files` and `rewrite` run **before** `reverse_proxy`, so a single-page-app fallback swallows `/api`.
- `rewrite` and `uri` run **before** `basic_auth` and `forward_auth`. An auth matcher on the original path can miss after a rewrite, which leaves the route open. Put both in one `route`, auth first.
- `respond` runs before `reverse_proxy`, so a matcherless `respond` hides the proxy.
- A matcherless `handle` catches everything, so a bare `reverse_proxy` beside it never runs.

Several uses of the **same** directive sort by single-path matcher, most specific first. Named and multi-path matchers keep file order. No matcher goes last.

Plugin directives have no position. Set one with the global option `order <directive> before|after <other>` or `order <directive> first|last`, or put the directive in a `route`.

To see what Caddy will actually run: `caddy adapt --config Caddyfile --pretty`.

### handle, handle_path or route

| | Path prefix | Order inside | Siblings | Use for |
|---|---|---|---|---|
| `handle` | kept | re-sorted | mutually exclusive | Default choice: "this path OR that one" |
| `handle_path /x/*` | **stripped** | re-sorted | as `handle` | Backends that do not know their prefix |
| `route` | kept | **as written** | **not** exclusive | Steps that must run in sequence |

- `handle_path` takes exactly one path matcher, never a named matcher.
- Stripping a prefix does not fix absolute links the app generates. Set the app's base path, or give it a subdomain.

Broken: `/api/users` becomes `/index.html` before the proxy sees it.

```caddyfile
example.com {
	root * /srv
	try_files {path} /index.html
	reverse_proxy /api/* app:8080
	file_server
}
```

Correct:

```caddyfile
example.com {
	encode
	handle /api/* {
		reverse_proxy app:8080
	}
	handle {
		root * /srv
		try_files {path} /index.html
		file_server
	}
}
```

Literal order, with auth guaranteed before the rewrite:

```caddyfile
example.com {
	route /admin/* {
		basic_auth {
			alice <bcrypt-or-argon2id-hash>
		}
		uri strip_prefix /admin
		reverse_proxy admin:9000
	}
}
```

`basic_auth` accepts hashes only. Generate one with `caddy hash-password`.

### Path matchers are exact

- `/foo` matches only `/foo`. `/foo*` also matches `/foobar`. You usually want `/foo/*`.
- `/foo/*` does not cover `/foo` itself. For access control use `@admin path /admin /admin/*`.

## Reverse proxy

Defaults that surprise people:

| Setting | Default | Consequence |
|---|---|---|
| `lb_policy` | `random` | Not round robin |
| `lb_try_duration`, `lb_retries` | 0 | A failed connection is not retried on another upstream |
| Active health checks | off | Need `health_uri` or `health_port` |
| Passive health checks | off | Need `fail_duration` above 0 |
| Upstream scheme | plaintext HTTP | Use `https://` or `tls_*` for TLS |
| Upstream read timeout | none | A hung backend holds the request |
| Upstream certificate check | on | Self-signed backends fail until you trust their CA |

```caddyfile
example.com {
	reverse_proxy app1:8080 app2:8080 {
		lb_policy least_conn
		lb_try_duration 5s
		health_uri /healthz
		health_interval 10s
		fail_duration 30s
		transport http {
			response_header_timeout 30s
		}
	}
}
```

- Active health checks do **not** run for `dynamic` upstreams. Use passive checks there.
- Upstream addresses take no path. Use `rewrite` or `handle_path`.
- Do not copy nginx's `X-Forwarded-*` lines. Caddy sets `X-Forwarded-For`, `-Proto` and `-Host` itself.
- `Host` passes through to HTTP upstreams. For `https://` upstreams, 2.11 and later send the upstream's host. Restore the old behaviour with `header_up Host {hostport}`.
- For a private upstream CA use `tls_trust_pool`. Never use `tls_insecure_skip_verify` in production.
- Server-sent events flush at once. Leave `flush_interval` alone unless you see buffering: `-1` also keeps the backend request alive after the client leaves.

### Behind a CDN or load balancer

```caddyfile
{
	servers {
		trusted_proxies static 203.0.113.0/24
		trusted_proxies_strict
	}
}
```

- List only your real proxies. `private_ranges` trusts every RFC 1918 host that can reach Caddy.
- `trusted_proxies_strict` matters because default parsing runs left to right, and the leftmost value is supplied by the client.
- `remote_ip` matches the immediate peer, which is the CDN. Write allow lists with `client_ip`.
- For PROXY protocol use the `proxy_protocol` listener wrapper, placed before `tls`, with an `allow` CIDR list.

### forward_auth

```caddyfile
app.example.com {
	forward_auth auth:9091 {
		uri /verify
		copy_headers Remote-User Remote-Groups
	}
	reverse_proxy app:8080
}
```

A 2xx continues; anything else goes back to the client. Run the latest release: `copy_headers` has had several identity-injection bugs. Make sure backends are reachable only through Caddy, or clients can send `Remote-User` themselves.

## Admin API

Default listener: `localhost:2019`, plaintext, no authentication. `CADDY_ADMIN` changes the default; the config file overrides it.

- Never set `admin :2019` or `admin 0.0.0.0:2019`. A wildcard listener also turns off `Host` validation.
- Never publish 2019 from a container. The image's `EXPOSE 2019` is only metadata; `-p 2019:2019` is what exposes it.
- If untrusted code shares the host, use a unix socket. File permissions are then the only check. The packaged `caddy` user usually cannot write to `/run`, so add `RuntimeDirectory=caddy` to the unit first.
- `admin off` closes the hole but also disables `caddy reload`. Every change becomes a restart.
- Remote admin (`admin.remote`, port 2021, mutual TLS) is JSON-only and experimental. Empty `permissions` grants everything.

To scrape metrics from another host, serve only metrics instead of opening the admin port:

```caddyfile
{
	admin unix//run/caddy/admin.sock
	metrics
}

:9180 {
	@prom remote_ip 10.0.5.10
	handle @prom {
		metrics
	}
	respond 403
}
```

## Automatic HTTPS and storage

A site address with a hostname turns HTTPS on. Public names use Let's Encrypt, then ZeroSSL. `localhost`, `.local`, `.internal`, `.home.arpa` and IP addresses use Caddy's local CA.

- Public names need correct A **and AAAA** records, and reachable ports 80 and 443. A stale AAAA record is a common cause of failure.
- Caddy starts even when it has no certificate. A running process does not prove HTTPS works, so read the log.
- Test against `acme_ca https://acme-staging-v02.api.letsencrypt.org/directory`. Rate limits can block you for up to a week.
- For plain HTTP write `http://example.com` or `:80`. `auto_https off` does not switch a site to HTTP.
- Wildcards need the DNS challenge. Turning on DNS disables the HTTP and TLS-ALPN challenges.
- Do not reload in a tight loop. Each reload aborts ACME transactions in progress.

### Storage must persist

| Install | Data directory |
|---|---|
| Official Docker image | `/data/caddy` (mount a named volume at `/data`) |
| systemd package | `/var/lib/caddy/.local/share/caddy` |
| Other Linux | `$XDG_DATA_HOME/caddy`, else `$HOME/.local/share/caddy` |
| Windows | `%AppData%\Caddy` |

- Losing it means new ACME accounts, reissued certificates, possible rate limits, and a **new local root CA** that no client trusts.
- Changing the service user changes `$HOME`, so Caddy silently starts with empty storage.
- Several instances cluster only when they share the same storage. Without that, each one requests its own certificates.

```yaml
services:
  caddy:
    image: caddy:2.11.9
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
      - "443:443/udp"        # HTTP/3
    volumes:
      - ./conf:/etc/caddy    # mount the directory, not the single file
      - ./site:/srv
      - caddy_data:/data
      - caddy_config:/config
volumes:
  caddy_data:
  caddy_config:
```

### On-demand TLS

Use it only when you cannot list the hostnames ahead of time, such as customer domains.

```caddyfile
{
	on_demand_tls {
		ask http://localhost:9123/ask
	}
}

https:// {
	tls {
		on_demand
	}
	reverse_proxy app:8080
}
```

- The endpoint receives `?domain=<name>`. Return 2xx only for a hostname you already know. Returning 200 for everything equals having no guard.
- Answer in milliseconds from an indexed lookup. The TLS handshake is waiting. Make no DNS or network calls.
- Redirects are not followed.
- The restriction is global, not per site. Remove old `interval` and `burst` settings.

### Client certificates (mTLS)

```caddyfile
	tls {
		client_auth {
			mode require_and_verify
			trust_pool file /etc/caddy/client-ca.pem
		}
	}
```

- `mode require` accepts **any** certificate without verifying it, and it is the default when no `trust_pool` is set.
- Since 2.11.6 a wildcard site's `client_auth` no longer covers hostnames that have their own site block. Repeat it there.
- Test a request with no certificate after every upgrade. It must fail.

## Plugin builds

Official packages and images contain standard modules only. DNS providers, other storage backends and similar features need a custom binary.

```dockerfile
FROM caddy:2.11.9-builder AS builder
# community module: vet it and pin a version
RUN xcaddy build --with github.com/caddy-dns/cloudflare@<version>

FROM caddy:2.11.9
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
```

- `caddy-dns` providers are community maintained, not core Caddy. A plugin runs with every privilege of the process, including access to private keys.
- Pin Caddy and every module. An unpinned rebuild changes both.
- Audit any binary you inherit: `caddy list-modules --packages --versions --skip-standard`.
- A package upgrade can overwrite a custom binary. On Debian use `dpkg-divert` (see `references/operations.md`).
- Avoid `caddy upgrade` and `caddy add-package` in production. They are experimental and fetch a new binary from the build service.
- Rate limiting and response caching are not among the standard directives. Expect to need a plugin.

## Changing config safely

```bash
caddy fmt --diff /etc/caddy/Caddyfile
caddy validate --config /etc/caddy/Caddyfile
sudo systemctl reload caddy
```

- `validate` provisions modules, so it catches more than `adapt`. Run it as the service user with the same environment.
- A failed reload keeps the old config running. Check the exit status, or you will debug a config that never loaded.
- Prefer reload to restart: `/load` is zero-downtime and rolls back on failure. Reload still closes WebSockets unless `stream_close_delay` is set.
- Choose one source of truth. API changes made under `caddy.service` vanish at restart; `caddy-api.service` resumes them. Never run both units.
- `{$VAR}` is substituted before parsing, so its value can inject config. Use `{env.VAR}` or `{file./run/secrets/x}` for secrets.

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| `/api` returns `index.html` | `try_files` sorts before `reverse_proxy` | Separate `handle` blocks |
| Backend gets 404s under a prefix | `handle` keeps the prefix | `handle_path` |
| Protected path opens without a login | Rewrite ran before auth, or matcher `/admin/*` misses `/admin` | `route` with auth first; match both paths |
| Plugin directive rejected as unknown or unordered | Plugin directive without `order`, or plugin not in the binary | Set `order`; check `caddy list-modules` |
| Blank response, access log shows `NOP` with status 0 | No handler wrote a response, usually because `Host` matches no site | Fix the site address or matcher |
| New certificates on every deploy, then rate limited | `/data` not persistent | Named volume at `/data` |
| Clients stopped trusting internal sites | Local CA regenerated with lost storage | Persist storage, then redistribute the root |
| Browser rejects `tls internal` | The service user cannot install the root | `sudo caddy trust`; other machines need `root.crt` installed |
| All requests share one client IP | `trusted_proxies` not set | Set it, with `trusted_proxies_strict` |
| 502 "connection reset by peer", intermittent | Caddy's 2m keepalive outlives the backend's | Set transport `keepalive` below the backend's timeout |
| 502 in Docker with upstream `localhost` | `localhost` is the Caddy container | Use the service name |
| 431 after an upgrade | Header limit fell to 16 KiB in 2.11.6 | Raise `max_header_size` |
| Streams cut off or HTTP/2 panics | 2.11.6 regressions | Upgrade to 2.11.7 or later |
| Header missing at the backend | Names with `.` (2.11.6) or `_` (2.11.4) are dropped | Rename it; `expected_dot_headers` for dots |
| 411 from PHP uploads | Body has no Content-Length | Buffer with `request_buffers`; cap with `request_body` |
| Files under `/home` fail to serve | The `caddy` user cannot read it | Serve from `/srv` or `/var/www/html` |
| HTTP/3 never used | UDP 443 closed | Open and publish `443/udp` |
| `caddy reload` cannot connect | `admin off`, or a different admin address | Pass `--address`, or restart |

## Hardening checklist

1. Run the latest 2.11.x. Older releases get no security fixes.
2. Keep the admin API on loopback or a unix socket.
3. Set `trusted_proxies` narrowly, with `trusted_proxies_strict`.
4. Use `require_and_verify` with a `trust_pool`, and leave `strict_sni_host` on (automatic with `client_auth`).
5. Guard on-demand TLS with a real lookup.
6. Do not treat `file_server`'s `hide` as access control, and remember symlinks can leave the root. Block `.git` and dotfiles with a matcher.
7. Set `request_body { max_size ... }` on upload and buffered routes.
8. Keep `log_credentials`, `trace` and `insecure_secrets_log` off.
9. Restrict and encrypt the volume that holds the data directory.
10. Run as the packaged `caddy` user. The official image appears to run as root, since its template sets no `USER`.

## Official Vendor Sources

Cite and fetch only these domains for Caddy; anything else needs owner vetting.
- Vendor: Caddy project (`nginx.org` only for NGINX behaviour in migrations)
- Domains: `caddyserver.com`, `github.com/caddyserver`, `nginx.org`
- Key pages: https://caddyserver.com/docs/automatic-https, https://caddyserver.com/docs/caddyfile/directives, https://caddyserver.com/docs/caddyfile/options, https://caddyserver.com/docs/api, https://github.com/caddyserver/caddy/security/advisories

## Post-Quantum Cryptography (PQC)

As of v2.11.8, Caddy's default inbound curve list starts with hybrid `x25519mlkem768`, so capable clients get post-quantum key exchange with no configuration.

- Setting `curves` replaces the default list. If you pin curves, keep `x25519mlkem768` first.
- Certificates are not post-quantum. Key types are Ed25519, ECDSA and RSA, with no ML-DSA option.
- ECH is not post-quantum. Its key encapsulation is X25519 only.
- Caddy-to-backend TLS accepts the same names in `tls_curves`, but the vendor docs do not state the default. Set it explicitly if you need it.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/config-and-routing.md` -- full directive order, matchers, snippets, placeholders, admin endpoints, reload rules. Read when routing misbehaves or for API automation.
- `references/proxy-and-handlers.md` -- `reverse_proxy` options and defaults, headers, auth, PHP, static files, compression, limits. Read before writing a proxy or site block.
- `references/tls-and-certificates.md` -- challenges, DNS plugins, `tls` options, storage, on-demand TLS, local CA, ECH, HTTP/3. Read for certificate work.
- `references/operations.md` -- builds, Docker, systemd, Windows, logging, metrics, troubleshooting order. Read for deployment and failures.
- `references/nginx-migration.md` -- directive mapping and behaviour differences. Read before converting nginx.conf.
- `references/versions/2.11.md` -- changes by patch release and advisories. Read for upgrades.
- `references/encryption.md` -- storage, transport and post-quantum baseline.

## Scripts

- `scripts/caddy-audit.sh` -- read-only POSIX shell check for a non-loopback admin port, non-persistent container storage, loose file modes and non-standard modules. Prints no secrets. Run `sudo sh scripts/caddy-audit.sh` on a host, or `docker exec -i <container> sh -s < scripts/caddy-audit.sh`. Exit 1 means it found warnings.

## Sources

- https://caddyserver.com/docs/api
- https://caddyserver.com/docs/automatic-https
- https://caddyserver.com/docs/build
- https://caddyserver.com/docs/command-line
- https://caddyserver.com/docs/conventions
- https://caddyserver.com/docs/running
- https://caddyserver.com/docs/troubleshooting
- https://caddyserver.com/docs/caddyfile/concepts
- https://caddyserver.com/docs/caddyfile/directives
- https://caddyserver.com/docs/caddyfile/directives/handle
- https://caddyserver.com/docs/caddyfile/directives/handle_path
- https://caddyserver.com/docs/caddyfile/directives/route
- https://caddyserver.com/docs/caddyfile/directives/reverse_proxy
- https://caddyserver.com/docs/caddyfile/directives/forward_auth
- https://caddyserver.com/docs/caddyfile/directives/tls
- https://caddyserver.com/docs/caddyfile/matchers
- https://caddyserver.com/docs/caddyfile/options
- https://github.com/caddyserver/caddy/releases
- https://github.com/caddyserver/caddy/security/advisories
- https://github.com/caddyserver/caddy-docker/blob/master/Dockerfile.tmpl

Fetched: 2026-12-24

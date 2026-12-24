# Configuration, routing and the admin API

## Contents
Formats and CLI | Directive order | Matchers | Reuse and placeholders | Admin API | Reload and signals

## Formats and CLI
> Source: https://caddyserver.com/docs/config-adapters
> Source: https://caddyserver.com/docs/command-line

- JSON is the native format. The Caddyfile is adapted to JSON. Other formats need `--adapter <name>`, and many of those adapters are third-party plugins.
- Treat every adapter warning as suspect.
- `--adapter` is implied when the filename starts with `Caddyfile` or ends in `.caddyfile`.

| Command | Use |
|---|---|
| `caddy adapt --config F --pretty [--validate]` | Show the JSON, including the real handler order |
| `caddy validate --config F` | Load and provision modules without starting. Stronger than `adapt` |
| `caddy fmt --diff F` / `--overwrite` | Formatting. Exits 1 on differences, so it works as a CI gate |
| `caddy reload --config F [--address A] [--force]` | Apply to a running server through the admin API |
| `caddy run --config F` | Foreground. Use under a service manager |
| `caddy environ` | Show the environment Caddy sees |
| `caddy respond` | Quick test upstream |

- `caddy validate` can fail beside a running instance that holds an exclusive resource, such as the `acme_server` database. Use `caddy reload` there.
- `caddy run --resume` loads the autosaved JSON and **overrides `--config`**.
- `--watch` is for development only.

Exit codes: 0 normal, 1 failed startup (do not auto-restart), 2 forced quit, 3 error while quitting.

## Directive order
> Source: https://caddyserver.com/docs/caddyfile/directives

Full default order:

```
tracing, map, vars, fs, root, log_append, log_skip, log_name, log_level, header,
copy_response_headers, request_body, timeouts, redir, method, rewrite, uri, try_files,
basic_auth, forward_auth, request_header, encode, push, intercept, templates, invoke,
handle, handle_path, route, abort, error, copy_response, respond, metrics,
reverse_proxy, php_fastcgi, file_server, acme_server
```

Sorting among several uses of the same directive:

1. A single path matcher: most specific first.
2. Named matchers and multi-path matchers: file order.
3. No matcher: last.

```caddyfile
{
	order my_plugin before reverse_proxy
}
```

> Source: https://caddyserver.com/docs/caddyfile/directives/handle
> Source: https://caddyserver.com/docs/caddyfile/directives/route
> Source: https://caddyserver.com/docs/caddyfile/directives/handle_path

- `handle` blocks at one level are mutually exclusive, and a matcherless `handle` is the fallback. Directives inside are still re-sorted.
- `route` keeps the written order and is not exclusive.
- `handle_path /p/*` equals `handle /p/*` plus `uri strip_prefix /p`.

## Matchers
> Source: https://caddyserver.com/docs/caddyfile/matchers

- Inline forms: `*`, `/path`, `@name`. Path matches are exact unless they contain `*`.
- Different matcher types in one named set are combined with AND.

```caddyfile
@write {
	method POST PUT DELETE
	path /api/*
}
@denied not client_ip 192.0.2.0/24
abort @denied
```

| Matcher | Note |
|---|---|
| `remote_ip` | Immediate peer, or the PROXY protocol address |
| `client_ip` | Real client. Same as `remote_ip` unless `trusted_proxies` is set |
| `expression` | CEL. One per set |
| `file` | `root`, `try_files`, `try_policy`, `split_path`. Result in `{file_match.relative}` |
| `path_regexp`, `header_regexp`, `vars_regexp` | Regular expressions |
| `host`, `method`, `protocol`, `query`, `header`, `path`, `tls`, `vars`, `not` | |

- `tls early_data` matches replayable HTTP/3 0-RTT requests. Reject them on non-idempotent routes with `respond @early 425`.
- `try_policy` values: `first_exist`, `first_exist_fallback`, `smallest_size`, `largest_size`, `most_recently_modified`.

## Reuse and placeholders
> Source: https://caddyserver.com/docs/caddyfile/concepts

```caddyfile
(proxy) {
	encode
	reverse_proxy {args[0]}
}
a.example.com {
	import proxy app-a:8080
}
import sites/*
```

- Named routes, `&(name) { }` with `invoke name`, are experimental.

| Form | Resolved | Use |
|---|---|---|
| `{$VAR:default}` | Before parsing | Addresses and ports. The value can inject config tokens |
| `{env.VAR}` | At run time | Secrets, where the module supports placeholders |
| `{file./run/secrets/x}` | At run time | Secrets, without the environment. Absolute path |

Autosaved config lands in the config directory as `autosave.json`. Literal secrets go with it. `persist_config off` stops autosaving.

## Admin API
> Source: https://caddyserver.com/docs/api

| Call | Effect |
|---|---|
| `POST /load` | Replace the whole config. Zero downtime, rolls back on failure |
| `GET/POST/PUT/PATCH/DELETE /config/[path]` | Read or edit part of the config |
| `/id/<@id>` | Address an object by its `@id` |
| `POST /adapt` | Adapt without loading |
| `GET /reverse_proxy/upstreams` | Per upstream: address, `num_requests`, `fails` |
| `GET /pki/ca/<id>`, `/pki/ca/<id>/certificates` | Local CA details and chain |
| `GET /metrics` | Prometheus metrics |
| `POST /stop` | Stop the server |

```bash
curl -sS http://localhost:2019/load -H "Content-Type: text/caddyfile" --data-binary @Caddyfile
```

- Use `--data-binary`. Plain `-d` strips newlines and breaks a Caddyfile.
- `/load` skips an unchanged config. Force it with `Cache-Control: must-revalidate`.
- For concurrent editors, send the `Etag` from a GET back as `If-Match`. A 412 means read again and retry. There are no multi-request transactions.

> Source: https://caddyserver.com/docs/caddyfile/options

```caddyfile
{
	admin localhost:2019 {
		origins localhost
		enforce_origin
	}
}
```

- Loopback and unix listeners allow the origins `localhost`, `::1` and `127.0.0.1`. Another address allows only itself.
- `Host` is checked only when the listen host is not a wildcard, so `admin :2020` lets anyone who can reach the port take control.
- Do not create a unix socket path in advance with `touch`. The service user must be able to create it.

> Source: https://github.com/caddyserver/caddy/blob/v2.11.7/admin.go

- Unix sockets skip Host and Origin checks. Only file permissions protect them.
- Remote admin is JSON-only and experimental: `admin.remote.listen` (default `:2021`), `access_control[].public_keys` (base64 DER certificates), and `permissions[].paths` and `.methods`. Empty permissions allow everything. It needs `admin.identity`.

## Reload and signals
> Source: https://caddyserver.com/docs/command-line
> Source: https://caddyserver.com/docs/caddyfile/options

- `caddy reload` needs the admin API. `--force` reprovisions an unchanged config and rereads certificate files, so use it after replacing a certificate on disk.
- SIGUSR1 reloads only if Caddy started from a config file without `--resume` and nothing has since changed the config through the API or from another file.
- SIGHUP is ignored. SIGTERM and SIGINT stop gracefully. SIGQUIT stops at once.
- `grace_period` is unlimited by default, so old connections can hold a shutdown open. Set it when the service manager enforces a stop timeout.
- `shutdown_delay` keeps serving while a load balancer drains. Expose `{http.shutting_down}` in the health response.

## Sources
- https://caddyserver.com/docs/api
- https://caddyserver.com/docs/command-line
- https://caddyserver.com/docs/config-adapters
- https://caddyserver.com/docs/caddyfile/concepts
- https://caddyserver.com/docs/caddyfile/matchers
- https://caddyserver.com/docs/caddyfile/options
- https://caddyserver.com/docs/caddyfile/directives
- https://caddyserver.com/docs/caddyfile/directives/handle
- https://caddyserver.com/docs/caddyfile/directives/handle_path
- https://caddyserver.com/docs/caddyfile/directives/route
- https://github.com/caddyserver/caddy/blob/v2.11.7/admin.go

Fetched: 2026-12-24

# Building, running, observing and troubleshooting

## Contents
Builds and plugins | Docker | systemd | Windows | Logging | Metrics and tracing | Troubleshooting order

## Builds and plugins
> Source: https://caddyserver.com/docs/build
> Source: https://github.com/caddyserver/xcaddy

- `xcaddy build [caddy-version] --with module[@version][=local-path] --replace ... --output ...`. Pin both versions.
- Current source needs Go 1.26 or newer.
- `XCADDY_SETCAP=1` lets the result bind low ports without root.

> Source: https://caddyserver.com/docs/command-line

```bash
caddy version
caddy build-info
caddy list-modules --packages --versions --skip-standard
```

- Compare that module list with your build file. Anything extra is unexplained code inside the process that holds your keys.
- `caddy upgrade`, `add-package` and `remove-package` are experimental and replace the binary from the project's build service.

Keep a custom binary through Debian package upgrades:

> Source: https://caddyserver.com/docs/build

```bash
sudo dpkg-divert --divert /usr/bin/caddy.default --rename /usr/bin/caddy
sudo mv ./caddy /usr/bin/caddy.custom
sudo update-alternatives --install /usr/bin/caddy caddy /usr/bin/caddy.default 10
sudo update-alternatives --install /usr/bin/caddy caddy /usr/bin/caddy.custom 50
sudo systemctl restart caddy
```

A new binary needs a restart. A reload keeps the old process.

## Docker
> Source: https://caddyserver.com/docs/running

- Publish 80, 443 and `443:443/udp`. Mount `/etc/caddy` as a directory, `/srv` for content, and named volumes at `/data` and `/config`.
- Mount the directory, not only the Caddyfile. Editors that replace the file break a single-file mount.
- Reload: `docker compose exec -w /etc/caddy caddy caddy reload`, or since 2.11 `docker compose kill -sUSR1 caddy`.

> Source: https://github.com/caddyserver/caddy-docker/blob/master/Dockerfile.tmpl

- The image sets `XDG_DATA_HOME=/data` and `XDG_CONFIG_HOME=/config`. If you run as another user or override these, check that the volume is still the directory in use and is writable.
- The template has no `USER` instruction. The binary has `cap_net_bind_service`, and `/data` and `/config` are mode 1777, so running with `--user` is possible. Test it with your volumes.

## systemd
> Source: https://caddyserver.com/docs/running
> Source: https://github.com/caddyserver/dist/blob/master/init/caddy.service

| Unit | Config source | API changes after restart |
|---|---|---|
| `caddy.service` | `/etc/caddy/Caddyfile` | lost |
| `caddy-api.service` | Autosaved JSON (`--resume`) | kept |

- Run as `caddy`, home `/var/lib/caddy`. `ExecReload` already uses `--force`.
- Change units with `systemctl edit caddy`. Clear `ExecStart=` before redefining it.
- Environment: `EnvironmentFile=/etc/caddy/.env`, values without quotes. The shell's environment never reaches the service.
- The unit starts Caddy with `--environ`, which prints the environment to the journal. Prefer `{file./path}` for secrets, or override `ExecStart` without that flag.
- If you add `Restart=on-failure`, add `RestartPreventExitStatus=1` too. Exit 1 is a failed startup, and restart loops can burn ACME rate limits.
- SELinux with a custom binary: `semanage fcontext -a -t bin_t /usr/bin/caddy && restorecon -Rv /usr/bin/caddy`.

## Windows
> Source: https://caddyserver.com/docs/running

- `sc.exe create caddy start= auto binPath= "C:\caddy\caddy.exe run --config C:\caddy\Caddyfile"`. The space after each `=` is required.
- The service control manager cannot reload Caddy. Run `caddy reload`.
- Do not use `caddy start` on Windows.
- Older versions had a `file_server` authorization bypass using encoded backslashes. See `versions/2.11.md`.

## Logging
> Source: https://caddyserver.com/docs/caddyfile/directives/log
> Source: https://caddyserver.com/docs/logging

- The global `log` option sets the runtime log. The `log` directive in a site turns on access logs, which are **off by default**.
- Output is stderr: console format on a terminal, otherwise JSON.

```caddyfile
log {
	output file /var/log/caddy/access.log {
		roll_size 100MiB
		roll_keep 10
		roll_keep_for 2160h
	}
}
```

- Changing the options of an existing log file needs a restart.
- File mode defaults to 600, so a log shipper needs its own access (`mode`).
- `Cookie`, `Set-Cookie`, `Authorization` and `Proxy-Authorization` are redacted. Query strings are not on that list; filter tokens in URLs with `format filter` and its `query` filter.
- `format filter` also offers `delete`, `rename`, `replace`, `ip_mask`, `cookie`, `hash` and `regexp`. To mask client addresses cover `request>remote_ip`, `request>client_ip` and `request>headers>X-Forwarded-For`.
- `output net` is a plain socket with no documented TLS option.

> Source: https://caddyserver.com/docs/caddyfile/options

- Turn on `debug` globally while diagnosing. `servers { trace }` can log secrets from the config.

## Metrics and tracing
> Source: https://caddyserver.com/docs/metrics

- Enable HTTP metrics with the global `metrics` option. Scrape `localhost:2019/metrics`, or serve the `metrics` directive on an internal, restricted listener.
- `per_host` adds a host label. `observe_catchall_hosts` lets clients create unlimited label values; leave it off on public servers.
- Useful series: `caddy_http_requests_total`, `caddy_http_request_duration_seconds`, `caddy_http_requests_in_flight`, `caddy_http_request_errors_total`, `caddy_reverse_proxy_upstreams_healthy`.

> Source: https://caddyserver.com/docs/caddyfile/directives/tracing

- `tracing { span <name> }` exports OTLP over gRPC with W3C trace context.

## Troubleshooting order
> Source: https://caddyserver.com/docs/troubleshooting

1. Confirm the running config. `/etc/caddy/Caddyfile` may not be the file you edited, or the last reload may have failed.
2. Read all the logs: `journalctl -u caddy --no-pager`. The first error matters most.
3. Check public DNS from outside, both A and AAAA. Suspect split-horizon DNS.
4. Check that 80, 443 and 443/udp reach this host and that no other server holds them.
5. Check that the service user can read the config and write the data directory. Then check SELinux.
6. Cut the config down until it works, then add back.

> Source: https://caddyserver.com/docs/automatic-https

7. Switch to the staging CA before retrying certificate problems.

## Sources
- https://caddyserver.com/docs/automatic-https
- https://caddyserver.com/docs/build
- https://caddyserver.com/docs/command-line
- https://caddyserver.com/docs/logging
- https://caddyserver.com/docs/metrics
- https://caddyserver.com/docs/running
- https://caddyserver.com/docs/troubleshooting
- https://caddyserver.com/docs/caddyfile/options
- https://caddyserver.com/docs/caddyfile/directives/log
- https://caddyserver.com/docs/caddyfile/directives/tracing
- https://github.com/caddyserver/xcaddy
- https://github.com/caddyserver/dist/blob/master/init/caddy.service
- https://github.com/caddyserver/caddy-docker/blob/master/Dockerfile.tmpl

Fetched: 2026-12-24

# TLS, certificates and storage

## Contents
When HTTPS activates | Challenges and issuers | DNS provider plugins | tls directive | Storage | On-demand TLS | Local CA | ECH | HTTP/3

## When HTTPS activates
> Source: https://caddyserver.com/docs/automatic-https

| Site address | Result |
|---|---|
| Public hostname | ACME: Let's Encrypt, then ZeroSSL. HTTP redirects to HTTPS |
| `localhost`, `*.localhost`, `.local`, `.internal`, `.home.arpa`, IP address | Certificate from the local CA |
| `*.ts.net` | Fetched from the local tailscaled |
| `http://name`, `:80`, or no hostname | HTTP only |
| `tls <cert> <key>` | Your certificate; Caddy does not renew it |

> Source: https://caddyserver.com/docs/caddyfile/options

- `auto_https`: `off`, `disable_redirects`, `disable_certs`, `ignore_loaded_certs`.
- `http_port` and `https_port` change only Caddy's internal ports. Clients and CAs still use 80 and 443, so forward those.

> Source: https://caddyserver.com/docs/caddyfile/directives/tls

- A certificate loaded from a file is shared by all sites and stops automatic management for every name it covers.

## Challenges and issuers
> Source: https://caddyserver.com/docs/automatic-https

- HTTP-01 (port 80) and TLS-ALPN (port 443) are on by default. Caddy picks one at random and learns which works, so failures can look intermittent when only one port is open.
- DNS-01 needs a provider plugin and disables the other two. It is required for wildcards and for servers the internet cannot reach.
- To avoid giving Caddy access to the main zone, delegate `_acme-challenge` by CNAME and set `dns_challenge_override_domain` to the full target name.
- After a failure Caddy retries, tries the next challenge, then the next issuer, with backoff up to one day between tries for up to 30 days.
- Since 2.10, a configured wildcard certificate is reused for matching subdomains unless you set `force_automate`.

## DNS provider plugins
> Source: https://caddyserver.com/docs/build
> Source: https://caddyserver.com/docs/caddyfile/directives/tls

```bash
# community module: vet it and pin a version
xcaddy build v2.11.9 --with github.com/caddy-dns/cloudflare@<version>
```

```caddyfile
*.example.com {
	tls {
		dns cloudflare {env.CF_API_TOKEN}
		resolvers 1.1.1.1
	}
	reverse_proxy app:8080
}
```

- Providers are community maintained and each has its own credentials syntax. Read the module's README.
- Give the plugin a token limited to one zone's DNS records, never an account-wide key.
- An empty credential usually means the environment variable never reached the service. Check it as the service user.
- If propagation checks time out, set public `resolvers` first; split-horizon DNS is a common cause. `propagation_timeout` defaults to 2m and `-1` disables the check.

## tls directive
> Source: https://caddyserver.com/docs/caddyfile/directives/tls

- Forms: `tls internal`, `tls <email>`, `tls <cert> <key>`.
- Protocols default to TLS 1.2 minimum and 1.3 maximum. TLS 1.3 cipher suites are not configurable.
- Leave `protocols`, `ciphers` and `curves` alone unless policy requires them. The project may change the defaults in any release, so pin them if an auditor needs fixed values.
- `key_type`: `ed25519`, `p256`, `p384`, `rsa2048`, `rsa4096`.
- Never use `insecure_secrets_log`. It writes keys that decrypt all traffic.

Client authentication modes:

| `mode` | Certificate required | Verified |
|---|---|---|
| `request` | no | no |
| `require` | yes | **no** |
| `verify_if_given` | no | if sent |
| `require_and_verify` | yes | yes |

The default is `require_and_verify` with a `trust_pool`, and `require` without one. `trust_pool` sources: `inline`, `file`, `pki_root`, `pki_intermediate`, `storage`, `http`.

## Storage
> Source: https://caddyserver.com/docs/conventions
> Source: https://caddyserver.com/docs/automatic-https

- The data directory holds certificates, private keys, ACME accounts, the local CA and ECH keys. Never purge it.
- The config directory holds `autosave.json`: `$XDG_CONFIG_HOME/caddy`, else `~/.config/caddy`.
- If neither `XDG_DATA_HOME` nor a home directory exists, Caddy falls back to `./caddy` in the working directory. Set the variable explicitly for custom services.
- Instances that share storage form a cluster: they share certificates and coordinate issuance and challenges. Point them at one backend: `storage file_system /shared/caddy`, or a storage plugin.

> Source: https://caddyserver.com/docs/command-line

```bash
sudo -u caddy caddy storage export -c /etc/caddy/Caddyfile -o /var/lib/caddy/backup.tar
sudo -u caddy caddy storage import -c /etc/caddy/Caddyfile -i /var/lib/caddy/backup.tar
```

These commands are experimental. The archive contains private keys, so encrypt it and restrict access.

## On-demand TLS
> Source: https://caddyserver.com/docs/automatic-https
> Source: https://caddyserver.com/docs/caddyfile/options
> Source: https://github.com/caddyserver/caddy/blob/v2.11.9/modules/caddytls/automation.go

- Caddy obtains the certificate during the first handshake for a name. For public issuers on a catch-all or wildcard policy, Caddy 2.11.9 treats a missing `ask` or `permission` as a config error. The remaining risk is an endpoint that approves too much: anyone who points DNS at you, or just sends an SNI, can then make you request certificates.
- `ask <url>` receives `?domain=`. 2xx allows; anything else fails the handshake. `permission <module>` is the alternative.
- The endpoint must know the hostname, not merely check that it looks valid. Prefer names whose ownership the customer has verified.

> Source: https://github.com/caddyserver/caddy/blob/v2.11.7/modules/caddytls/ondemand.go

- In JSON, `ask` is deprecated. Use `permission` with the `http` module. The client refuses redirects.

## Local CA
> Source: https://caddyserver.com/docs/caddyfile/directives/tls

Lifetimes: root 3600 days, intermediate 7 days, leaf 12 hours. Distribute the **root** to clients. The intermediate rotates too often to pin.

> Source: https://caddyserver.com/docs/running

| Install | Root certificate |
|---|---|
| systemd | `/var/lib/caddy/.local/share/caddy/pki/authorities/local/root.crt` |
| Docker | `/data/caddy/pki/authorities/local/root.crt` |

- The service user cannot install trust. Run `sudo caddy trust` on the host. For Docker, copy the file out and add it to each client's trust store. Some browsers need a separate import.
- `caddy untrust` removes trust but leaves the files.
- Copy only `root.crt`. Never copy the key beside it.

> Source: https://caddyserver.com/docs/caddyfile/directives/acme_server

- `acme_server` makes Caddy an ACME CA for other machines. Set `allow` and `deny` policies, and use a CA id other than `local` for wide use.
- Its certificate `lifetime` must be below `renewal_window_ratio` times the intermediate lifetime. Raise the intermediate lifetime before asking for longer certificates.

## ECH
> Source: https://caddyserver.com/docs/automatic-https

```caddyfile
{
	dns cloudflare {env.CF_API_TOKEN}
	ech ech.example.net
}
```

- Needs 2.10 or later and a DNS provider plugin. Caddy publishes HTTPS records, but only for names that already have A or AAAA records and no CNAME.
- Use one public name for all sites. This server must be authoritative for it, and it stays visible on the wire.
- Clients need DNS over HTTPS or TLS to benefit.
- To verify, look for "published ECH configuration list" in the log and capture a handshake: the outer SNI should be the public name.

## HTTP/3
> Source: https://caddyserver.com/docs/caddyfile/options

- On by default (`protocols h1 h2 h3`). It needs 443/udp open and published.
- QUIC 0-RTT is on by default, and those requests can be replayed. Set `0rtt off` in `servers`, or reject `tls early_data` on routes that change state.

## Sources
- https://caddyserver.com/docs/automatic-https
- https://caddyserver.com/docs/build
- https://caddyserver.com/docs/command-line
- https://caddyserver.com/docs/conventions
- https://caddyserver.com/docs/running
- https://caddyserver.com/docs/caddyfile/options
- https://caddyserver.com/docs/caddyfile/directives/tls
- https://caddyserver.com/docs/caddyfile/directives/acme_server
- https://github.com/caddyserver/caddy/blob/v2.11.7/modules/caddytls/ondemand.go

Fetched: 2026-12-24

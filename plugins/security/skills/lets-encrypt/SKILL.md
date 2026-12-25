---
name: lets-encrypt
description: "Expert agent for Let's Encrypt free TLS certificates via ACME. Covers certbot, acme.sh, HTTP-01/DNS-01/TLS-ALPN-01 challenges, 90-day and 6-day certificate lifetimes, wildcard certificates, rate limits, staging environment, and automation best practices. WHEN: \"Let's Encrypt\", \"certbot\", \"acme.sh\", \"ACME\", \"free TLS\", \"LEGO\", \"Certify The Web\", \"short-lived certificate\", \"6-day certificate\", \"ACME challenge\", \"DNS-01 challenge\"."
license: MIT
---

# Let's Encrypt

This skill covers Let's Encrypt and the ACME protocol ecosystem. It has deep knowledge of certificate issuance, renewal automation, challenge types, rate limits, and integration patterns.

## How to Approach Tasks

1. **Identify the deployment context**: web server (nginx/Apache/Caddy), container (K8s), serverless, load balancer, or custom application.
2. **Determine challenge type needed**: HTTP-01 (port 80 reachable), DNS-01 (wildcard, no port 80 access), TLS-ALPN-01 (only port 443; Certbot does not support it). IP address certificates use HTTP-01 or TLS-ALPN-01, never DNS-01.
3. **Identify ACME client**: certbot (most common), acme.sh (scriptable), LEGO (Go), step CLI, or built-in (Caddy, Traefik).
4. **Consider lifetime**: see Current State below.

## Current State (as of December 2026)

- Default (`classic` profile) certificates last **90 days**. From **2027-02-10** the default becomes **64 days** (authorization reuse drops from 30 to 10 days), and from **2028-02-16** **45 days**. Never hardcode renewal at 60 or 80 days; renew at about 2/3 of lifetime or follow ARI (RFC 9773). ARI renewals are exempt from all rate limits.
- **IP address certificates** (IPv4 and IPv6) and **6-day certificates** are generally available (since January 2026).
- **No client authentication EKU**: removed from `classic` on 2026-02-11 and the transitional `tlsclient` profile ended 2026-07-08. Use a private CA for mTLS client certificates.
- **No OCSP**: the OCSP service was shut off on 2025-08-06; revocation is published only via CRLs. Do not configure OCSP stapling for LE certificates.
- **Generation Y hierarchy**: issuance is from intermediates YE1/YE2 (ECDSA P-384) and YR1/YR2 (RSA 2048). Roots YE and YR are not yet in major trust stores, so default chains lead to ISRG Root X1. Intermediates rotate at random; never pin them.
- Public CA/Browser Forum maximum validity: 200 days now, 100 from 2027-03-15, 47 from 2029-03-15.

## Certificate Profiles

| Profile | Lifetime | Identifiers | Max names | Notes |
|---|---|---|---|---|
| `classic` (default) | 90 days | DNS | 100 | Common Name included |
| `tlsserver` | 45 days (since 2026-05-13) | DNS | 25 | No Common Name, smaller certificate |
| `shortlived` | 160 hours (~6 days) | DNS, IP | 25 | Opt-in; required for IP addresses |

A client must support ACME profiles to select one (Certbot `--preferred-profile` / `--required-profile`, acme.sh `--cert-profile`, Traefik `acme.profile`). Choose `shortlived` only with fully reliable automation.

## certbot

### Installation

```bash
# Ubuntu/Debian
sudo apt install certbot python3-certbot-nginx  # or python3-certbot-apache

# macOS
brew install certbot

# pip (best-effort support only; Certbot 5.12 needs Python 3.11+)
pip install certbot certbot-nginx certbot-apache

# snap
sudo snap install --classic certbot
sudo ln -s /snap/bin/certbot /usr/bin/certbot
```

### Obtaining Certificates

```bash
# Nginx — automatically edits nginx config
sudo certbot --nginx -d example.com -d www.example.com

# Apache — automatically edits Apache config
sudo certbot --apache -d example.com -d www.example.com

# Standalone (temporary HTTP server on port 80)
# Use when nginx/Apache is not running
sudo certbot certonly --standalone -d example.com

# Webroot (place challenge files in existing webroot)
sudo certbot certonly --webroot -w /var/www/html -d example.com -d www.example.com

# DNS-01 (for wildcard, requires DNS plugin)
sudo certbot certonly --dns-cloudflare \
    --dns-cloudflare-credentials ~/.secrets/certbot/cloudflare.ini \
    -d example.com -d "*.example.com"
```

Certbot's latest release is 5.12.1 (December 2026). Since 5.11.0 new and renewed ECDSA keys default to P-384 (`secp384r1`); keys issued with `--reuse-key` stay P-256 until you pass `--new-key --elliptic-curve secp384r1`.

### IP Address Certificates

Needs Certbot 5.3+ (`standalone`/`manual`) or 5.4+ (`webroot`); the `nginx` and `apache` installers cannot install IP certificates, so add a `--deploy-hook` to reload the server.

```bash
sudo certbot certonly --preferred-profile shortlived \
    --webroot --webroot-path /var/www/html \
    --ip-address 203.0.113.10
```

### DNS-01 Plugins

certbot has plugins for major DNS providers:
- `certbot-dns-cloudflare` — Cloudflare
- `certbot-dns-route53` — AWS Route 53
- `certbot-dns-google` — Google Cloud DNS
- `certbot-dns-digitalocean` — DigitalOcean
- `certbot-dns-ovh` — OVH

```bash
# Install Cloudflare plugin
pip install certbot-dns-cloudflare

# Cloudflare credentials file
cat > ~/.secrets/certbot/cloudflare.ini << 'EOF'
dns_cloudflare_api_token = YOUR_CLOUDFLARE_API_TOKEN
EOF
chmod 600 ~/.secrets/certbot/cloudflare.ini

# Issue wildcard cert
certbot certonly \
    --dns-cloudflare \
    --dns-cloudflare-credentials ~/.secrets/certbot/cloudflare.ini \
    --dns-cloudflare-propagation-seconds 30 \
    -d example.com \
    -d "*.example.com"
```

### Certificate Files

Certbot stores certificates in `/etc/letsencrypt/live/<domain>/`:

```
/etc/letsencrypt/live/example.com/
  cert.pem         → Certificate only (not for nginx/Apache — use fullchain)
  chain.pem        → Intermediate certificate(s) only
  fullchain.pem    → cert.pem + chain.pem (use this for most servers)
  privkey.pem      → Private key (readable only by root)
```

nginx config:
```nginx
ssl_certificate     /etc/letsencrypt/live/example.com/fullchain.pem;
ssl_certificate_key /etc/letsencrypt/live/example.com/privkey.pem;
```

### Renewal

```bash
# Test renewal (dry run, no actual cert change)
sudo certbot renew --dry-run

# Force renewal (even if not yet due)
sudo certbot renew --force-renewal

# Renew specific certificate
sudo certbot renew --cert-name example.com

# Check renewal timer (systemd)
sudo systemctl status snap.certbot.renew.timer
# Or cron:
0 0,12 * * * root certbot renew --quiet
```

### Renewal Hooks

```bash
# Deploy hook — runs after successful renewal
# /etc/letsencrypt/renewal-hooks/deploy/reload-nginx.sh
#!/bin/bash
systemctl reload nginx

# Pre-hook — runs before renewal attempt
# /etc/letsencrypt/renewal-hooks/pre/stop-haproxy.sh
#!/bin/bash
systemctl stop haproxy

# Post-hook — runs after renewal attempt (success or failure)
# /etc/letsencrypt/renewal-hooks/post/start-haproxy.sh
#!/bin/bash
systemctl start haproxy
```

Or configure in `/etc/letsencrypt/renewal/example.com.conf`:
```ini
[renewalparams]
deploy_hook = systemctl reload nginx
```

## acme.sh

A pure shell ACME client with broad DNS provider support. Its default CA is ZeroSSL, so always pass `--server letsencrypt` (or run `acme.sh --set-default-ca --server letsencrypt`) when you want Let's Encrypt. It follows ARI automatically.

```bash
# Install
curl https://get.acme.sh | sh -s email=admin@example.com

# Issue certificate (HTTP-01, webroot mode)
acme.sh --issue --server letsencrypt -d example.com -w /var/www/html

# Issue certificate (standalone)
acme.sh --issue --server letsencrypt -d example.com --standalone

# Issue wildcard (DNS-01, Cloudflare example)
export CF_Token="your-cloudflare-api-token"
export CF_Account_ID="your-account-id"
acme.sh --issue --server letsencrypt -d example.com -d "*.example.com" --dns dns_cf

# Install certificate to nginx
acme.sh --install-cert -d example.com \
    --cert-file /etc/nginx/ssl/cert.pem \
    --key-file /etc/nginx/ssl/privkey.pem \
    --fullchain-file /etc/nginx/ssl/fullchain.pem \
    --reloadcmd "systemctl reload nginx"

# List all certificates
acme.sh --list

# Force renew
acme.sh --renew -d example.com --force

# Auto-renewal is handled by cron (installed automatically)
# Check with: crontab -l | grep acme
```

### acme.sh with Let's Encrypt Staging

```bash
# Use staging to test without hitting rate limits
acme.sh --issue -d example.com --standalone --server letsencrypt_test

# Switch from staging to production
acme.sh --issue -d example.com --standalone --server letsencrypt --force
```

## Built-in ACME Servers

### Caddy

Caddy automatically obtains and renews Let's Encrypt certificates:

```caddyfile
# Caddyfile
example.com {
    root * /var/www/html
    file_server
    # TLS is automatic — Caddy handles ACME
}

# With custom email
{
    email admin@example.com
}
```

For internal CAs:
```caddyfile
example.com {
    tls {
        ca https://step-ca.internal/acme/acme/directory
    }
}
```

### Traefik

```yaml
# traefik.yml
certificatesResolvers:
  letsencrypt:
    acme:
      email: admin@example.com
      storage: /letsencrypt/acme.json
      httpChallenge:
        entryPoint: web      # use HTTP-01 challenge
      # OR:
      dnsChallenge:
        provider: cloudflare  # use DNS-01 challenge
        propagation:
          delayBeforeChecks: 30

---
# Docker label on service
labels:
  - "traefik.http.routers.myapp.tls.certresolver=letsencrypt"
  - "traefik.http.routers.myapp.rule=Host(`example.com`)"
```

## Rate Limit Management

### Avoiding Limits

1. **Use staging for testing**: `--staging` flag; staging uses separate rate limit pool
2. **Reuse certificates**: Don't re-issue when cert is still valid; use `--force-renewal` sparingly
3. **Batch issuance**: Include all SANs in one certificate rather than separate certificates per domain
4. **Monitor usage**: `https://crt.sh/?q=example.com` shows issued certificates

### Main Production Limits

| Limit | Value |
|---|---|
| New orders per account | 300 per 3 hours |
| Certificates per registered domain (or IPv4 address, IPv6 /64) | 50 per 7 days |
| Certificates per exact set of identifiers | 5 per 7 days (no override) |
| Authorization failures per identifier per account | 5 per hour (no override) |

ARI renewals are exempt from all of these. Check https://letsencrypt.org/docs/rate-limits/ for current values.

### When You Hit Rate Limits

The ACME error names the limit and a `retry after` time (also in the `Retry-After` header). Limits use a token bucket and refill gradually; revoking certificates does not restore capacity and limits cannot be reset. Wait, then retry.

### Rate Limit Exceptions

For high-volume needs, request an override through the form linked from the rate limits page (processing takes a few weeks). Other ACME CAs have their own separate limits.

## Common Issues and Fixes

### "Connection refused" on HTTP-01 challenge

1. Check port 80 is open in firewall/security group
2. Check web server is listening on port 80
3. Check no redirect loop before challenge token is served: challenge path must serve token on HTTP (not redirect to HTTPS)
4. If behind load balancer: LB must forward `.well-known/acme-challenge/` to the server running certbot

```nginx
# Ensure challenge path is served before HTTPS redirect
server {
    listen 80;
    server_name example.com;
    
    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
        # Served BEFORE redirect
    }
    
    location / {
        return 301 https://$host$request_uri;
    }
}
```

### "DNS problem" on DNS-01 challenge

1. Check DNS propagation: `dig TXT _acme-challenge.example.com @8.8.8.8`
2. Increase `--dns-cloudflare-propagation-seconds` (or equivalent) to 60-120s
3. Verify API token has DNS:Edit permission for the zone
4. Check TTL on TXT record (short TTL helps during validation)

### Certificate Not Renewed After Expiry

1. Check certbot timer: `systemctl status snap.certbot.renew.timer`
2. Check cron: `crontab -l | grep certbot` or `/etc/cron.d/certbot`
3. Check logs: `/var/log/letsencrypt/letsencrypt.log`
4. Verify certificate location: `certbot certificates`
5. Check if server is reloaded after renewal (missing deploy hook)

### CAA Record Blocking Issuance

If you have CAA records that don't include `letsencrypt.org`:
```
# DNS: Allow Let's Encrypt
example.com. CAA 0 issue "letsencrypt.org"
example.com. CAA 0 issuewild "letsencrypt.org"  # for wildcard
```

## Production Checklist

- [ ] Test in staging environment first
- [ ] Configure automatic renewal (cron or systemd timer)
- [ ] Set up reload hook (nginx/Apache reload after renewal)
- [ ] Monitor certificate expiry independently (external monitoring, not just certbot)
- [ ] Set up CAA DNS records
- [ ] Test the HTTPS endpoint externally (`openssl s_client -connect <host>:443 -showcerts`, or a TLS scanner your organization has vetted)
- [ ] Set up alerts for renewal failures (email or monitoring integration)

## Official Vendor Sources
Cite and fetch only these domains for Let's Encrypt; anything else needs owner vetting.
- Vendor: ISRG (Let's Encrypt); Certbot client: EFF; Chrome root policy: Google
- Domains: `letsencrypt.org`, `eff-certbot.readthedocs.io`, `certbot.eff.org`, `github.com/certbot`, `blog.google`
- Key pages: https://letsencrypt.org/docs/profiles/, https://letsencrypt.org/docs/rate-limits/, https://letsencrypt.org/certificates/, https://letsencrypt.org/2026/06/03/pq-certs.html, https://eff-certbot.readthedocs.io/en/stable/using.html

## Post-Quantum Cryptography (PQC)

As of December 2026, Let's Encrypt production issues only RSA/ECDSA certificates. It is building Merkle Tree Certificates (ML-DSA), with a staging-only `mtcshortlived` profile, and aims for general availability in early February 2027 (a target, not a commitment).

- Always enable hybrid X25519MLKEM768 on your web server or load balancer; that is the quantum protection available today and it is independent of the certificate.
- Always prefer ECDSA certificate keys and fully automated renewal so a future MTC/PQ profile is a client-config change. Use P-384 leaf keys (Let's Encrypt recommends 384-bit ECDSA, and RSA 3072 if you need RSA); Certbot 5.11.0+ does so by default.
- Always check which key types the CA certificates (intermediate and root) in your Let's Encrypt chain use (`openssl s_client -showcerts`): Chrome intends to stop trusting ECDSA P-256 CA keys from 2027-03-15 (Google: https://blog.google/security/keeping-https-connections-safe-in-chrome/, fetched 2026-12-05). LE's current roots and intermediates are RSA or ECDSA P-384, not P-256 (https://letsencrypt.org/certificates/, fetched 2026-12-05). See `pki`.
- Never wait for PQC certificates before fixing key exchange; harvest-now-decrypt-later applies now.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the MTC plan, server-side ML-KEM config, and verification.

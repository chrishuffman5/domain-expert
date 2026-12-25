---
name: cloudflare-waf
description: "Expert agent for Cloudflare WAF. Covers managed rulesets, custom rules (formerly Firewall Rules), rate limiting, bot management, API Shield, Workers for custom logic, zone configuration, and Cloudflare's edge security platform. WHEN: \"Cloudflare WAF\", \"Cloudflare firewall\", \"Cloudflare managed rules\", \"Cloudflare rate limiting\", \"Cloudflare bot management\", \"API Shield\", \"Cloudflare Workers security\", \"Cloudflare zone\", \"Cloudflare transform rules\"."
license: MIT
---

# Cloudflare WAF

This skill covers Cloudflare's Web Application Firewall and security platform. It covers Cloudflare WAF (managed rulesets and custom rules), Rate Limiting, Bot Management, API Shield, DDoS Protection, and Cloudflare Workers for custom security logic.

**Product state (as of December 2026):** SaaS, so there is no version to pick. WAF features live in the application security dashboard: **Security > Settings** (turn detections and managed rulesets on), **Security > Security rules** (custom, rate limiting, managed rules), **Security > Web Assets** (API operations and schemas), **Security > Analytics** (events). Firewall Rules is deprecated (migrated to WAF custom rules), the previous rate limiting product is no longer available, and Exposed Credentials Check is deprecated in favor of leaked credentials detection. The Terraform provider is on major version 5 (5.30.0); WAF rules are `cloudflare_ruleset` resources.

## How to Approach Tasks

1. **Identify the plan tier** -- Free, Pro, Business, Enterprise. Feature availability varies significantly.
2. **Identify the concern:**
   - **Managed rulesets** -- Cloudflare Managed, Cloudflare OWASP, Free Managed
   - **Custom rules** -- WAF rules using Wireshark-style expression language
   - **Rate limiting** -- Per-IP, per-user, per-endpoint rate limits
   - **Bot management** -- Bot Fight Mode, Super Bot Fight Mode, Bot Management (Enterprise)
   - **API Shield** -- API schema validation, JWT validation, rate limiting
   - **Workers** -- Custom security logic at the edge

## Cloudflare Security Architecture

Cloudflare operates as a global CDN/edge network. All traffic passes through Cloudflare's edge before reaching origin servers:

```
Internet → Cloudflare Edge (WAF + DDoS + Bot + CDN) → Origin Server
```

**Processing order (important for rule interaction):**
1. IP Access rules (evaluated outside the Ruleset Engine)
2. HTTP DDoS protection
3. Custom rules (`http_request_firewall_custom`)
4. Rate limiting rules (`http_ratelimit`)
5. Managed Rules (`http_request_firewall_managed`)
6. Super Bot Fight Mode (`http_request_sbfm`)

A terminating action (Block, any Challenge) stops later phases. Detections (bot score, attack score, leaked credentials, schema profiles) only score requests; act on them in custom or rate limiting rules.

---

## Managed Rulesets

Cloudflare provides managed rule sets maintained by Cloudflare's security team.

### Available Managed Rulesets

| Ruleset | Plans | Notes |
|---|---|---|
| Cloudflare Managed Ruleset | Pro+ | Cloudflare-maintained signatures for known attacks and zero-days |
| Cloudflare OWASP Core Ruleset | Pro+ | Score-based implementation of OWASP CRS |
| Cloudflare Free Managed Ruleset | All | High-impact vulnerabilities; redundant if Managed Ruleset is deployed |
| Exposed Credentials Check | Pro+ | Deprecated; use leaked credentials detection |
| Sensitive Data Detection | Enterprise | Response-phase ruleset |

Leaked credentials detection is a traffic detection, not a ruleset: use `cf.waf.credential_check.password_leaked` and related fields in custom or rate limiting rules (all plans, fewer fields on Free).

### Configuring OWASP Ruleset

Turn on in **Security > Settings** (filter by Web application exploits), then tune from **Security rules**.

- **CRS version:** Cloudflare implements OWASP CRS 3.3.0. The upstream CRS project is on 4.x (4.32.0 tag as of December 2026), so do not assume upstream 4.x rules or tuning guides apply.
- **Paranoia level:** PL1 (default) to PL4; each level includes the lower ones.
- **Score threshold:** Low = 60 and higher, Medium = 40 (default), High = 25. A lower number is stricter.
- **Action:** Log, Block, or a challenge (Non-Interactive, Managed, Interactive).

Start at PL1 and the default threshold, review Security Events, then tighten.

### Rule-Level Configuration

Override at ruleset, tag or rule level. To skip rules for part of the traffic, create a **WAF exception**: a `skip` rule in `http_request_firewall_managed` with an expression such as `http.request.uri.path eq "/api/search"`, listed before the `execute` rule it skips. Rules are identified by Cloudflare rule IDs; pick them in the rule browser.

Prefer targeted exceptions to disabling a whole ruleset.

**Body inspection:** managed rules inspect the body only up to a plan limit (128 KB on Enterprise). Check `http.request.body.truncated` in custom rules to handle oversized requests.

---

## Custom WAF Rules

Custom WAF Rules use Cloudflare's Wireshark-style expression language (Ruleset Engine expression language).

### Expression Language

```
# Field references
http.request.uri.path         # URL path
http.request.uri.query        # Query string
http.request.headers          # All headers as map
http.request.headers["x-custom-header"]  # Header values (lowercase name)
http.request.body.raw         # Raw request body
http.request.body.form        # Form data map
http.request.body.truncated   # Body exceeded the inspection limit
http.request.method           # GET, POST, etc.
http.host                     # Hostname
ip.src                        # Source IP
ip.src.country                # Country code (US, CN, RU)
cf.bot_management.score       # Bot score (1-99, lower = more bot-like)
cf.waf.score                  # WAF attack score (1 = likely malicious)

# Operators
eq, ne, lt, gt, le, ge        # Comparison
contains                      # String contains
matches                       # Regex match
in {set}                      # Set membership

# Logical operators
and, or, not                  # Boolean logic

# Functions
lower(field)                  # Lowercase
upper(field)
len(field)                    # Length
url_decode(field)             # URL decode
```

### Example Custom Rules

**Block requests from specific countries:**
```
ip.src.country in {"CN" "RU" "KP" "IR"}
  → Action: Block
```

**Rate limit login endpoint** (a rate limiting rule, not a custom rule):
```
http.request.uri.path eq "/api/v1/auth/login" and http.request.method eq "POST"
  → Rate Limit: 10 requests per minute per IP → Block
```

**Block known bad user agents:**
```
http.user_agent contains "sqlmap" or
http.user_agent contains "nikto" or
http.user_agent contains "masscan" or
http.user_agent matches "(?i)(scanner|exploit|attack)"
  → Action: Block
```

**Challenge likely attacks** (attack score: Business has one field, Enterprise all):
```
cf.waf.score lt 20 and not ip.src in {203.0.113.0/24}  # Exclude trusted range
  → Action: Managed Challenge
```

Do not write rules on `cf.threat_score`; it is no longer populated and is always 0.

**Protect admin path:**
```
http.request.uri.path wildcard "/admin/*" and
not ip.src in $trusted_ips_list   # IP List reference
  → Action: Block
```

**Skip WAF for trusted monitoring:**
```
ip.src in {1.2.3.4 5.6.7.8}   # Monitoring service IPs
  → Action: Skip (select the remaining rules and phases to bypass)
```

### Custom Rules Actions

| Action | Behavior |
|---|---|
| Block | Return 403 or a custom response |
| Managed Challenge | Cloudflare picks the challenge type |
| Non-Interactive Challenge (`js_challenge`) | Browser solves it automatically |
| Interactive Challenge (`challenge`) | Visitor must interact |
| Skip | Bypass remaining rules, phases or specific products |
| Log | Record and continue (Enterprise only) |

Rewrites and redirects are Rules products (Transform Rules, Redirect Rules), not custom rule actions.

Custom rule limits: Free 5, Pro 20, Business 100, Enterprise 1,000. Regex (`matches`) needs Business or higher.

---

## Rate Limiting

### Rate Limiting Rules

```
Security > Security rules > Create rule > Rate limiting rules
```

**Rule configuration:**
```
Name: Login brute force protection
Match: http.request.uri.path eq "/api/auth/login"
       AND http.request.method eq "POST"
Rate: 5 requests / 1 minute
Characteristics: IP
Action: Block
Duration: 10 minutes
```

**Plan limits** (check before designing):

| | Free | Pro | Business | Enterprise (app security) |
|---|---|---|---|---|
| Rules | 1 | 2 | 5 | per contract (up to 100) |
| Counting period | 10 s | up to 1 min | up to 10 min | up to 65,535 s |
| Mitigation timeout | 10 s | up to 1 h | up to 1 day | up to 1 day |
| Expression fields | Path, Verified Bot | adds Host, URI, Full URI, Query | adds Method, IP, User Agent | request and header fields |
| Characteristics | IP | IP | IP, IP with NAT support | IP, IP with NAT support; more with Advanced Rate Limiting |

Advanced Rate Limiting (paid add-on) adds header, cookie, query, ASN, country, path, JA3/JA4, JSON/body/form values, custom expressions and complexity-based (score) limiting.

Counters are kept per data center (`cf.colo.id` is implicit), and enforcement can lag a few seconds, so limits are not exact.

---

## Bot Management

### Bot Fight Mode (Free)

On/off toggle that issues computationally expensive challenges to traffic matching known bot patterns. It runs outside the Ruleset Engine, so custom rules cannot skip it.

### Super Bot Fight Mode (Pro, Business, Enterprise without Bot Management)

Configurable actions for definitely automated, likely automated and verified bot traffic. Exempt traffic with a custom rule using Skip > Super Bot Fight Mode. If you use Cloudflare Tunnel, keep Definitely Automated set to Allow or tunnels might fail.

### Bot Management (Enterprise add-on)

- **Bot score (1-99):** 1 = likely a bot, 99 = likely human.
- **Verified bots:** known good bots; `cf.bot_management.verified_bot`, category in `cf.verified_bot_category`.

**Using bot score in WAF rules** (put the verified bot exception first):
```
cf.bot_management.verified_bot
  → Action: Skip

cf.bot_management.score lt 10
  → Action: Block

cf.bot_management.score lt 30 and cf.bot_management.score ge 10
  → Action: Managed Challenge
```

**AI crawlers and agents:** use the AI bot policies in Security Settings (separate actions for Search, Agent and Training behaviors) instead of hand-maintained user agent lists.

---

## API Shield

API Shield provides API-specific security for Cloudflare zones.

Most API Shield features need the paid add-on on an Enterprise plan. Schema validation is also available with limits on every plan (Free: 100 saved endpoints, 5 schemas, Block only).

### Schema Validation

Upload an OpenAPI schema under **Security > Web Assets > Schema validation**. Version 2.0 is current. It adds an always-on detection (`cf.schema_validation.uploaded.violated`) that does not mitigate by itself: review in Profile Analysis, then enforce with a custom rule (Log first, then Block).

### JWT Validation

Add a token configuration in **Security > Settings** (filter API abuse): token location (header or cookie) and the issuer's verification keys (JWKS). Then act on the result with a WAF custom rule, for example require a valid token:

```
not any(cf.api_gateway.tokens.valid[*] == "<TOKEN_CONFIGURATION_ID>")
  → Action: Block
```

Keys are not fetched from a JWKS URL automatically. Update the configuration on key rotation, or sync it with a Worker.

### Per-Endpoint Rate Limits

**Volumetric Abuse Detection** recommends a per-session rate limit for each API operation; review the recommendations under **Security > Web Assets > Operations** and enforce them with rate limiting rules.

### mTLS (Mutual TLS)

Require client certificates for API-to-API or IoT-to-cloud communication:

Issue client certificates under **SSL/TLS > Client Certificates**, enable mTLS for the hostname, and enforce with a rule; without the rule nothing is blocked:

```
http.host eq "api.example.com" and not cf.tls_client_auth.cert_verified
  → Action: Block
```

---

## Cloudflare Workers for Custom Security

Cloudflare Workers run JavaScript/TypeScript/WebAssembly at the edge for custom security logic.

### Security Use Cases

**Custom authentication middleware:**
```javascript
export default {
  async fetch(request, env) {
    const apiKey = request.headers.get("X-API-Key");
    
    if (!apiKey || !(await isValidApiKey(apiKey, env))) {
      return new Response("Unauthorized", { status: 401 });
    }
    
    // Add authenticated user context to request
    const modifiedRequest = new Request(request, {
      headers: {
        ...Object.fromEntries(request.headers),
        "X-Authenticated-User": await getUserId(apiKey, env)
      }
    });
    
    return fetch(modifiedRequest);
  }
}
```

**Custom rate limiting with Durable Objects:**
```javascript
export class RateLimiter {
  constructor(state, env) {
    this.state = state;
  }

  async fetch(request) {
    const count = await this.state.storage.get("count") || 0;
    const resetTime = await this.state.storage.get("resetTime") || Date.now() + 60000;
    
    if (Date.now() > resetTime) {
      await this.state.storage.put("count", 1);
      await this.state.storage.put("resetTime", Date.now() + 60000);
      return new Response("OK");
    }
    
    if (count >= 100) {
      return new Response("Rate limited", { status: 429 });
    }
    
    await this.state.storage.put("count", count + 1);
    return new Response("OK");
  }
}
```

**Request transformation (add security headers):**
```javascript
export default {
  async fetch(request, env) {
    const response = await fetch(request);
    
    const newHeaders = new Headers(response.headers);
    newHeaders.set("Content-Security-Policy", "default-src 'self'; script-src 'self' 'nonce-{NONCE}'");
    newHeaders.set("X-Content-Type-Options", "nosniff");
    newHeaders.set("X-Frame-Options", "DENY");
    newHeaders.set("Strict-Transport-Security", "max-age=31536000; includeSubDomains; preload");
    
    return new Response(response.body, {
      status: response.status,
      headers: newHeaders
    });
  }
}
```

---

## Zone Configuration for Security

### Under Attack Mode

Security Level no longer has selectable Low/Medium/High tiers. It is now only used to turn **Under Attack mode** (a Managed Challenge for visitors) on or off, via the new dashboard, API or Terraform. Enable it only during an L7 DDoS attack; scope it with a configuration rule so APIs are not challenged.

### HTTPS / TLS Settings

SSL/TLS → Overview:
- **Flexible:** Cloudflare to origin is HTTP (do not use — insecure)
- **Full:** Cloudflare to origin is HTTPS with any certificate (use if self-signed)
- **Full (Strict):** Cloudflare to origin requires valid certificate (recommended)
- **Strict (SSL-Only Origin Pull):** Enterprise; always connects to the origin over HTTPS, even for HTTP visitor requests

**Minimum TLS version:** SSL/TLS → Edge Certificates → Minimum TLS Version → TLS 1.2

**HSTS:** SSL/TLS → Edge Certificates → HTTP Strict Transport Security (HSTS) → Enable with max-age 31536000, include subdomains, preload.

---

## Common Issues

**False positives from managed rulesets:**
- Review blocked requests in Security Events and filter by rule ID
- Add a WAF exception (expression + specific rules) rather than disabling the ruleset

**WAF rules not triggering for API traffic:**
- Confirm the expression matches the path (field values are case-sensitive for `eq`)
- Check `http.request.body.truncated` for large bodies
- Same-zone Worker or Snippet subrequests are not evaluated by custom or managed rules

**Bot protection interfering with legitimate automation:**
- Bot Management / SBFM: add a Skip rule for known sources (IP list, mTLS, verified bots); automation often scores low
- Bot Fight Mode cannot be skipped: turn it off or move to Super Bot Fight Mode

**Rate limiting behind a proxy in front of Cloudflare:**
- `ip.src` is then the proxy address; count on a header or another characteristic (Advanced Rate Limiting)

## Official Vendor Sources
Cite and fetch only these domains for Cloudflare WAF; anything else needs owner vetting.
- Vendor: Cloudflare
- Domains: `developers.cloudflare.com`, `blog.cloudflare.com`
- Key pages: https://developers.cloudflare.com/waf/managed-rules/payload-logging/, https://developers.cloudflare.com/ssl/edge-certificates/additional-options/minimum-tls/, https://developers.cloudflare.com/ssl/post-quantum-cryptography/

## Post-Quantum Cryptography (PQC)

As of 2026-12, the WAF inherits Cloudflare's edge TLS: every proxied hostname offers hybrid `X25519MLKEM768` on TLS 1.3 to clients that support it, and Cloudflare prefers PQ key agreement to origins that support it, automatically ([Cloudflare PQC docs](https://developers.cloudflare.com/ssl/post-quantum-cryptography/), [PQC to origin](https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/), fetched 2026-12-04). WAF rules, rate limiting and Bot Management do not change the key exchange.

- Always enable TLS 1.3 on the zone (SSL/TLS > Edge Certificates); hybrid ML-KEM exists only in TLS 1.3.
- Always use Full (strict) and upgrade the origin to a PQ-capable stack (OpenSSL 3.5+, Go 1.24+, rustls). The origin leg is classical until the origin offers ML-KEM.
- Never treat the edge certificate as PQ: public TLS certificates remain RSA/ECDSA (see the `pki` skill).
- Verify with `openssl s_client -connect host:443 -tls1_3 -groups X25519MLKEM768` (expect `Negotiated TLS1.3 group: X25519MLKEM768`). For Zero Trust paths (WARP, Gateway, Tunnel) see the `cloudflare-zt` skill.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
